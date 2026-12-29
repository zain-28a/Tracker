import 'package:flutter/painting.dart';

import 'ink_stroke.dart';

/// What ink stands on. Strokes are stored in the colours of the dark page; on
/// a light one they are shown in their counterparts, so a drawing can change
/// its paper without being changed.
enum InkTone {
  /// Light ink on black.
  dark,

  /// Dark ink on white.
  light,
}

/// The looks of ink: the palettes and widths a toolbar offers, and how each
/// brush is painted.
abstract final class InkStyle {
  /// The default ink.
  static const int white = 0xFFFFFFFF;

  /// Pen colours, the default first.
  static const List<int> penPalette = <int>[
    white,
    0xFF9A9AA2,
    0xFFFF6B6B,
    0xFFFFB84D,
    0xFF5CD68D,
    0xFF5CB8FF,
    0xFFB79CFF,
  ];

  /// Highlighter colours, the default first.
  static const List<int> highlighterPalette = <int>[0xFFFFD60A, 0xFF5CD68D, 0xFF5CB8FF, 0xFFFF7AB6];

  /// Pen widths in page units, thin to thick.
  static const List<double> penWidths = <double>[1.6, 2.6, 4.4];

  /// Highlighter widths in page units.
  static const List<double> highlighterWidths = <double>[10, 16, 24];

  /// Eraser widths in screen pixels.
  static const List<double> eraserWidths = <double>[12, 24, 44];

  /// How much light a highlighter adds.
  static const double highlighterOpacity = 0.36;

  /// The luminance that still stands out 3.4 to 1 from white paper.
  static const double _mostLightOnWhite = 0.26;

  /// How much a highlighter tints white paper.
  static const double highlighterOpacityOnLight = 0.5;

  /// The pen colour [color] as it is seen on paper of [tone]: white ink is
  /// near black on a white page, and bright colours are deepened until they
  /// can be read there.
  static Color penOn(int color, InkTone tone) {
    final base = Color(color);
    if (tone == InkTone.dark) return base;
    final hsl = HSLColor.fromColor(base);
    final isGrey = hsl.saturation < 0.15 || hsl.lightness > 0.97;
    if (isGrey) return hsl.withLightness((1 - hsl.lightness).clamp(0.07, 0.5)).toColor();
    // Equal lightness is not equal light: green has to go down further.
    var lightness = hsl.lightness;
    while (lightness > 0.05 &&
        hsl.withLightness(lightness).toColor().computeLuminance() > _mostLightOnWhite) {
      lightness -= 0.02;
    }
    return hsl.withLightness(lightness).toColor();
  }

  /// The paint of a [brush] in [color] on paper of [tone].
  ///
  /// On black the highlighter adds its light to what is below it, and on white
  /// it takes light away: either way the ink stays readable, whichever of the
  /// two was drawn first.
  static Paint paintOf(InkBrush brush, int color, [InkTone tone = InkTone.dark]) {
    final paint = Paint()..isAntiAlias = true;
    if (brush == InkBrush.pen) return paint..color = penOn(color, tone);
    final base = Color(color);
    if (tone == InkTone.light) {
      return paint
        ..color = base.withValues(alpha: base.a * highlighterOpacityOnLight)
        ..blendMode = BlendMode.multiply;
    }
    return paint
      ..color = base.withValues(alpha: base.a * highlighterOpacity)
      ..blendMode = BlendMode.plus;
  }

  /// Lines and dots printed on the page (white at 13%).
  static const Color print = Color(0x21FFFFFF);

  /// Distance between ruled lines, in page units.
  static const double ruleSpacing = 32;

  /// The side of a square of the grid and between dots, in page units.
  static const double gridSpacing = 24;
}
