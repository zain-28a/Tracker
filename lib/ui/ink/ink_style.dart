import 'dart:ui';

import 'ink_stroke.dart';

/// The looks of ink: the palettes and widths a toolbar offers, and how each
/// brush is painted.
///
/// The page is always black, so ink is light on dark.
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

  /// The paint of a [brush] in [color].
  ///
  /// The highlighter adds its light to what is below it: white ink stays
  /// white and readable, whichever of the two was drawn first.
  static Paint paintOf(InkBrush brush, int color) {
    final paint = Paint()..isAntiAlias = true;
    final base = Color(color);
    if (brush == InkBrush.pen) return paint..color = base;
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
