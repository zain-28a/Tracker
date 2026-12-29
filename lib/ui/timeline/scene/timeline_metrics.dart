import 'dart:math' as math;

/// Where everything stands, from the size of the view.
///
/// Top to bottom: the axis heading, the axis labels, a caption row that is
/// always free of lines, the lanes of the branches, the thread, the captions
/// of logged ranges, and the rows of pendants. Above the thread is what slipped,
/// on it what happened, below it what is planned.
class TimelineMetrics {
  /// Lays out a view of [width] x [height]. [insetTop] and [insetBottom] are
  /// covered by floating bars. [textScale] is the user's text size.
  factory TimelineMetrics({
    required double width,
    required double height,
    double insetTop = 0,
    double insetBottom = 0,
    double textScale = 1,
  }) {
    final contextY = insetTop + 18 * textScale;
    final axisY = contextY + 27 * textScale;
    final captionY = axisY + 29 * textScale;
    final lanesTop = captionY + 12 * textScale;
    final bottom = height - insetBottom - 6;
    final available = math.max(0.0, bottom - lanesTop);
    final threadY = (lanesTop + available * 0.5).roundToDouble();

    final labelHeight = 24 * textScale;
    final laneRoom = threadY - _firstLane - labelHeight - lanesTop;
    final minSpacing = 34 * textScale;
    final maxLanes = (laneRoom / minSpacing).floor().clamp(0, 6) + 1;
    final laneSpacing = maxLanes == 1
        ? minSpacing
        : (laneRoom / (maxLanes - 1)).clamp(minSpacing, 50 * textScale);

    final pendantTop = threadY + _barReach + 24 * textScale;
    final minRow = 42 * textScale;
    final rowRoom = math.max(0.0, bottom - pendantTop);
    final pendantRows = (rowRoom / minRow).floor().clamp(0, 6);
    final rowHeight = pendantRows == 0
        ? minRow
        : (rowRoom / pendantRows).clamp(minRow, 54 * textScale);

    return TimelineMetrics._(
      width: width,
      height: height,
      textScale: textScale,
      contextY: contextY,
      axisY: axisY,
      captionY: captionY,
      threadY: threadY,
      maxLanes: maxLanes,
      laneSpacing: laneSpacing.toDouble(),
      pendantTop: pendantTop,
      pendantRows: pendantRows,
      rowHeight: rowHeight.toDouble(),
      bottom: bottom,
    );
  }

  const TimelineMetrics._({
    required this.width,
    required this.height,
    required this.textScale,
    required this.contextY,
    required this.axisY,
    required this.captionY,
    required this.threadY,
    required this.maxLanes,
    required this.laneSpacing,
    required this.pendantTop,
    required this.pendantRows,
    required this.rowHeight,
    required this.bottom,
  });

  static const double _firstLane = 46;
  static const double _barReach = 22;

  /// The size of the view.
  final double width, height;

  /// The user's text size.
  final double textScale;

  /// The middle of the axis heading.
  final double contextY;

  /// The middle of the axis labels.
  final double axisY;

  /// The middle of the row kept free for a selected item's caption.
  final double captionY;

  /// The thread.
  final double threadY;

  /// How many lanes there are above the thread.
  final int maxLanes;

  /// The distance between two lanes.
  final double laneSpacing;

  /// The top of the first row of pendants.
  final double pendantTop;

  /// How many rows of pendants there are.
  final int pendantRows;

  /// The height of a row of pendants.
  final double rowHeight;

  /// The lowest line content may reach.
  final double bottom;

  /// How far bars of logged time reach on either side of the thread.
  double get barReach => _barReach;

  /// How far the beam of now reaches up and down from the thread.
  double get beamReach => 44;

  /// How far a deadline mark floats above the thread, to its middle.
  static const double deadlineRise = 18;

  /// How far a deadline mark reaches from its middle.
  static const double deadlineReach = 7;

  /// The height of [lane]; lane 1 is next to the thread.
  double laneY(int lane) => threadY - _firstLane - (lane - 1) * laneSpacing;

  /// The top of [row] of pendants, from 0.
  double rowY(int row) => pendantTop + row * rowHeight;
}
