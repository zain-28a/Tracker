import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../depth/surface_painting.dart';

/// The face of a raised control, drawn behind [child].
///
/// While [press] goes from 0 to 1 the face, and the content with it, sinks
/// onto its lower edge.
class RaisedSurface extends StatelessWidget {
  /// Creates a raised surface.
  const RaisedSurface({
    super.key,
    required this.style,
    required this.radius,
    this.press = const AlwaysStoppedAnimation<double>(0),
    this.child,
  });

  /// How the surface looks.
  final RaisedStyle style;

  /// The corner radius; anything past half the height draws a capsule.
  final double radius;

  /// 0 at rest, 1 pressed.
  final ValueListenable<double> press;

  /// The label or glyph.
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RaisedPainter(style: style, radius: radius, press: press),
    child: child == null
        ? null
        : ValueListenableBuilder<double>(
            valueListenable: press,
            child: child,
            // Centred on the face, which stops short of the lower edge.
            builder: (context, p, child) => Transform.translate(
              offset: Offset(0, style.travel * p.clamp(0.0, 1.0) - style.edge / 2),
              child: child,
            ),
          ),
  );
}

class _RaisedPainter extends CustomPainter {
  const _RaisedPainter({required this.style, required this.radius, required this.press})
    : super(repaint: press);

  final RaisedStyle style;
  final double radius;
  final ValueListenable<double> press;

  @override
  void paint(Canvas canvas, Size size) =>
      drawRaised(canvas, Offset.zero & size, radius, style, press: press.value);

  @override
  bool shouldRepaint(_RaisedPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.radius != radius || oldDelegate.press != press;
}
