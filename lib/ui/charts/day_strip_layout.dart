import 'dart:ui';

import '../../core/time/logical_day.dart';
import 'chart_layout.dart';

/// A stretch of time to show on a `DayStrip`: a logged time range or a timer
/// session.
class DayStripRange {
  /// Creates a range. A `null` [end] means it is still running.
  const DayStripRange({required this.start, required this.end, required this.color, this.label});

  /// When it started.
  final DateTime start;

  /// When it ended, or `null` while it runs.
  final DateTime? end;

  /// The tracker's colour.
  final Color color;

  /// What it is, for assistive technology.
  final String? label;

  @override
  bool operator ==(Object other) =>
      other is DayStripRange &&
      other.start == start &&
      other.end == end &&
      other.color == color &&
      other.label == label;

  @override
  int get hashCode => Object.hash(start, end, color, label);
}

/// A range placed on the strip: fractions of the logical day.
class DayStripSegment {
  /// Creates a segment.
  const DayStripSegment(this.range, this.from, this.to);

  /// The range it shows.
  final DayStripRange range;

  /// Where it begins, 0 to 1.
  final double from;

  /// Where it ends, 0 to 1.
  final double to;
}

/// Places [ranges] on logical day [date], earliest first.
///
/// Ranges are cut to the day, a running range ends at [now], and ranges that
/// do not touch the day (or end before they start) are left out.
List<DayStripSegment> dayStripSegments(
  Iterable<DayStripRange> ranges, {
  required LogicalDay day,
  required LogicalDate date,
  required DateTime now,
}) {
  final start = day.startOf(date);
  final end = day.endOf(date);
  final segments = <DayStripSegment>[
    for (final range in ranges)
      if (range.end ?? now case final stop
          when !stop.isBefore(range.start) && range.start.isBefore(end) && stop.isAfter(start))
        DayStripSegment(range, day.fractionOf(date, range.start), day.fractionOf(date, stop)),
  ];
  return segments..sort((a, b) => a.from.compareTo(b.from));
}

/// Where the labels under the strip go.
class DayStripLabels {
  /// Creates a placement.
  const DayStripLabels({required this.nowLeft, required this.showStart, required this.showEnd});

  /// The left edge of the "now" label, or `null` without one.
  final double? nowLeft;

  /// Whether the label of the day's start has room.
  final bool showStart;

  /// Whether the label of the day's end has room.
  final bool showEnd;

  /// Centres the "now" label under its bead at [nowX], kept inside [width].
  /// An end label it would touch gives way.
  factory DayStripLabels.place({
    required double width,
    required double startWidth,
    required double endWidth,
    double? nowX,
    double nowWidth = 0,
    double gap = 8,
  }) {
    if (nowX == null || nowWidth <= 0) {
      return DayStripLabels(
        nowLeft: null,
        showStart: true,
        showEnd: startWidth + gap + endWidth <= width,
      );
    }
    final left = clampedLeft(nowX, nowWidth, width);
    return DayStripLabels(
      nowLeft: left,
      showStart: left >= startWidth + gap,
      showEnd: left + nowWidth <= width - endWidth - gap,
    );
  }
}
