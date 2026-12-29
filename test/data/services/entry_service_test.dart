import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/data/services/services.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

void main() {
  late DataHarness h;
  late EntryService service;

  setUp(() async {
    h = await DataHarness.open();
    service = h.services.entryService;
  });
  tearDown(() => h.repositories.close());

  Future<List<Entry>> live() => h.repositories.entries.forTracker('t');
  Map<String, FieldValue> hours(int n) => <String, FieldValue>{
    'f': DurationValue(Duration(hours: n)),
  };

  test('logging takes the day, the instant and a snapshot of the rules', () async {
    final tracker = await h.addTracker();
    final entry = await h.logHours(3);
    expect(entry.day, dec(10));
    expect(entry.loggedAt, h.clock.now().toUtc());
    expect(entry.snapshot, tracker.currentConfig(dayStartHour: 5));
    expect((await live()).single, entry);
  });

  test('02:00 counts for the day before; the setting moves the boundary', () async {
    await h.addTracker();
    h.goTo(12, 2);
    expect((await h.logHours(1)).day, dec(11));
    h.goTo(12, 5);
    expect((await h.logHours(1)).day, dec(12));
    await h.services.settings.update((s) => s.copyWith(dayStartHour: 0));
    h.goTo(13, 2);
    expect((await h.logHours(1)).day, dec(13));
  });

  test('back-filling an earlier day uses the goal of that day', () async {
    final tracker = await h.addTracker();
    h.goTo(14);
    await h.services.trackerService.save(tracker.copyWith(goal: const Goal.atLeast(36000)));
    expect((await h.logHours(8, day: dec(11))).snapshot!.goal, tracker.goal);
    expect((await h.logHours(8)).snapshot!.goal, const Goal.atLeast(36000));
  });

  test('"many" keeps every entry; "once" keeps one, updated', () async {
    await h.addTracker();
    await h.logHours(1);
    await h.logHours(2);
    expect(await live(), hasLength(2));

    await h.addTracker(id: 'once', entryMode: EntryMode.once);
    final first = await h.logHours(1, id: 'once');
    final second = await h.logHours(2, id: 'once');
    expect(second.id, first.id);
    expect((await h.repositories.entries.forTracker('once')).single.values, hours(2));
  });

  test('two logs at the same moment still make one entry in "once" mode', () async {
    await h.addTracker(entryMode: EntryMode.once);
    await Future.wait(<Future<Entry>>[h.logHours(1), h.logHours(2)]);
    expect((await live()).single.values, hours(2));
  });

  test('values that do not fit are refused and nothing is stored', () async {
    await h.addTracker();
    await expectLater(
      service.log(trackerId: 't', values: const <String, FieldValue>{'f': NumberValue(1)}),
      throwsA(isA<EntryValidationException>()),
    );
    expect(await live(), isEmpty);
    await h.logHours(1); // A failure does not block the next log.
    expect(await live(), hasLength(1));
  });

  test('editing keeps the day and the snapshot', () async {
    final tracker = await h.addTracker();
    final entry = await h.logHours(1);
    h.goTo(12);
    await h.services.trackerService.save(tracker.copyWith(goal: const Goal.atLeast(60)));
    final edited = await service.update(entry.id, values: hours(4));
    expect((edited.day, edited.snapshot), (entry.day, entry.snapshot));
    expect(edited.values, hours(4));
    expect(edited.updatedAt, h.clock.now().toUtc());
  });

  test('reverting a replaced entry brings back its values, instant and old snapshot', () async {
    final tracker = await h.addTracker(entryMode: EntryMode.once);
    final before = await h.logHours(1);
    h.goTo(10, 20);
    await h.services.trackerService.save(tracker.copyWith(goal: const Goal.atLeast(60)));
    final after = await h.logHours(2);
    expect((after.id, after.snapshot == before.snapshot), (before.id, false));
    await service.revert(before);
    expect((await live()).single, before.copyWith(updatedAt: h.clock.now().toUtc()));
  });

  test('an old entry stays editable after its field or option was removed', () async {
    const place = FieldDefinition.singleSelect(
      id: 'place',
      name: 'Place',
      options: <SelectOption>[
        SelectOption(id: 'o1', label: 'Home'),
        SelectOption(id: 'o2', label: 'Away'),
      ],
    );
    const note = FieldDefinition.text(id: 'note', name: 'Note');
    final base = trackerWith();
    final tracker = await h.services.trackerService.save(
      base.copyWith(fields: <FieldDefinition>[...base.fields, place, note]),
    );
    const kept = <String, FieldValue>{'place': SingleSelectValue('o2'), 'note': TextValue('hi')};
    final entry = await service.log(
      trackerId: 't',
      values: <String, FieldValue>{...hours(1), ...kept},
    );
    await h.services.trackerService.save(
      tracker.copyWith(
        fields: <FieldDefinition>[
          ...base.fields,
          place.copyWith(options: <SelectOption>[place.options.first]),
        ],
      ),
    );
    final edited = await service.update(
      entry.id,
      values: <String, FieldValue>{...hours(2), 'place': const SingleSelectValue('o2')},
    );
    expect(edited.values, <String, FieldValue>{...hours(2), ...kept});
  });

  test('delete and undo', () async {
    await h.addTracker();
    final entry = await h.logHours(1);
    final token = await service.delete(entry.id);
    expect(await live(), isEmpty);
    expect((await h.repositories.entries.watchDeleted().first).single.id, entry.id);
    await token.undo();
    expect((await live()).single.id, entry.id);
  });

  test('undoing a delete in "once" mode never leaves two entries on the day', () async {
    await h.addTracker(entryMode: EntryMode.once);
    final first = await h.logHours(1);
    final token = await service.delete(first.id);
    final second = await h.logHours(2);
    expect(second.id, isNot(first.id));
    await token.undo();
    expect((await live()).single.id, first.id);
    expect((await h.repositories.entries.watchDeleted().first).single.id, second.id);
  });

  test('skipping a day: one marker, removable, replaced by logging', () async {
    await h.addTracker();
    final marker = await service.markDaySkipped('t', dec(10));
    expect(marker.isSkip, isTrue);
    expect(await service.markDaySkipped('t', dec(10)), marker);
    await service.unmarkDaySkipped('t', dec(10));
    expect(await live(), isEmpty);
    await service.markDaySkipped('t', dec(10));
    await h.logHours(1);
    expect((await live()).single.isSkip, isFalse);
  });

  test('a time goal keeps working when the day start moves into its window', () async {
    final local = await DataHarness.open(settings: const AppSettings(dayStartHour: 5));
    await local.addTracker(type: FieldType.timeOfDay, goal: const Goal.between(1380, 60));
    await local.services.settings.update((s) => s.copyWith(dayStartHour: 0));
    await local.services.entryService.log(
      trackerId: 't',
      values: const <String, FieldValue>{'f': TimeOfDayValue.at(23, 30)},
    );
    expect(await local.repositories.entries.forTracker('t'), hasLength(1));
    await local.repositories.close();
  });
}
