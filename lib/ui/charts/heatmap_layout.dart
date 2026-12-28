import 'dart:math' as math;
import 'dart:ui';

import '../../core/time/logical_day.dart';

/// The discrete level of a day's [score] (0 to 1): 0 for nothing, then 1 to
/// [levels] in equal steps. Only a full score reaches the top step's end, and
/// any score above zero is at least level 1.
int heatLevel(double? score, {int levels = 4}) {
  if (score == null || score.isNaN || score <= 0) return 0;
  return (score * levels - 1e-9).ceil().clamp(1, levels);
}

/// The geometry of a calendar heatmap: one column per week, one row per
/// weekday, time running left to right.
///
/// When the columns would become too narrow to touch, the weeks wrap into
/// bands stacked from oldest to newest, so a whole year fits a phone without
/// scrolling sideways.
class HeatmapLayout {
  /// Lays out [first] to [last], both included, in [width].
  ///
  /// [firstWeekday] is the top row (1 is Monday). [headroom] is kept free at
  /// the top, and [labelHeight] above each band for the month names.
  factory HeatmapLayout({
    required LogicalDate first,
    required LogicalDate last,
    required int firstWeekday,
    required double width,
    double headroom = 0,
    double labelHeight = 0,
    double minPitch = 11,
    double maxPitch = 18,
    double bandGap = 10,
  }) {
    assert(!last.isBefore(first));
    assert(firstWeekday >= DateTime.monday && firstWeekday <= DateTime.sunday);
    final days = last.differenceInDays(first) + 1;
    final offset = (first.weekday - firstWeekday + 7) % 7;
    final weeks = ((days + offset) / 7).ceil();
    final fitting = math.max(1, (width / minPitch).floor());
    final bands = (weeks / fitting).ceil();
    final columns = (weeks / bands).ceil();
    return HeatmapLayout._(
      first: first,
      days: days,
      offset: offset,
      weeks: weeks,
      bands: bands,
      columns: columns,
      pitch: math.min(maxPitch, math.max(0, width / columns)),
      headroom: headroom,
      labelHeight: labelHeight,
      bandGap: bandGap,
      width: width,
    );
  }

  const HeatmapLayout._({
    required this.first,
    required this.days,
    required this.offset,
    required this.weeks,
    required this.bands,
    required this.columns,
    required this.pitch,
    required this.headroom,
    required this.labelHeight,
    required this.bandGap,
    required this.width,
  });

  /// The first day.
  final LogicalDate first;

  /// How many days there are.
  final int days;

  /// The row of the first day.
  final int offset;

  /// How many weeks the days touch.
  final int weeks;

  /// How many bands the weeks are wrapped into.
  final int bands;

  /// How many weeks a band holds.
  final int columns;

  /// The distance between two neighbouring cells.
  final double pitch;

  /// Free room at the top.
  final double headroom;

  /// The height of the month names above each band.
  final double labelHeight;

  /// The space between two bands.
  final double bandGap;

  /// The width laid out in.
  final double width;

  double get _bandHeight => labelHeight + pitch * 7;

  /// The height of everything.
  double get height => headroom + _bandHeight * bands + bandGap * (bands - 1);

  /// The side of a cell: the pitch less a gap.
  double get cell => math.max(0, pitch - math.max(1.5, pitch * 0.16));

  /// The date of day [index].
  LogicalDate dateAt(int index) => first.addDays(index);

  /// The index of [date], or `null` when it is outside.
  int? indexOf(LogicalDate date) {
    final index = date.differenceInDays(first);
    return index < 0 || index >= days ? null : index;
  }

  /// The top of the cells of [band].
  double bandTop(int band) => headroom + (_bandHeight + bandGap) * band + labelHeight;

  /// The cell of day [index].
  Rect cellAt(int index) {
    final slot = index + offset;
    final week = slot ~/ 7;
    return Rect.fromLTWH(
      (week % columns) * pitch,
      bandTop(week ~/ columns) + (slot % 7) * pitch,
      cell,
      cell,
    );
  }

  /// The day whose cell is nearest to [position].
  int indexAt(Offset position) {
    if (pitch <= 0) return 0;
    final band = ((position.dy - headroom + bandGap / 2) / (_bandHeight + bandGap)).floor().clamp(
      0,
      bands - 1,
    );
    final column = (position.dx / pitch).floor().clamp(0, columns - 1);
    final row = ((position.dy - bandTop(band)) / pitch).floor().clamp(0, 6);
    return ((band * columns + column) * 7 + row - offset).clamp(0, days - 1);
  }

  /// The days that open a month, as day indexes: where month names go. The
  /// name sits over the first week that begins in the month.
  List<int> get monthStarts => <int>[
    for (var week = 0; week < weeks; week++)
      if (math.max(0, week * 7 - offset) case final index
          when week == 0 || dateAt(index).month != dateAt(math.max(0, index - 7)).month)
        index,
  ];
}
