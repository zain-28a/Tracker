import 'package:flutter/widgets.dart';

import '../depth/surface_painting.dart';

/// A small lit bead in a tracker's own colour.
class ColorDot extends StatelessWidget {
  /// Creates a bead [size] across.
  const ColorDot({super.key, required this.color, this.size = 10});

  /// The data colour.
  final Color color;

  /// The diameter, in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _DotPainter(color));
}

class _DotPainter extends CustomPainter {
  const _DotPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      drawLitColor(canvas, Offset.zero & size, size.shortestSide / 2, color);

  @override
  bool shouldRepaint(_DotPainter oldDelegate) => oldDelegate.color != color;
}
