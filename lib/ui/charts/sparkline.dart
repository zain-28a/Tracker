import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/theme/app_colors.dart';
import 'area_line_chart.dart';
import 'chart_motion.dart';
import 'chart_point.dart';
import 'chart_scale.dart';

/// A line small enough to sit in a list row: the shape of the recent past,
/// with the last point marked. It is not interactive.
class Sparkline extends StatefulWidget {
  /// Creates a sparkline of [values], oldest first.
  const Sparkline({
    super.key,
    required this.values,
    required this.semanticLabel,
    this.color = AppColors.ink,
    this.size = const Size(64, 24),
    this.zeroBased = false,
    this.bridgeGaps = true,
    this.visitKey,
  });

  /// The values, oldest first; `null` where there is no data.
  final List<double?> values;

  /// What the line shows, for assistive technology.
  final String semanticLabel;

  /// The colour of the line.
  final Color color;

  /// The size of the drawing.
  final Size size;

  /// Whether the scale includes zero. Off by default: the shape matters here.
  final bool zeroBased;

  /// Whether the line crosses missing values.
  final bool bridgeGaps;

  /// Remembers in the route that the line has drawn itself in.
  final Object? visitKey;

  @override
  State<Sparkline> createState() => _SparklineState();
}

class _SparklineState extends State<Sparkline> with SingleTickerProviderStateMixin {
  late final ChartEntrance _entrance = ChartEntrance(vsync: this);

  void _enter() {
    if (widget.values.any((v) => v != null)) _entrance.start(context, visitKey: widget.visitKey);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enter();
  }

  @override
  void didUpdateWidget(Sparkline oldWidget) {
    super.didUpdateWidget(oldWidget);
    _enter();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: widget.semanticLabel,
    textDirection: readingDirectionOf(context),
    child: ChartReveal(
      entrance: _entrance,
      child: RepaintBoundary(
        child: CustomPaint(
          size: widget.size,
          painter: _SparklinePainter(
            values: List<double?>.unmodifiable(widget.values),
            zeroBased: widget.zeroBased,
            marks: LineMarks(
              color: widget.color,
              bridgeGaps: widget.bridgeGaps,
              strokeWidth: 1.5,
              dotRadius: 2,
              haloRadius: 4,
              fillOpacity: 0,
            ),
          ),
        ),
      ),
    ),
  );
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values, required this.zeroBased, required this.marks});

  final List<double?> values;
  final bool zeroBased;
  final LineMarks marks;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(0, marks.haloRadius, size.width, size.height - marks.haloRadius);
    if (plot.width <= 0 || plot.height <= 0) return;
    final model = PlotModel.of(<ChartPoint>[
      for (final value in values) ChartPoint(value: value, label: '', valueLabel: ''),
    ], _scale());
    if (model.isEmpty) {
      canvas.drawLine(
        Offset(0, plot.bottom),
        Offset(size.width, plot.bottom),
        Paint()
          ..color = AppColors.hairline
          ..strokeWidth = 1,
      );
      return;
    }
    marks.paint(canvas, model, plot, drawn: 1, selected: 0, emphasis: 0);
  }

  /// The exact range of the values: a sparkline has no ticks to round to.
  ChartScale _scale() {
    final known = values.whereType<double>().where((v) => v.isFinite).toList();
    if (known.isEmpty) return const ChartScale(min: 0, max: 1, step: 1);
    var low = known.reduce((a, b) => a < b ? a : b);
    var high = known.reduce((a, b) => a > b ? a : b);
    if (zeroBased) {
      if (low > 0) low = 0;
      if (high < 0) high = 0;
    }
    if (low == high) return ChartScale.fit(known, zeroBased: zeroBased);
    return ChartScale(min: low, max: high, step: high - low);
  }

  @override
  bool shouldRepaint(_SparklinePainter oldDelegate) =>
      oldDelegate.marks != marks ||
      oldDelegate.zeroBased != zeroBased ||
      !listEquals(oldDelegate.values, values);
}
