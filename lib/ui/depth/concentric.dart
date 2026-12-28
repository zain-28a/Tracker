import 'dart:math' as math;

/// Corner radii that share a centre with the corner around them.
abstract final class Concentric {
  /// The radius of something [padding] inside a corner of radius [outer]:
  /// the outer radius minus the padding, never below [min].
  static double inner(double outer, double padding, {double min = 0}) =>
      math.max(min, outer - padding);

  /// The radius of something wrapped [gap] outside a corner of radius
  /// [inner], such as a cradle around a button.
  static double outer(double inner, double gap) => inner + gap;
}
