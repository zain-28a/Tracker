import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';

import '../../../../core/theme/app_colors.dart';

/// The colours offered in the editor, by name. The eight of the shared
/// palette and three more; all of them read well on pure black.
final Map<String, Color> editorPalette = <String, Color>{
  for (final (i, name) in const <String>[
    'blue',
    'green',
    'pink',
    'cyan',
    'amber',
    'violet',
    'orange',
    'lime',
  ].indexed)
    name: AppColors.trackerPalette[i],
  'red': const Color(0xFFF2706E),
  'orchid': const Color(0xFFE08BE3),
  'silver': const Color(0xFFC9CDD8),
};

/// A colour mixed from three handles, each from 0 to 1, that cannot leave the
/// range that is readable on black: however far a handle goes, the contrast
/// stays at [minContrast] or more.
@immutable
class ReadableColor {
  /// Mixes a colour.
  const ReadableColor({required this.hue, required this.strength, required this.brightness});

  /// Finds the handles for [color]. A colour that is too dark lands on the
  /// darkest readable one.
  factory ReadableColor.of(Color color) {
    final hsl = HSLColor.fromColor(color);
    final floor = _floor(hsl.hue, hsl.saturation);
    return ReadableColor(
      hue: hsl.hue / 360,
      strength: hsl.saturation,
      brightness: ((hsl.lightness - floor) / (_ceiling - floor)).clamp(0.0, 1.0),
    );
  }

  /// The least contrast with the black screen.
  static const double minContrast = 5;

  /// Lighter than this, every hue looks white.
  static const double _ceiling = 0.92;

  /// Round the colour wheel.
  final double hue;

  /// From grey to full colour.
  final double strength;

  /// From the darkest readable tone to nearly white.
  final double brightness;

  /// The colour itself.
  Color get color {
    final h = hue.clamp(0.0, 1.0) * 360;
    final s = strength.clamp(0.0, 1.0);
    final floor = _floor(h, s);
    return HSLColor.fromAHSL(
      1,
      h,
      s,
      floor + (_ceiling - floor) * brightness.clamp(0.0, 1.0),
    ).toColor();
  }

  /// A copy with some handles moved.
  ReadableColor copyWith({double? hue, double? strength, double? brightness}) => ReadableColor(
    hue: hue ?? this.hue,
    strength: strength ?? this.strength,
    brightness: brightness ?? this.brightness,
  );

  /// The contrast of [color] with black, by the WCAG formula.
  static double contrastOnBlack(Color color) => (color.computeLuminance() + 0.05) / 0.05;

  /// The darkest readable lightness of a hue. Blue needs far more than yellow.
  static double _floor(double hue, double saturation) {
    var low = 0.0;
    var high = _ceiling;
    for (var i = 0; i < 12; i++) {
      final middle = (low + high) / 2;
      final color = HSLColor.fromAHSL(1, hue, saturation, middle).toColor();
      contrastOnBlack(color) < minContrast ? low = middle : high = middle;
    }
    return high;
  }
}
