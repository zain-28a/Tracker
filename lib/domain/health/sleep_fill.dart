import '../../core/time/logical_day.dart';
import '../models/field.dart';
import '../models/field_value.dart';
import 'health_data.dart';

/// What a source measured on one day, to be written into a tracker.
class FillAmount {
  /// A plain amount of time.
  const FillAmount(this.total) : start = null, end = null, within = Duration.zero;

  /// An amount with the stretch of time that holds the main part of it.
  const FillAmount.range({
    required this.total,
    required DateTime this.start,
    required DateTime this.end,
    required this.within,
  });

  /// The whole amount of the day.
  final Duration total;

  /// Where the main stretch begins and ends, if there is one.
  final DateTime? start, end;

  /// How much counts of that stretch.
  final Duration within;

  /// The value for a field of [type], or `null` when it cannot hold this or
  /// there is nothing to hold.
  FieldValue? valueFor(FieldType type) {
    if (total < const Duration(seconds: 1)) return null;
    if (type == FieldType.duration) return DurationValue(total);
    final (from, to) = (start, end);
    if (type != FieldType.timeRange || from == null || to == null) return null;
    final paused = to.difference(from) - within;
    return TimeRangeValue(start: from, end: to, paused: paused.isNegative ? Duration.zero : paused);
  }
}

/// Two stretches of sleep with no more than this between them are one night.
const Duration _oneNight = Duration(hours: 2);

/// What [sleep] gives for each of [dates] that has any, by the same rule as
/// [healthDays]: a sleep belongs to the logical day it began on.
///
/// The amount is all the sleep of the day, naps included. The stretch is the
/// longest sleep, with short gaps joined: a nap in the afternoon does not
/// become the beginning of the night.
Map<LogicalDate, FillAmount> sleepFill(
  List<LogicalDate> dates, {
  required LogicalDay day,
  required SleepData sleep,
}) {
  final result = <LogicalDate, FillAmount>{};
  for (final figures in healthDays(dates, day: day, sleep: sleep)) {
    if (!figures.hasSleep) continue;
    final nights = <List<HealthSpan>>[];
    for (final span in figures.sleeps) {
      if (nights.isNotEmpty && span.start.difference(nights.last.last.end) <= _oneNight) {
        nights.last.add(span);
      } else {
        nights.add(<HealthSpan>[span]);
      }
    }
    ({List<HealthSpan> spans, Duration asleep})? main;
    for (final spans in nights) {
      final asleep = asleepIn(spans, sleep.awake);
      if (main == null || asleep > main.asleep) main = (spans: spans, asleep: asleep);
    }
    result[figures.date] = FillAmount.range(
      total: figures.asleep,
      start: main!.spans.first.start,
      end: main.spans.last.end,
      within: main.asleep,
    );
  }
  return result;
}
