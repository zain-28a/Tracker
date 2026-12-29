import 'package:flutter/widgets.dart';

import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';

/// A soft light in a tracker's colour behind [child] that breathes slowly
/// while [active] and sinks to an ember when not.
///
/// With reduced motion it holds one steady level.
class BreathingGlow extends StatefulWidget {
  /// Lights [child] from behind.
  const BreathingGlow({super.key, required this.color, required this.active, required this.child});

  /// The light.
  final Color color;

  /// Whether the light is up.
  final bool active;

  /// What stands in the light.
  final Widget child;

  /// One breath out; a full cycle is twice this.
  static const Duration halfBreath = Duration(milliseconds: 1800);

  @override
  State<BreathingGlow> createState() => _BreathingGlowState();
}

class _BreathingGlowState extends State<BreathingGlow> with TickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: BreathingGlow.halfBreath,
    value: 0.5,
  );
  late final CurvedAnimation _eased = CurvedAnimation(parent: _breath, curve: Curves.easeInOutSine);
  late final SpringController _level = SpringController(vsync: this, value: widget.active ? 1 : 0);

  void _sync() {
    final policy = MotionPolicy.of(context);
    _level.animateTo(widget.active ? 1 : 0, spring: AppSprings.slow, policy: policy);
    if (widget.active && policy.allowsLoops) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BreathingGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  @override
  void dispose() {
    _eased.dispose();
    _breath.dispose();
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: <Widget>[
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(painter: _GlowPainter(_eased, _level, widget.color)),
        ),
      ),
      widget.child,
    ],
  );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.breath, this.level, this.color)
    : super(repaint: Listenable.merge(<Listenable>[breath, level]));

  final Animation<double> breath;
  final SpringController level;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lit = level.value.clamp(0.0, 1.0);
    final strength = 0.05 + lit * (0.13 + 0.12 * breath.value);
    // A circle of light, flattened to the shape of the clock.
    final radius = size.width / 2 * (1 + 0.06 * breath.value * lit);
    final circle = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(1, size.height / size.width)
      ..drawRect(
        circle,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              color.withValues(alpha: strength),
              color.withValues(alpha: strength * 0.42),
              color.withValues(alpha: 0),
            ],
            stops: const <double>[0, 0.5, 1],
          ).createShader(circle),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => oldDelegate.color != color;
}
