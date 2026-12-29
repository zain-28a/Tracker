import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// The simple marks the controls draw themselves, with round ends and one
/// stroke weight, so they match at any size.
enum Glyph {
  /// Two bars crossing.
  plus,

  /// One bar.
  minus,

  /// A check mark. Never mirrored.
  check,

  /// A cross.
  close,

  /// Points toward the end of the reading direction.
  chevron,

  /// The delete-one-character key. Always points left: digits run that way.
  backspace,

  /// Two bars: pause.
  pause,

  /// A triangle: play. Never mirrored.
  play,
}

/// Draws a [Glyph].
class GlyphIcon extends StatelessWidget {
  /// Creates a glyph [size] wide and high.
  const GlyphIcon(
    this.glyph, {
    super.key,
    this.size = 18,
    this.color = AppColors.ink,
    this.stroke = 2.4,
  });

  /// The mark.
  final Glyph glyph;

  /// Its side, in logical pixels.
  final double size;

  /// Its colour.
  final Color color;

  /// The stroke weight.
  final double stroke;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(
      glyph,
      color,
      stroke,
      mirrored: glyph == Glyph.chevron && Directionality.of(context) == TextDirection.rtl,
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color, this.stroke, {required this.mirrored});

  final Glyph glyph;
  final Color color;
  final double stroke;
  final bool mirrored;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset at(double x, double y) => Offset((mirrored ? 1 - x : x) * w, y * w);
    void line(List<Offset> points) => canvas.drawPath(Path()..addPolygon(points, false), paint);

    switch (glyph) {
      case Glyph.plus:
        line(<Offset>[at(0.12, 0.5), at(0.88, 0.5)]);
        line(<Offset>[at(0.5, 0.12), at(0.5, 0.88)]);
      case Glyph.minus:
        line(<Offset>[at(0.12, 0.5), at(0.88, 0.5)]);
      case Glyph.check:
        line(<Offset>[at(0.14, 0.54), at(0.4, 0.8), at(0.88, 0.24)]);
      case Glyph.close:
        line(<Offset>[at(0.2, 0.2), at(0.8, 0.8)]);
        line(<Offset>[at(0.8, 0.2), at(0.2, 0.8)]);
      case Glyph.chevron:
        line(<Offset>[at(0.36, 0.2), at(0.66, 0.5), at(0.36, 0.8)]);
      case Glyph.backspace:
        canvas.drawPath(
          Path()..addPolygon(<Offset>[
            at(0.02, 0.5),
            at(0.32, 0.18),
            at(0.98, 0.18),
            at(0.98, 0.82),
            at(0.32, 0.82),
          ], true),
          paint,
        );
        line(<Offset>[at(0.5, 0.37), at(0.76, 0.63)]);
        line(<Offset>[at(0.76, 0.37), at(0.5, 0.63)]);
      case Glyph.pause:
        line(<Offset>[at(0.32, 0.2), at(0.32, 0.8)]);
        line(<Offset>[at(0.68, 0.2), at(0.68, 0.8)]);
      case Glyph.play:
        canvas.drawPath(
          Path()..addPolygon(<Offset>[at(0.3, 0.18), at(0.3, 0.82), at(0.84, 0.5)], true),
          paint..style = PaintingStyle.fill,
        );
        canvas.drawPath(
          Path()..addPolygon(<Offset>[at(0.3, 0.18), at(0.3, 0.82), at(0.84, 0.5)], true),
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke * 0.6,
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.stroke != stroke ||
      oldDelegate.mirrored != mirrored;
}
