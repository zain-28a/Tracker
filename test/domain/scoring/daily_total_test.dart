import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

void main() {
  double? total(Tracker tracker, List<Entry> entries) =>
      dailyTotal(entries, fieldId: 'f', type: tracker.primaryField!.type, dayStartHour: 5);

  test('no entries gives no total, not zero', () {
    expect(total(trackerWith(), <Entry>[]), isNull);
  });

  test('durations add up, in seconds', () {
    final t = trackerWith();
    expect(total(t, <Entry>[minutesOn(t, dec(3), 25), minutesOn(t, dec(3), 50)]), 75 * 60);
  });

  test('time ranges add up their durations, pauses left out', () {
    final t = trackerWith(type: FieldType.timeRange);
    final a = logOn(
      t,
      dec(3),
      TimeRangeValue(start: DateTime.utc(2026, 12, 3, 9), end: DateTime.utc(2026, 12, 3, 10)),
    );
    final b = logOn(
      t,
      dec(3),
      TimeRangeValue(
        start: DateTime.utc(2026, 12, 3, 14),
        end: DateTime.utc(2026, 12, 3, 15),
        paused: const Duration(minutes: 20),
      ),
    );
    expect(total(t, <Entry>[a, b]), 3600 + 2400);
  });

  test('numbers add up', () {
    final t = trackerWith(type: FieldType.number);
    expect(
      total(t, <Entry>[
        logOn(t, dec(3), const NumberValue(1.5)),
        logOn(t, dec(3), const NumberValue(2)),
      ]),
      3.5,
    );
  });

  test('yes/no is 1 when any entry says yes', () {
    final t = trackerWith(type: FieldType.yesNo);
    expect(total(t, <Entry>[logOn(t, dec(3), const YesNoValue(false))]), 0);
    expect(
      total(t, <Entry>[
        logOn(t, dec(3), const YesNoValue(false)),
        logOn(t, dec(3), const YesNoValue(true)),
      ]),
      1,
    );
  });

  test('ratings take the mean', () {
    final t = trackerWith(type: FieldType.rating);
    expect(
      total(t, <Entry>[
        logOn(t, dec(3), const RatingValue(4)),
        logOn(t, dec(3), const RatingValue(9)),
      ]),
      6.5,
    );
  });

  test('a time of day takes the most recently logged value', () {
    final t = trackerWith(type: FieldType.timeOfDay);
    final early = logOn(
      t,
      dec(3),
      const TimeOfDayValue.at(7, 0),
      loggedAt: DateTime.utc(2026, 12, 3, 8),
    );
    final late = logOn(
      t,
      dec(3),
      const TimeOfDayValue.at(6, 30),
      loggedAt: DateTime.utc(2026, 12, 3, 9),
    );
    expect(total(t, <Entry>[late, early]), 90); // 06:30 is 90 minutes after 05:00
  });

  test('selections and text have no total', () {
    final t = trackerWith(type: FieldType.text);
    expect(total(t, <Entry>[logOn(t, dec(3), const TextValue('note'))]), isNull);
  });

  test('skip markers, deleted entries and other fields are ignored', () {
    final t = trackerWith();
    final deleted = minutesOn(t, dec(3), 30).copyWith(deletedAt: fixtureInstant);
    final otherField = Entry(
      id: 'x',
      trackerId: t.id,
      day: dec(3),
      loggedAt: fixtureInstant,
      values: const <String, FieldValue>{'g': DurationValue(Duration(hours: 5))},
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
    );
    expect(total(t, <Entry>[deleted, skipOn(t, dec(3)), otherField]), isNull);
    expect(total(t, <Entry>[deleted, minutesOn(t, dec(3), 10)]), 600);
  });
}
