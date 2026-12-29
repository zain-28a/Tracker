import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/theme/app_colors.dart';
import 'cartesian_chart.dart';
import 'cartesian_painters.dart';
import 'chart_layout.dart';
import 'chart_point.dart';
import 'chart_scale.dart';
import 'chart_scrub.dart';
import 'monotone_curve.dart';

/// A smooth line over a soft fill that fades out, with the last point marked.
///
/// The line draws itself in from the left once per visit and can be read by
/// dragging, tapping, hovering or with the arrow keys: a hairline and a dot
/// glide along the curve and a bubble names the point. Time runs left to
/// right in every language.
///
/// ```dart
/// AreaLineChart(
///   points: points,                // oldest first, texts already localised
///   semanticLabel: summary,        // the chart in one sentence
///   onSelected: (index) => ...,    // drive a RollingNumber with scrubbing: true
/// )
/// ```
class AreaLineChart extends StatelessWidget {
  /// Creates a line chart.
  const AreaLineChart({
    super.key,
    required this.points,
    required this.semanticLabel,
    this.color = AppColors.ink,
    this.height = 180,
    this.showAxis = true,
    this.showBubble = true,
    this.bridgeGaps = false,
    this.zeroBased = true,
    this.minY,
    this.maxY,
    this.minTickStep,
    this.goal,
    this.formatAxis = defaultAxisFormat,
    this.emptyLabel,
    this.activation = ScrubActivation.drag,
    this.visitKey,
    this.onSelected,
  });

  /// The data, oldest first and evenly spaced.
  final List<ChartPoint> points;

  /// The whole chart in one sentence, for assistive technology.
  final String semanticLabel;

  /// The line's colour: white, or the tracker's own.
  final Color color;

  /// The height, labels and bubble included.
  final double height;

  /// Whether to draw grid lines, values and point names. Turn it off for the
  /// small chart of a hero tile.
  final bool showAxis;

  /// Whether a bubble names the inspected point. Turn it off when a figure
  /// above the chart follows [onSelected] instead.
  final bool showBubble;

  /// Whether the line crosses points without data. By default it breaks.
  final bool bridgeGaps;

  /// Whether the axis starts at zero.
  final bool zeroBased;

  /// Fixes the bottom of the axis.
  final double? minY;

  /// Fixes the top of the axis, for example 100 for a percentage.
  final double? maxY;

  /// The smallest distance between ticks: 1 for counts.
  final double? minTickStep;

  /// The value of a dashed goal line.
  final double? goal;

  /// Formats a tick value.
  final String Function(double value) formatAxis;

  /// Shown in the middle when there is no data.
  final String? emptyLabel;

  /// How a finger starts to inspect.
  final ScrubActivation activation;

  /// Remembers in the route that the line has drawn itself in, for a chart
  /// inside a lazy list. Unique within the route.
  final Object? visitKey;

  /// Called when the inspected index changes; `null` when it ends.
  final ValueChanged<int?>? onSelected;

  @override
  Widget build(BuildContext context) => CartesianChart(
    points: points,
    scale: ChartScale.fit(
      points.map((p) => p.value),
      include: goal,
      zeroBased: zeroBased,
      min: minY,
      max: maxY,
      minStep: minTickStep,
    ),
    marks: LineMarks(color: color, bridgeGaps: bridgeGaps),
    semanticLabel: semanticLabel,
    height: height,
    showAxis: showAxis,
    showBubble: showBubble,
    formatAxis: formatAxis,
    activation: activation,
    goal: goal,
    emptyLabel: emptyLabel,
    visitKey: visitKey,
    onSelected: onSelected,
  );
}

/// Places and draws the line of an [AreaLineChart] and of a `Sparkline`.
class LineMarks extends SeriesMarks {
  /// Creates the marks. [strokeWidth], [dotRadius] and [haloRadius] shrink
  /// for a sparkline.
  const LineMarks({
    required this.color,
    this.bridgeGaps = false,
    this.strokeWidth = 2,
    this.dotRadius = 4,
    this.haloRadius = 8,
    this.fillOpacity = 0.26,
  });

  /// The line's colour.
  final Color color;

  /// Whether the line crosses missing points.
  final bool bridgeGaps;

  /// The width of the line.
  final double strokeWidth;

  /// The radius of the last point.
  final double dotRadius;

  /// The radius of the light around the last point. Also the room kept at
  /// both ends of the plot.
  final double haloRadius;

  /// The opacity at the top of the fill.
  final double fillOpacity;

  @override
  double get topRoom => haloRadius;

  @override
  bool get revealsByClip => true;

  @override
  bool get selectsEmpty => false;

  @override
  Duration entranceDuration(int count) => AppDurations.chartDraw;

  @override
  double xOf(double index, int count, Rect plot) {
    if (count < 2) return plot.center.dx;
    final room = plot.width - haloRadius * 2;
    return plot.left + haloRadius + room * index / (count - 1);
  }

  @override
  int indexAt(double x, int count, Rect plot) {
    final room = plot.width - haloRadius * 2;
    if (count < 2 || room <= 0) return 0;
    return ((x - plot.left - haloRadius) / room * (count - 1)).round().clamp(0, count - 1);
  }

  List<Offset> _offsets(PlotModel model, List<int> run, Rect plot) => <Offset>[
    for (final i in run)
      Offset(
        xOf(i.toDouble(), model.points.length, plot),
        plot.bottom - model.fractions[i]! * plot.height,
      ),
  ];

  @override
  void paint(
    Canvas canvas,
    PlotModel model,
    Rect plot, {
    required double drawn,
    required double selected,
    required double emphasis,
  }) {
    final runs = <List<Offset>>[
      for (final run in valueRuns(model.fractions, bridge: bridgeGaps)) _offsets(model, run, plot),
    ];
    if (runs.isEmpty) return;
    final line = Path();
    final area = Path();
    final lone = <Offset>[];
    var top = plot.bottom;
    for (final run in runs) {
      for (final point in run) {
        if (point.dy < top) top = point.dy;
      }
      if (run.length == 1) {
        lone.add(run.single);
        continue;
      }
      final path = MonotoneCurve(run).toPath();
      line.addPath(path, Offset.zero);
      area.addPath(
        path
          ..lineTo(run.last.dx, plot.bottom)
          ..lineTo(run.first.dx, plot.bottom)
          ..close(),
        Offset.zero,
      );
    }
    if (fillOpacity > 0 && top < plot.bottom) {
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              color.withValues(alpha: fillOpacity),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(plot.left, top, plot.right, plot.bottom)),
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    final fill = Paint()..color = color;
    for (final point in lone) {
      canvas.drawCircle(point, strokeWidth, fill);
    }
    final last = runs.last.last;
    canvas
      ..drawCircle(last, haloRadius, Paint()..color = color.withValues(alpha: 0.18))
      ..drawCircle(last, dotRadius, fill);
  }

  @override
  Offset? anchorAt(PlotModel model, double index, Rect plot) {
    final runs = valueRuns(model.fractions, bridge: true);
    if (runs.isEmpty) return null;
    final x = xOf(index, model.points.length, plot);
    return Offset(x, MonotoneCurve(_offsets(model, runs.single, plot)).yAt(x));
  }

  @override
  bool get hairlineStopsAtMark => false;

  @override
  void paintMarker(Canvas canvas, Offset anchor, double opacity) {
    canvas
      ..drawCircle(anchor, 6, Paint()..color = AppColors.black.withValues(alpha: opacity))
      ..drawCircle(anchor, 4, Paint()..color = color.withValues(alpha: color.a * opacity));
  }

  @override
  bool operator ==(Object other) =>
      other is LineMarks &&
      other.color == color &&
      other.bridgeGaps == bridgeGaps &&
      other.strokeWidth == strokeWidth &&
      other.dotRadius == dotRadius &&
      other.haloRadius == haloRadius &&
      other.fillOpacity == fillOpacity;

  @override
  int get hashCode =>
      Object.hash(color, bridgeGaps, strokeWidth, dotRadius, haloRadius, fillOpacity);
}
