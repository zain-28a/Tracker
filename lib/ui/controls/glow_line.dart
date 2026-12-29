import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';

/// The line of the logo, alive: it draws itself from left to right, then a
/// few pulses of light travel along it and wake the beads they pass.
///
/// The pulses stop after a few rounds, so a screen left open comes to rest.
class GlowLine extends StatefulWidget {
  /// Creates the line.
  const GlowLine({super.key, this.height = 92});

  /// The height it takes, glow included.
  final double height;

  @override
  State<GlowLine> createState() => _GlowLineState();
}

class _GlowLineState extends State<GlowLine> with TickerProviderStateMixin {
  static const int _pulses = 4;

  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: AppDurations.chartDraw,
  )..addStatusListener(_startPulses);
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );
  bool _begun = false;
  bool _loops = false;

  void _startPulses(AnimationStatus status) {
    if (status == AnimationStatus.completed && _loops) _pulse.repeat(count: _pulses);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final policy = MotionPolicy.of(context);
    _loops = policy.allowsLoops;
    if (!policy.allowsSpatial) {
      _begun = true;
      _pulse.reset();
      _draw.value = 1;
    } else if (!_begun) {
      _begun = true;
      _draw.forward();
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(painter: _GlowLinePainter(_draw, _pulse)),
      ),
    ),
  );
}

class _GlowLinePainter extends CustomPainter {
  _GlowLinePainter(this.draw, this.pulse)
    : super(repaint: Listenable.merge(<Listenable>[draw, pulse]));

  final Animation<double> draw;
  final Animation<double> pulse;

  /// Where the beads sit, uneven like the entries of a real day.
  static const List<double> _beads = <double>[0.16, 0.31, 0.55, 0.68, 0.86];

  @override
  void paint(Canvas canvas, Size size) {
    final drawn = AppCurves.standard.transform(draw.value);
    if (drawn <= 0) return;
    final y = size.height / 2;
    final end = size.width * drawn;

    Paint fade(double alpha, double blur) => Paint()
      ..maskFilter = blur == 0 ? null : MaskFilter.blur(BlurStyle.normal, blur)
      // The line comes out of the dark at both sides of the tile.
      ..shader = LinearGradient(
        colors: <Color>[
          AppColors.ink.withValues(alpha: 0),
          AppColors.ink.withValues(alpha: alpha),
          AppColors.ink.withValues(alpha: alpha),
          AppColors.ink.withValues(alpha: 0),
        ],
        stops: const <double>[0, 0.14, 0.86, 1],
      ).createShader(Offset.zero & size);
    Rect bar(double thickness) => Rect.fromLTRB(0, y - thickness / 2, end, y + thickness / 2);

    canvas
      ..drawRect(bar(16), fade(0.22, 16))
      ..drawRect(bar(6), fade(0.5, 4))
      ..drawRect(bar(2.5), fade(1, 0));

    // The head of the line leads while it is drawn; later the pulse does.
    final pulsing = pulse.isAnimating;
    final head = pulsing ? -0.1 + 1.2 * AppCurves.standard.transform(pulse.value) : drawn;
    final headLight = pulsing ? math.sin(math.pi * pulse.value) : 1 - draw.value;
    if (headLight > 0.01) {
      const radius = 75.0;
      final pool = Rect.fromCircle(center: Offset.zero, radius: radius);
      canvas
        ..save()
        ..clipRect(Offset.zero & size)
        ..translate(size.width * head, y)
        ..scale(1, size.height / 2 / radius)
        ..drawCircle(
          Offset.zero,
          radius,
          Paint()
            ..shader = RadialGradient(
              colors: <Color>[
                AppColors.ink.withValues(alpha: 0.42 * headLight),
                AppColors.ink.withValues(alpha: 0.12 * headLight),
                AppColors.ink.withValues(alpha: 0),
              ],
              stops: const <double>[0, 0.45, 1],
            ).createShader(pool),
        )
        ..restore();
    }

    for (final bead in _beads) {
      // A bead appears just after the line has reached it.
      final shown = ((drawn - bead) / 0.12).clamp(0.0, 1.0);
      if (shown <= 0) continue;
      final near = pulsing ? math.max(0.0, 1 - (head - bead).abs() / 0.12) * headLight : 0.0;
      final center = Offset(size.width * bead, y);
      final radius = (5 + 2.5 * near) * shown;
      canvas
        ..drawCircle(
          center,
          radius + 5 + 5 * near,
          Paint()..color = AppColors.ink.withValues(alpha: (0.13 + 0.2 * near) * shown),
        )
        ..drawCircle(center, radius + 2, Paint()..color = AppColors.black)
        ..drawCircle(center, radius, Paint()..color = AppColors.ink);
    }
  }

  @override
  bool shouldRepaint(_GlowLinePainter oldDelegate) =>
      oldDelegate.draw != draw || oldDelegate.pulse != pulse;
}
