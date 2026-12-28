import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/motion/app_curves.dart';
import '../../core/theme/app_colors.dart';
import 'cartesian_chart.dart';
import 'cartesian_painters.dart';
import 'chart_point.dart';
import 'chart_scale.dart';
import 'chart_scrub.dart';

/// Bars that grow from the zero line, one after the other from the left, once
/// per visit.
///
/// Inspecting a bar dims the others. A value of zero leaves a thin foot, so
/// "nothing done" reads differently from "no data", which leaves nothing.
class BarChart extends StatelessWidget {
  /// Creates a bar chart.
  const BarChart({
    super.key,
    required this.points,
    required this.semanticLabel,
    this.color = AppColors.ink,
    this.height = 180,
    this.showAxis = true,
    this.showBubble = true,
    this.maxY,
    this.minTickStep,
    this.goal,
    this.formatAxis = defaultAxisFormat,
    this.emptyLabel,
    this.activation = ScrubActivation.drag,
    this.visitKey,
    this.onSelected,
  });

  /// The data, oldest first.
  final List<ChartPoint> points;

  /// The whole chart in one sentence, for assistive technology.
  final String semanticLabel;

  /// The colour of the bars.
  final Color color;

  /// The height, labels and bubble included.
  final double height;

  /// Whether to draw grid lines, values and bar names.
  final bool showAxis;

  /// Whether a bubble names the inspected bar.
  final bool showBubble;

  /// Fixes the top of the axis.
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

  /// Remembers in the route that the bars have grown. Unique in the route.
  final Object? visitKey;

  /// Called when the inspected index changes; `null` when it ends.
  final ValueChanged<int?>? onSelected;

  @override
  Widget build(BuildContext context) => CartesianChart(
    points: points,
    scale: ChartScale.fit(
      points.map((p) => p.value),
      include: goal,
      max: maxY,
      minStep: minTickStep,
    ),
    marks: BarMarks(color: color),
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

/// Places and draws the bars of a [BarChart].
class BarMarks extends SeriesMarks {
  /// Creates the marks.
  const BarMarks({required this.color});

  /// The colour of the bars.
  final Color color;

  /// The widest a bar gets.
  static const double maxWidth = 28;

  /// The space kept between two bars.
  static const double minGap = 2;

  /// The rounding of the end that carries the value.
  static const double endRadius = 4;

  /// The opacity of the bars that are not being inspected.
  static const double dimmed = 0.4;

  @override
  double get topRoom => 4;

  @override
  bool get revealsByClip => false;

  @override
  bool get selectsEmpty => true;

  @override
  Duration entranceDuration(int count) => AppStagger.barEntrance(math.max(1, count));

  @override
  double xOf(double index, int count, Rect plot) =>
      plot.left + plot.width * (index + 0.5) / math.max(1, count);

  @override
  int indexAt(double x, int count, Rect plot) {
    if (count < 2 || plot.width <= 0) return 0;
    return ((x - plot.left) / plot.width * count).floor().clamp(0, count - 1);
  }

  @override
  void paint(
    Canvas canvas,
    PlotModel model,
    Rect plot, {
    required double drawn,
    required double selected,
    required double emphasis,
  }) {
    final count = model.points.length;
    final slot = plot.width / count;
    final width = (slot * 0.62).clamp(math.min(1.0, slot), math.max(1.0, slot - minGap));
    final half = math.min(width, maxWidth) / 2;
    final ground = plot.bottom - model.zero * plot.height;
    for (var i = 0; i < count; i++) {
      final fraction = model.fractions[i];
      if (fraction == null) continue;
      final grown = drawn >= 1
          ? 1.0
          : AppCurves.standard.transform(AppStagger.barInterval(i, count).transform(drawn));
      final near = 1 - (selected - i).abs().clamp(0.0, 1.0);
      final opacity = 1 - (1 - dimmed) * emphasis * (1 - near);
      final paint = Paint()..color = color.withValues(alpha: color.a * opacity);
      final x = xOf(i.toDouble(), count, plot);
      final reach = (fraction - model.zero) * plot.height * grown;
      if (reach.abs() < 2) {
        canvas.drawRect(Rect.fromLTRB(x - half, ground - 2, x + half, ground), paint);
        continue;
      }
      final radius = Radius.circular(math.min(endRadius, math.min(half, reach.abs())));
      final up = reach > 0;
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          x - half,
          up ? ground - reach : ground,
          x + half,
          up ? ground : ground - reach,
          topLeft: up ? radius : Radius.zero,
          topRight: up ? radius : Radius.zero,
          bottomLeft: up ? Radius.zero : radius,
          bottomRight: up ? Radius.zero : radius,
        ),
        paint,
      );
    }
  }

  @override
  Offset? anchorAt(PlotModel model, double index, Rect plot) {
    final nearest = index.round().clamp(0, model.points.length - 1);
    final top = math.max(model.zero, model.fractions[nearest] ?? model.zero);
    return Offset(xOf(index, model.points.length, plot), plot.bottom - top * plot.height - 2);
  }

  @override
  bool get hairlineStopsAtMark => true;

  @override
  void paintMarker(Canvas canvas, Offset anchor, double opacity) {}

  @override
  bool operator ==(Object other) => other is BarMarks && other.color == color;

  @override
  int get hashCode => color.hashCode;
}
