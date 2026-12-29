import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/entry/time_range_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

void main() {
  const rule = LogicalDay();
  DateTime at(int day, int hour, [int minute = 0]) => DateTime(2026, 12, day, hour, minute);

  (TimeRangeValue, RangeProblem?) range(
    int start,
    int end, {
    required int day,
    required DateTime now,
    TimeRangeValue? original,
  }) => TimeRangeDraft(
    startMinutes: start * 60,
    endMinutes: end * 60,
    original: original,
  ).resolve(day: dec(day), logicalDay: rule, now: now);

  test('hours of the day stand on its date', () {
    final (value, problem) = range(9, 11, day: 10, now: at(10, 12));
    expect((value.start, value.end, problem), (at(10, 9), at(10, 11), null));
  });

  test('hours after midnight belong to the evening before 05:00', () {
    final (value, problem) = range(1, 3, day: 9, now: at(10, 12));
    expect((value.start, value.end, problem), (at(10, 1), at(10, 3), null));
  });

  test('an earlier end is on the next date', () {
    final (value, problem) = range(23, 7, day: 8, now: at(10, 12));
    expect((value.start, value.end, problem), (at(8, 23), at(9, 7), null));
  });

  test("last night's sleep, logged for today this morning", () {
    final (value, problem) = range(23, 7, day: 10, now: at(10, 8));
    expect((value.start, value.end, problem), (at(9, 23), at(10, 7), null));
  });

  test('time that has not come cannot be logged', () {
    expect(range(18, 20, day: 10, now: at(10, 19)).$2, RangeProblem.ahead);
    expect(range(20, 21, day: 10, now: at(10, 19)).$2, RangeProblem.ahead);
    // It ended before 05:00, so it is wholly the day before.
    expect(range(23, 4, day: 10, now: at(10, 8)).$2, RangeProblem.ahead);
  });

  test('the same start and end is empty', () {
    expect(range(9, 9, day: 10, now: at(10, 12)).$2, RangeProblem.empty);
  });

  test('a stored range stays exact where the wheels were not turned', () {
    final original = TimeRangeValue(
      start: DateTime(2026, 12, 10, 9, 0, 41),
      end: DateTime(2026, 12, 10, 10, 0, 12),
      paused: const Duration(minutes: 5),
    );
    expect(range(9, 10, day: 10, now: at(10, 12), original: original).$1, original);
    final (longer, problem) = range(9, 11, day: 10, now: at(10, 12), original: original);
    expect((longer.start, longer.end, problem), (original.start, at(10, 11), null));
    expect(longer.paused, original.paused);
  });
}
