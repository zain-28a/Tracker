import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';

/// A ring that fills clockwise from the top, in every language.
///
/// It fills from empty when it first appears and glides to each new value
/// without overshoot. Values above 1 show a full ring.
class RingProgress extends StatefulWidget {
  /// Creates a ring filled to [value], 0 to 1.
  const RingProgress({
    super.key,
    required this.value,
    required this.semanticLabel,
    required this.semanticValue,
    this.color = AppColors.ink,
    this.size = 64,
    this.strokeWidth = 7,
    this.animateOnAppear = true,
    this.child,
  });

  /// The share that is filled. Clamped to 0..1; not a number counts as 0.
  final double value;

  /// What the ring measures, for assistive technology.
  final String semanticLabel;

  /// The value in words, such as "75%".
  final String semanticValue;

  /// The colour of the filled part.
  final Color color;

  /// The diameter.
  final double size;

  /// The thickness of the ring.
  final double strokeWidth;

  /// Whether the ring fills from empty when first built.
  final bool animateOnAppear;

  /// Shown in the middle, such as a figure. Give it no semantics of its own
  /// when it repeats [semanticValue].
  final Widget? child;

  @override
  State<RingProgress> createState() => _RingProgressState();
}

class _RingProgressState extends State<RingProgress> with SingleTickerProviderStateMixin {
  late final SpringController _fill = SpringController(vsync: this);
  bool _appeared = false;

  double get _target => widget.value.isNaN ? 0 : widget.value.clamp(0.0, 1.0);

  void _move() {
    final policy = MotionPolicy.of(context);
    // Filling is position change: below full motion the new state just shows.
    if (!policy.allowsSpatial || (!_appeared && !widget.animateOnAppear)) {
      _fill.jumpTo(_target);
    } else {
      _fill.animateTo(_target, spring: AppSprings.smooth, policy: policy);
    }
    _appeared = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_appeared || !MotionPolicy.of(context).allowsSpatial) _move();
  }

  @override
  void didUpdateWidget(RingProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _move();
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: widget.semanticLabel,
    value: widget.semanticValue,
    textDirection: readingDirectionOf(context),
    child: SizedBox.square(
      dimension: widget.size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RingPainter(fill: _fill, color: widget.color, width: widget.strokeWidth),
          child: widget.child == null
              ? null
              : Padding(
                  padding: EdgeInsets.all(widget.strokeWidth + 2),
                  child: Center(child: widget.child),
                ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fill, required this.color, required this.width})
    : super(repaint: fill);

  final SpringController fill;
  final Color color;
  final double width;

  static const double _top = -math.pi / 2;
  static const double _turn = math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - width) / 2 - 1;
    if (radius <= 0) return;
    _paintWell(canvas, center, radius);
    final share = fill.value.clamp(0.0, 1.0);
    if (share <= 0.0005) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    if (share >= 0.9995) {
      canvas.drawCircle(center, radius, paint);
      return;
    }
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      _top,
      _turn * share,
      false,
      paint..strokeCap = StrokeCap.round,
    );
  }

  /// The track is cut into the tile: a black floor with light on the two
  /// edges that face up.
  void _paintWell(Canvas canvas, Offset center, double radius) {
    final box = Rect.fromCircle(center: center, radius: radius + width / 2);
    Paint lip(List<Color> colors) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(box);
    final light = AppColors.fillHighlight.withValues(alpha: 0.2);
    final dim = AppColors.fillHighlight.withValues(alpha: 0.05);
    canvas
      ..drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = AppColors.well,
      )
      ..drawCircle(center, radius + width / 2, lip(<Color>[dim, light]))
      ..drawCircle(center, radius - width / 2, lip(<Color>[light, dim]));
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.color != color || oldDelegate.width != width;
}
