import 'package:disciline/domain/health/health_data.dart';
import 'package:disciline/domain/health/sleep_fill.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int day, int hour, [int minute = 0]) => DateTime(2026, 12, day, hour, minute);
LogicalDate dec(int day) => LogicalDate(2026, 12, day);
HealthSpan span(DateTime from, DateTime to) => HealthSpan(from, to);

Map<LogicalDate, FillAmount> fill(List<HealthSpan> sessions, [List<HealthSpan> awake = const []]) =>
    sleepFill(
      <LogicalDate>[dec(8), dec(9), dec(10)],
      day: const LogicalDay(),
      sleep: SleepData(sessions: sessions, awake: awake),
    );

TimeRangeValue rangeOf(FillAmount? amount) =>
    amount!.valueFor(FieldType.timeRange)! as TimeRangeValue;

void main() {
  test('a sleep belongs to the day it began on, after midnight too', () {
    expect(fill([span(at(9, 23, 30), at(10, 7))]).keys, <LogicalDate>[dec(9)]);
    expect(fill([span(at(10, 1), at(10, 8))]).keys, <LogicalDate>[dec(9)]);
  });

  test('time awake does not count, and the range keeps its ends', () {
    final night = fill([span(at(9, 23), at(10, 7))], [span(at(10, 3), at(10, 3, 30))])[dec(9)];
    final range = rangeOf(night);
    expect(
      (range.start, range.end, range.duration),
      (at(9, 23), at(10, 7), const Duration(hours: 7, minutes: 30)),
    );
    expect(
      night!.valueFor(FieldType.duration),
      const DurationValue(Duration(hours: 7, minutes: 30)),
    );
  });

  test('a nap adds to the length and does not begin the night', () {
    final day = fill([span(at(9, 15), at(9, 16)), span(at(9, 23), at(10, 6))])[dec(9)];
    expect(rangeOf(day).start, at(9, 23));
    expect(rangeOf(day).duration, const Duration(hours: 7));
    expect(day!.valueFor(FieldType.duration), const DurationValue(Duration(hours: 8)));
  });

  test('a night recorded in two parts is one range without its gap', () {
    final range = rangeOf(fill([span(at(9, 22), at(10, 1)), span(at(10, 2), at(10, 4))])[dec(9)]);
    expect(
      (range.start, range.end, range.duration),
      (at(9, 22), at(10, 4), const Duration(hours: 5)),
    );
  });

  test('no sleep gives nothing, and other fields cannot hold one', () {
    expect(fill(const []), isEmpty);
    expect(fill([span(at(9, 23), at(10, 7))])[dec(9)]!.valueFor(FieldType.number), isNull);
    expect(const FillAmount(Duration.zero).valueFor(FieldType.duration), isNull);
  });
}
