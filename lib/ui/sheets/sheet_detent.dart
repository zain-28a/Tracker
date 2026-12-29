import 'dart:math' as math;

/// The heights a sheet can rest at.
enum SheetDetent {
  /// As tall as its content, up to the half height when the sheet also has a
  /// larger detent.
  compact,

  /// A little over half of the space.
  half,

  /// Up to just below the status bar.
  full,
}

/// Where the detents of one sheet fall, in pixels, and which one a release
/// heads for.
class SheetMetrics {
  /// Computes the heights of [detents] for a sheet that may be [available]
  /// pixels tall and whose content wants [content] pixels.
  factory SheetMetrics({
    required double available,
    required double content,
    required Set<SheetDetent> detents,
  }) {
    assert(detents.isNotEmpty);
    final half = available * halfFraction;
    final limit = detents.length == 1 ? available : half;
    final heights = <SheetDetent, double>{};
    for (final detent in SheetDetent.values) {
      if (!detents.contains(detent)) continue;
      heights[detent] = switch (detent) {
        SheetDetent.compact => math.min(content, limit),
        SheetDetent.half => half,
        SheetDetent.full => available,
      };
    }
    return SheetMetrics._(heights);
  }

  const SheetMetrics._(this._heights);

  final Map<SheetDetent, double> _heights;

  /// The share of the space the half detent takes.
  static const double halfFraction = 0.56;

  /// How much of its release speed a finger's motion still travels, in
  /// seconds: a deceleration rate of 0.998 per millisecond.
  static const double projection = 0.499;

  /// The height of [detent]; the nearest one the sheet has if it lacks it.
  double heightOf(SheetDetent detent) => _heights[nearest(detent)]!;

  /// The lowest resting height.
  double get smallest => _heights.values.reduce(math.min);

  /// The greatest resting height.
  double get largest => _heights.values.reduce(math.max);

  /// [detent] if the sheet has it, else the closest one it has.
  SheetDetent nearest(SheetDetent detent) {
    if (_heights.containsKey(detent)) return detent;
    return _heights.keys.reduce(
      (a, b) => (a.index - detent.index).abs() <= (b.index - detent.index).abs() ? a : b,
    );
  }

  /// Where a sheet let go at [extent] with [velocity] (pixels per second,
  /// positive upward) comes to rest: the detent nearest to where its momentum
  /// would carry it, or `null` when that is nearer to closed.
  ///
  /// A sheet that is not [dismissible] always rests at a detent.
  SheetDetent? target(double extent, double velocity, {bool dismissible = true}) {
    final projected = extent + velocity * projection;
    SheetDetent? best;
    var distance = dismissible ? projected.abs() : double.infinity;
    if (dismissible && projected <= 0) return null;
    for (final MapEntry(:key, :value) in _heights.entries) {
      final d = (projected - value).abs();
      if (d < distance) {
        best = key;
        distance = d;
      }
    }
    return best;
  }
}
