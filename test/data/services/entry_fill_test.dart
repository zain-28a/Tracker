// Entries that fill themselves: `EntryService.fill` and what the other use
// cases do to them.

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/domain/health/sleep_fill.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

const AutoFillSource phone = AutoFillSource.screenTime;
const AutoFillSource sleep = AutoFillSource.sleep;

FillAmount minutes(int value) => FillAmount(Duration(minutes: value));
DurationValue held(int value) => DurationValue(Duration(minutes: value));

FillAmount night(int day) => FillAmount.range(
  total: const Duration(hours: 7),
  start: DateTime(2026, 12, day, 23),
  end: DateTime(2026, 12, day + 1, 6),
  within: const Duration(hours: 7),
);

void main() {
  late DataHarness h;
  setUp(() async => h = await DataHarness.open());

  Future<Tracker> linked({
    EntryMode mode = EntryMode.once,
    AutoFillSource source = phone,
    FieldType type = FieldType.duration,
  }) => h.services.trackerService.save(
    trackerWith(
      type: type,
      goal: const Goal.atMost(3600),
      entryMode: mode,
    ).copyWith(autoFill: source),
  );

  Future<List<Entry>> entries() => h.repositories.entries.forTracker('t');
  Future<int> fill(Map<int, FillAmount> days, [AutoFillSource source = phone]) =>
      h.services.entryService.fill('t', source, <LogicalDate, FillAmount>{
        for (final MapEntry(:key, :value) in days.entries) dec(key): value,
      });

  test('fills each day once, updates it, and running again changes nothing', () async {
    await linked();
    expect(await fill({9: minutes(50), 10: minutes(20)}), 2);
    expect(await fill({9: minutes(50), 10: minutes(20)}), 0);
    h.goTo(10, 14);
    expect(await fill({10: minutes(45)}), 1);
    final all = await entries();
    expect(all.map((e) => (e.day.day, e.values['f'])).toSet(), {(9, held(50)), (10, held(45))});
    expect(all.every((e) => e.filled == const AutoFilled(phone, 'f')), isTrue);
    // Scored as any other entry.
    expect(all.first.snapshot!.goal, const Goal.atMost(3600));
  });

  test('two devices write one record, and less screen time takes nothing back', () async {
    await linked();
    await fill({10: minutes(90)});
    expect(await fill({10: minutes(30)}), 0);
    final other = await DataHarness.open(idPrefix: 'other-');
    await other.services.trackerService.save(trackerWith().copyWith(autoFill: phone));
    await other.services.entryService.fill('t', phone, {dec(10): minutes(5)});
    expect(
      (await other.repositories.entries.forTracker('t')).single.id,
      (await entries()).single.id,
    );
  });

  test('what the user logged stays, in both kinds of tracker', () async {
    for (final mode in EntryMode.values) {
      h = await DataHarness.open();
      await linked(mode: mode);
      await h.logHours(1, day: dec(9));
      expect(await fill({9: minutes(200)}), 0, reason: '$mode');
      expect((await entries()).single.values['f'], held(60));
    }
  });

  test('logging over a filled day makes it the user’s', () async {
    await linked();
    await fill({10: minutes(20)});
    await h.logHours(3);
    expect((await entries()).single.filled, isNull);
    expect(await fill({10: minutes(500)}), 0);
    expect((await entries()).single.values['f'], held(180));
  });

  test('logging beside a filled day in a tracker of many sends the filled entry away', () async {
    await linked(mode: EntryMode.many);
    await fill({10: minutes(20)});
    await h.logHours(3);
    expect(await entries(), hasLength(2));
    await fill({10: minutes(25)});
    expect((await entries()).single.values['f'], held(180));
  });

  test('a rating added to a filled night leaves it following the watch', () async {
    await h.services.trackerService.save(
      trackerWith(type: FieldType.timeRange, entryMode: EntryMode.once).copyWith(
        autoFill: sleep,
        fields: <FieldDefinition>[
          const FieldDefinition.timeRange(id: 'f', name: 'Asleep'),
          const FieldDefinition.rating(id: 'q', name: 'Quality'),
        ],
      ),
    );
    await fill({9: night(9)}, sleep);
    final entry = (await entries()).single;
    await h.services.entryService.update(
      entry.id,
      values: <String, FieldValue>{...entry.values, 'q': const RatingValue(4)},
    );
    final longer = FillAmount.range(
      total: const Duration(hours: 8),
      start: DateTime(2026, 12, 9, 23),
      end: DateTime(2026, 12, 10, 7),
      within: const Duration(hours: 8),
    );
    expect(await fill({9: longer}, sleep), 1);
    final after = (await entries()).single;
    expect(after.values['q'], const RatingValue(4));
    expect((after.values['f']! as TimeRangeValue).duration, const Duration(hours: 8));
  });

  test('a night the user logged for the morning after is not counted again', () async {
    await linked(source: sleep, type: FieldType.timeRange);
    await h.services.entryService.log(
      trackerId: 't',
      day: dec(10),
      values: <String, FieldValue>{
        'f': TimeRangeValue(start: DateTime(2026, 12, 9, 23, 10), end: DateTime(2026, 12, 10, 6)),
      },
    );
    expect(await fill({9: night(9)}, sleep), 0);
    expect(await entries(), hasLength(1));
  });

  test('deleted stays deleted, until it is brought back', () async {
    await linked();
    await fill({10: minutes(20)});
    final undo = await h.services.entryService.delete((await entries()).single.id);
    expect(await fill({10: minutes(40)}), 0);
    expect(await entries(), isEmpty);
    await undo.undo();
    expect(await fill({10: minutes(40)}), 1);
  });

  test('a skipped day, an archived tracker and a link that is off are left alone', () async {
    await linked();
    await h.services.entryService.markDaySkipped('t', dec(9));
    expect(await fill({9: minutes(20)}), 0);
    expect(await fill({10: minutes(20)}, sleep), 0);
    await h.services.trackerService.archive('t');
    expect(await fill({10: minutes(20)}), 0);
  });

  test('the link and the mark survive JSON; an unknown source reads as none', () async {
    final tracker = await linked();
    expect(Tracker.fromJson(tracker.toJson()), tracker);
    expect(Tracker.fromJson({...tracker.toJson(), 'autoFill': 'steps'}).autoFill, isNull);
    await fill({10: minutes(20)});
    final entry = (await entries()).single;
    expect(Entry.fromJson(entry.toJson()), entry);
  });

  test('a copy of a linked tracker is not linked', () async {
    await linked();
    expect((await h.services.trackerService.duplicate('t', name: 'Copy')).autoFill, isNull);
  });

  test('of two sides of one day, the user’s goes before the filled one', () {
    final clock = FixedClock(DateTime(2026, 12, 10));
    Entry entry(AutoFilled? filled, Duration later) => Entry(
      id: '$later',
      trackerId: 't',
      day: dec(10),
      loggedAt: clock.now(),
      createdAt: clock.now(),
      updatedAt: clock.now().add(later),
      filled: filled,
    );
    final mine = <Entry>[entry(null, Duration.zero)];
    final auto = <Entry>[entry(const AutoFilled(phone, 'f'), const Duration(hours: 1))];
    expect(keepsOurs(mine, auto, oursOnTie: false), isTrue);
    expect(keepsOurs(auto, mine, oursOnTie: true), isFalse);
    expect(
      keepsOurs(mine, <Entry>[entry(null, const Duration(hours: 1))], oursOnTie: true),
      isFalse,
    );
  });
}
