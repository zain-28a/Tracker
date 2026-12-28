import 'dart:ui';

/// A smooth curve through points that never swings past them.
///
/// Monotone cubic interpolation (Fritsch and Butland): between two points
/// the curve stays between their values, so a line through zeros never dips
/// below zero and a peak is never drawn higher than the data.
class MonotoneCurve {
  /// A curve through [points], which must be in order of increasing x.
  MonotoneCurve(List<Offset> points)
    : points = List<Offset>.unmodifiable(points),
      tangents = _tangentsOf(points);

  /// The points the curve passes through.
  final List<Offset> points;

  /// The slope of the curve at each point.
  final List<double> tangents;

  static List<double> _tangentsOf(List<Offset> points) {
    final n = points.length;
    if (n < 2) return List<double>.filled(n, 0);
    final widths = <double>[for (var i = 0; i < n - 1; i++) points[i + 1].dx - points[i].dx];
    assert(widths.every((w) => w > 0), 'points must be in order of increasing x');
    final slopes = <double>[
      for (var i = 0; i < n - 1; i++) (points[i + 1].dy - points[i].dy) / widths[i],
    ];
    return <double>[
      slopes.first,
      for (var i = 1; i < n - 1; i++) _inner(slopes[i - 1], slopes[i], widths[i - 1], widths[i]),
      slopes.last,
    ];
  }

  /// Weighted harmonic mean of the slopes on both sides; flat at a turn.
  static double _inner(double before, double after, double w0, double w1) {
    if (before * after <= 0) return 0;
    return 3 * (w0 + w1) / ((2 * w1 + w0) / before + (w1 + 2 * w0) / after);
  }

  /// The height of the curve at [x]. Left and right of the points it holds
  /// the first and last value. The curve must have at least one point.
  double yAt(double x) {
    assert(points.isNotEmpty);
    if (x <= points.first.dx) return points.first.dy;
    if (x >= points.last.dx) return points.last.dy;
    var low = 0;
    var high = points.length - 1;
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (points[middle].dx <= x) {
        low = middle;
      } else {
        high = middle;
      }
    }
    final a = points[low];
    final b = points[high];
    final width = b.dx - a.dx;
    final t = (x - a.dx) / width;
    final t2 = t * t;
    final t3 = t2 * t;
    return a.dy * (2 * t3 - 3 * t2 + 1) +
        tangents[low] * width * (t3 - 2 * t2 + t) +
        b.dy * (3 * t2 - 2 * t3) +
        tangents[high] * width * (t3 - t2);
  }

  /// The curve as a path. Empty without points; a lone point only moves the
  /// pen, so draw it as a dot.
  Path toPath() {
    final path = Path();
    if (points.isEmpty) return path;
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final third = (b.dx - a.dx) / 3;
      path.cubicTo(
        a.dx + third,
        a.dy + tangents[i] * third,
        b.dx - third,
        b.dy - tangents[i + 1] * third,
        b.dx,
        b.dy,
      );
    }
    return path;
  }
}
