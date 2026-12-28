import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_metrics.dart';
import '../depth/surface_painting.dart';

/// A thin well with a coloured fill that grows from the left in both
/// languages.
///
/// A change of [value] slides the fill on a spring that never overshoots,
/// since the fill reports a number. The first appearance does not animate.
class ProgressTrack extends StatefulWidget {
  /// Creates a track filled to [value].
  const ProgressTrack({
    super.key,
    required this.value,
    required this.color,
    this.height = AppSizes.progressTrack,
    this.semanticLabel,
  });

  /// How full the track is, 0 to 1. Values outside are clamped.
  final double value;

  /// The data colour of the fill.
  final Color color;

  /// The thickness of the track.
  final double height;

  /// Names the track for assistive technology, which also reads the
  /// percentage. When `null` the track is skipped: the figure beside it
  /// already says the same.
  final String? semanticLabel;

  @override
  State<ProgressTrack> createState() => _ProgressTrackState();
}

class _ProgressTrackState extends State<ProgressTrack> with SingleTickerProviderStateMixin {
  late final SpringController _fill = SpringController(vsync: this, value: _value);

  double get _value => widget.value.isNaN ? 0 : widget.value.clamp(0.0, 1.0).toDouble();

  @override
  void didUpdateWidget(ProgressTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_fill.target == _value) return;
    if (MotionPolicy.of(context).allowsSpatial) {
      _fill.animateTo(_value, spring: AppSprings.smooth);
    } else {
      _fill.jumpTo(_value);
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final track = RepaintBoundary(
      child: CustomPaint(
        size: Size(double.infinity, widget.height),
        painter: ProgressTrackPainter(fill: _fill, color: widget.color),
      ),
    );
    final label = widget.semanticLabel;
    if (label == null) return ExcludeSemantics(child: track);
    return Semantics(label: label, value: '${(_value * 100).round()}%', child: track);
  }
}

/// Paints a [ProgressTrack].
class ProgressTrackPainter extends CustomPainter {
  /// Creates the painter; [fill] repaints it without a rebuild.
  const ProgressTrackPainter({required this.fill, required this.color}) : super(repaint: fill);

  /// How full the track is, 0 to 1.
  final ValueListenable<double> fill;

  /// The colour of the fill.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = size.height / 2;
    drawWell(canvas, rect, radius);
    final value = fill.value.clamp(0.0, 1.0);
    if (value > 0) {
      // Never narrower than a dot, so that any progress shows.
      final width = math.max(size.height, size.width * value);
      drawLitColor(canvas, Rect.fromLTWH(0, 0, width, size.height), radius, color);
    }
  }

  @override
  bool shouldRepaint(ProgressTrackPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.color != color;
}
