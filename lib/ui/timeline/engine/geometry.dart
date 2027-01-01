import 'dart:math' as math;

/// An axis-aligned box in logical pixels.
class Box {
  /// Creates a box from its edges.
  const Box(this.left, this.top, this.right, this.bottom);

  /// Creates a box from its top left corner and size.
  const Box.at(double left, double top, double width, double height)
    : this(left, top, left + width, top + height);

  /// The edges.
  final double left, top, right, bottom;

  /// The horizontal extent.
  double get width => right - left;

  /// The vertical extent.
  double get height => bottom - top;

  /// The middle, across.
  double get centerX => (left + right) / 2;

  /// The middle, down.
  double get centerY => (top + bottom) / 2;

  /// Whether the point is inside.
  bool contains(double x, double y) => x >= left && x <= right && y >= top && y <= bottom;

  /// Whether the two share any area.
  bool overlaps(Box other) =>
      left < other.right && other.left < right && top < other.bottom && other.top < bottom;

  /// This box grown by [by] on every side.
  Box inflate(double by) => Box(left - by, top - by, right + by, bottom + by);

  /// The gap between the two boxes, 0 when they touch or overlap.
  double distanceTo(Box other) {
    final dx = math.max(0.0, math.max(other.left - right, left - other.right));
    final dy = math.max(0.0, math.max(other.top - bottom, top - other.bottom));
    return math.sqrt(dx * dx + dy * dy);
  }

  /// The gap between the box and a point, 0 inside.
  double distanceToPoint(double x, double y) {
    final dx = math.max(0.0, math.max(left - x, x - right));
    final dy = math.max(0.0, math.max(top - y, y - bottom));
    return math.sqrt(dx * dx + dy * dy);
  }

  /// The gap between the box and the segment (x0, y0)-(x1, y1), 0 when the
  /// segment enters it.
  double distanceToSegment(double x0, double y0, double x1, double y1) {
    if (_segmentEnters(x0, y0, x1, y1)) return 0;
    // Not crossing: the nearest pair includes an end of the segment or a
    // corner of the box.
    var best = math.min(distanceToPoint(x0, y0), distanceToPoint(x1, y1));
    for (final (x, y) in [(left, top), (right, top), (left, bottom), (right, bottom)]) {
      best = math.min(best, _pointToSegment(x, y, x0, y0, x1, y1));
    }
    return best;
  }

  bool _segmentEnters(double x0, double y0, double x1, double y1) {
    var enter = 0.0;
    var leave = 1.0;
    bool clip(double from, double delta, double low, double high) {
      if (delta == 0) return from >= low && from <= high;
      final a = (low - from) / delta;
      final b = (high - from) / delta;
      enter = math.max(enter, math.min(a, b));
      leave = math.min(leave, math.max(a, b));
      return enter <= leave;
    }

    return clip(x0, x1 - x0, left, right) && clip(y0, y1 - y0, top, bottom);
  }

  static double _pointToSegment(double x, double y, double x0, double y0, double x1, double y1) {
    final dx = x1 - x0;
    final dy = y1 - y0;
    final lengthSquared = dx * dx + dy * dy;
    final t = lengthSquared == 0
        ? 0.0
        : (((x - x0) * dx + (y - y0) * dy) / lengthSquared).clamp(0.0, 1.0);
    final ox = x - (x0 + dx * t);
    final oy = y - (y0 + dy * t);
    return math.sqrt(ox * ox + oy * oy);
  }

  @override
  bool operator ==(Object other) =>
      other is Box &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'Box($left, $top, $right, $bottom)';
}

/// [wanted], held between [low] and [high]: how something stays in view while
/// what it belongs to has room for it, and leaves with its end. Without any room
/// between the two it goes to [otherwise]. Continuous in everything when
/// [otherwise] lies between the two.
double heldBetween(double wanted, double low, double high, {required double otherwise}) =>
    low <= high ? wanted.clamp(low, high) : otherwise;

/// From [a] to [b] as [t] goes from 0 to 1.
double mix(double a, double b, double t) => a + (b - a) * t;

/// A cubic Bézier segment.
class CurveSegment {
  /// Creates a segment from its four control points.
  const CurveSegment(this.x0, this.y0, this.x1, this.y1, this.x2, this.y2, this.x3, this.y3);

  /// The control points, start to end.
  final double x0, y0, x1, y1, x2, y2, x3, y3;

  /// The point at [t].
  (double, double) at(double t) {
    final u = 1 - t;
    final a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t;
    return (a * x0 + b * x1 + c * x2 + d * x3, a * y0 + b * y1 + c * y2 + d * y3);
  }

  /// The height above [x], for a segment that never turns back sideways. Beyond
  /// an end it is the height of that end.
  double yAt(double x) {
    final isForward = x3 >= x0;
    var low = 0.0;
    var high = 1.0;
    for (var i = 0; i < 40; i++) {
      final middle = (low + high) / 2;
      if ((at(middle).$1 < x) == isForward) {
        low = middle;
      } else {
        high = middle;
      }
    }
    return at((low + high) / 2).$2;
  }
}

/// The shape of a branch: it leaves the thread along it, swings to its lane,
/// runs level and, if it comes back, swings in again. Every joint is
/// horizontal, so there is never a corner.
class BranchCurve {
  /// Shapes a branch that leaves [threadY] at [startX] for [laneY].
  ///
  /// With [rejoins] it is back on the thread at [endX]; without, it runs
  /// level to [endX].
  factory BranchCurve({
    required double startX,
    required double endX,
    required double threadY,
    required double laneY,
    required bool rejoins,
  }) {
    final width = math.max(0.0, endX - startX);
    // A narrow branch stays low, so it reads as an arc and not as a spike.
    final height = math.min(threadY - laneY, width * (rejoins ? 0.55 : 0.95));
    final level = threadY - height;
    final swing = math.min(rejoins ? width / 2 : width * 0.8, 22 + height * 0.72);
    return BranchCurve._(startX, endX, threadY, level, swing, rejoins);
  }

  const BranchCurve._(this.startX, this.endX, this.threadY, this.levelY, this.swing, this.rejoins);

  /// Where it leaves the thread.
  final double startX;

  /// Where it rejoins, or how far it has run.
  final double endX;

  /// The height of the thread.
  final double threadY;

  /// The height of its level run.
  final double levelY;

  /// How wide each swing is.
  final double swing;

  /// Whether it comes back to the thread.
  final bool rejoins;

  /// Where the level run starts.
  double get levelStartX => startX + swing;

  /// Where the level run ends.
  double get levelEndX => rejoins ? endX - swing : endX;

  /// The swing out.
  CurveSegment get outward => CurveSegment(
    startX,
    threadY,
    startX + swing * 0.55,
    threadY,
    startX + swing * 0.45,
    levelY,
    startX + swing,
    levelY,
  );

  /// The swing back, or null for an open branch.
  CurveSegment? get inward => rejoins
      ? CurveSegment(
          endX - swing,
          levelY,
          endX - swing * 0.45,
          levelY,
          endX - swing * 0.55,
          threadY,
          endX,
          threadY,
        )
      : null;
}
