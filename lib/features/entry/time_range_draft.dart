import '../../core/time/logical_day.dart';
import '../../domain/models/field_value.dart';

/// What is wrong with a range being edited.
enum RangeProblem {
  /// It ends after the present moment.
  ahead,

  /// It starts and ends in the same minute.
  empty,
}

/// Two times of day on the wheels, and the rule that turns them into
/// instants on a logical day.
///
/// * A start before the day's start hour belongs to the next calendar date:
///   with a 05:00 start, 02:00 on Monday is Tuesday 02:00.
/// * The end is the first such time after the start, so 23:00 to 07:00
///   crosses midnight.
/// * A start that would lie in the future is taken from the evening before,
///   as long as the range still reaches into the chosen day. This is how last
///   night's sleep, logged this morning, comes out right.
/// * An end that is still ahead is a [RangeProblem], never a guess.
class TimeRangeDraft {
  /// Creates a draft from minutes since midnight. [original] is the stored
  /// value being edited, kept exact where the wheels were not turned.
  const TimeRangeDraft({required this.startMinutes, required this.endMinutes, this.original});

  /// The hour that ends at [now].
  factory TimeRangeDraft.lastHour(DateTime now) => TimeRangeDraft(
    startMinutes: _minutesOf(now.subtract(const Duration(hours: 1))),
    endMinutes: _minutesOf(now),
  );

  /// Edits a stored [value].
  factory TimeRangeDraft.of(TimeRangeValue value) => TimeRangeDraft(
    startMinutes: _minutesOf(value.start.toLocal()),
    endMinutes: _minutesOf(value.end.toLocal()),
    original: value,
  );

  /// The start, in minutes since midnight.
  final int startMinutes;

  /// The end, in minutes since midnight.
  final int endMinutes;

  /// The stored value being edited, if any.
  final TimeRangeValue? original;

  static int _minutesOf(DateTime time) => time.hour * 60 + time.minute;

  /// A copy with one end moved.
  TimeRangeDraft copyWith({int? startMinutes, int? endMinutes}) => TimeRangeDraft(
    startMinutes: startMinutes ?? this.startMinutes,
    endMinutes: endMinutes ?? this.endMinutes,
    original: original,
  );

  static DateTime _at(LogicalDate date, int minutes) =>
      DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);

  /// The range on [day], and what keeps it from being saved, if anything.
  (TimeRangeValue, RangeProblem?) resolve({
    required LogicalDate day,
    required LogicalDay logicalDay,
    required DateTime now,
  }) {
    final source = original;
    final before = source == null ? null : TimeRangeDraft.of(source);
    final sameStart = before?.startMinutes == startMinutes;
    final sameEnd = before?.endMinutes == endMinutes;
    if (source != null && sameStart && sameEnd) return (source, null);

    var shifted = false;
    DateTime start;
    if (source != null && sameStart) {
      start = source.start.toLocal();
    } else {
      final date = startMinutes >= logicalDay.startHour * 60 ? day : day.next;
      start = _at(date, startMinutes);
      if (start.isAfter(now)) {
        shifted = true;
        start = _at(date.previous, startMinutes);
      }
    }

    DateTime end;
    final startDate = LogicalDate(start.year, start.month, start.day);
    final keptEnd = source?.end.toLocal();
    if (keptEnd != null &&
        sameEnd &&
        !keptEnd.isBefore(start) &&
        keptEnd.difference(start) < const Duration(days: 1)) {
      end = keptEnd;
    } else if (endMinutes == _minutesOf(start)) {
      end = start;
    } else {
      end = _at(endMinutes > _minutesOf(start) ? startDate : startDate.next, endMinutes);
    }

    final span = end.difference(start);
    final paused = source?.paused ?? Duration.zero;
    final value = TimeRangeValue(
      start: start,
      end: end,
      paused: paused < span ? paused : Duration.zero,
    );
    final RangeProblem? problem;
    if (end.isAfter(now) || (shifted && !end.isAfter(logicalDay.startOf(day)))) {
      problem = RangeProblem.ahead;
    } else if (span < const Duration(minutes: 1)) {
      problem = RangeProblem.empty;
    } else {
      problem = null;
    }
    return (value, problem);
  }
}
