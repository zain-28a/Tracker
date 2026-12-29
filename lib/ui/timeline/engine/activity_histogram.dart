import 'dart:ui' show Color;

import '../../../core/time/logical_day.dart';
import '../timeline_items.dart';

/// The time logged in one bucket, split by colour.
class ActivityBucket {
  /// Creates a bucket for [startMs]..[endMs].
  ActivityBucket(this.startMs, this.endMs, this.days);

  /// The bucket's extent.
  final double startMs, endMs;

  /// How many days it averages over.
  final int days;

  /// Milliseconds logged per colour, largest overall colour first.
  final Map<Color, double> byColor = {};

  /// Milliseconds logged in all.
  double get totalMs => byColor.values.fold(0, (sum, ms) => sum + ms);

  /// Hours logged per day.
  double get hoursPerDay => totalMs / 3600000 / days;
}

/// Logged time per logical day and per week: what the thread shows when it is
/// too far away to show the sessions themselves.
class ActivityHistogram {
  /// Adds up [spans]; a running one counts up to [nowMs].
  factory ActivityHistogram(List<TimelineSpan> spans, double nowMs, LogicalDay logicalDay) {
    final totals = <Color, double>{};
    final perDay = <LogicalDate, Map<Color, double>>{};
    for (final span in spans) {
      final start = span.start.millisecondsSinceEpoch.toDouble();
      final end = span.end?.millisecondsSinceEpoch.toDouble() ?? nowMs;
      if (end <= start) continue;
      totals.update(span.color, (ms) => ms + end - start, ifAbsent: () => end - start);
      var date = logicalDay.dateOf(span.start);
      var from = start;
      while (from < end) {
        final dayEnd = logicalDay.endOf(date).millisecondsSinceEpoch.toDouble();
        final to = dayEnd < end ? dayEnd : end;
        (perDay[date] ??= {}).update(span.color, (ms) => ms + to - from, ifAbsent: () => to - from);
        from = to;
        date = date.next;
      }
    }
    // One order everywhere, so a colour keeps its place from bar to bar.
    final order = totals.keys.toList()..sort((a, b) => totals[b]!.compareTo(totals[a]!));
    List<ActivityBucket> bucketsOf(int days, LogicalDate Function(LogicalDate) floor) {
      final grouped = <LogicalDate, Map<Color, double>>{};
      for (final MapEntry(key: date, value: colors) in perDay.entries) {
        final into = grouped[floor(date)] ??= {};
        colors.forEach((color, ms) => into.update(color, (v) => v + ms, ifAbsent: () => ms));
      }
      final buckets = <ActivityBucket>[];
      for (final date in grouped.keys.toList()..sort()) {
        final bucket = ActivityBucket(
          logicalDay.startOf(date).millisecondsSinceEpoch.toDouble(),
          logicalDay.startOf(date.addDays(days)).millisecondsSinceEpoch.toDouble(),
          days,
        );
        for (final color in order) {
          final ms = grouped[date]![color];
          if (ms != null) bucket.byColor[color] = ms;
        }
        buckets.add(bucket);
      }
      return buckets;
    }

    return ActivityHistogram._(
      bucketsOf(1, (date) => date),
      bucketsOf(7, (date) => date.addDays(-((date.weekday - kWeekStart) % 7))),
    );
  }

  const ActivityHistogram._(this.days, this.weeks);

  /// One bucket per logical day that has something, in order.
  final List<ActivityBucket> days;

  /// One bucket per week that has something, in order.
  final List<ActivityBucket> weeks;
}
