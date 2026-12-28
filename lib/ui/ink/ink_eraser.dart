import 'dart:math' as math;
import 'dart:ui';

import 'ink_outline.dart';
import 'ink_stroke.dart';

/// How the eraser works.
enum InkEraserMode {
  /// Touching a stroke removes all of it.
  stroke,

  /// Only what the eraser passes over is removed.
  partial,
}

/// The eraser's geometry: a round tip swept from one place to the next.
///
/// Sweeping matters: a quick hand moves many pixels between two readings and
/// must not jump over a line.
class InkEraserSweep {
  /// A tip of [radius] page units moving from [from] to [to].
  InkEraserSweep({required this.from, required this.to, required this.radius})
    : bounds = Rect.fromPoints(from, to).inflate(radius);

  /// Where the tip was.
  final Offset from;

  /// Where the tip is.
  final Offset to;

  /// The tip's radius.
  final double radius;

  /// Everything the sweep covers.
  final Rect bounds;

  /// A cut that would take less than this off a line is not made, so that a
  /// resting eraser does not nibble at the ends it has just cut.
  static const double _leastCut = 0.15;

  /// Remains shorter than this are dropped as crumbs.
  static const double _crumb = 0.75;

  /// Applies the eraser to [strokes]. Returns the new list, or `null` when
  /// nothing was touched.
  List<InkStroke>? apply(List<InkStroke> strokes, InkEraserMode mode) {
    List<InkStroke>? result;
    for (var i = 0; i < strokes.length; i++) {
      final stroke = strokes[i];
      final remains = switch (mode) {
        InkEraserMode.stroke => touches(stroke) ? const <InkStroke>[] : null,
        InkEraserMode.partial => cut(stroke),
      };
      if (remains == null) {
        result?.add(stroke);
      } else {
        (result ??= strokes.sublist(0, i)).addAll(remains);
      }
    }
    return result;
  }

  /// Whether the eraser meets the ink of [stroke].
  bool touches(InkStroke stroke) {
    if (!bounds.overlaps(stroke.paintBounds)) return false;
    var from = stroke.pointAt(0);
    if (stroke.length == 1) return _depth(stroke, from) <= 0;
    for (var i = 1; i < stroke.length; i++) {
      final to = stroke.pointAt(i);
      if (_near(stroke, from, to) &&
          _depth(stroke, from.lerp(to, _deepest(stroke, from, to))) <= 0) {
        return true;
      }
      from = to;
    }
    return false;
  }

  /// What remains of [stroke], in order, or `null` when it is untouched.
  List<InkStroke>? cut(InkStroke stroke) {
    if (!touches(stroke)) return null;
    if (stroke.length == 1) return const <InkStroke>[];
    final remains = <List<InkPoint>>[];
    var piece = <InkPoint>[stroke.pointAt(0)];
    var removed = 0.0;
    for (var i = 1; i < stroke.length; i++) {
      final from = stroke.pointAt(i - 1), to = stroke.pointAt(i);
      final gone = _near(stroke, from, to) ? _covered(stroke, from, to) : null;
      if (gone == null) {
        piece.add(to);
        continue;
      }
      final (start, end) = gone;
      removed += (end - start) * _distance(from, to);
      if (start > 0) piece.add(from.lerp(to, start));
      if (start > 0 || piece.length > 1) remains.add(piece);
      piece = end < 1 ? <InkPoint>[from.lerp(to, end), to] : <InkPoint>[to];
    }
    if (piece.length > 1) remains.add(piece);
    if (remains.isEmpty) return const <InkStroke>[];
    if (removed < _leastCut) return null;
    return <InkStroke>[
      for (final points in remains)
        if (_length(points) >= _crumb) stroke.withPoints(points),
    ];
  }

  bool _near(InkStroke stroke, InkPoint a, InkPoint b) {
    final reach = InkWidths.maxHalf(stroke.brush, stroke.width);
    return math.min(a.x, b.x) - reach <= bounds.right &&
        math.max(a.x, b.x) + reach >= bounds.left &&
        math.min(a.y, b.y) - reach <= bounds.bottom &&
        math.max(a.y, b.y) + reach >= bounds.top;
  }

  /// Distance from the eraser's edge to the ink's edge at [point]; zero or
  /// less where the eraser is over the ink.
  double _depth(InkStroke stroke, InkPoint point) {
    final at = Offset(point.x, point.y);
    final path = to - from;
    final squared = path.distanceSquared;
    final along = squared == 0
        ? 0.0
        : (((at.dx - from.dx) * path.dx + (at.dy - from.dy) * path.dy) / squared).clamp(0.0, 1.0);
    return (at - from - path * along).distance -
        radius -
        InkWidths.half(stroke.brush, stroke.width, point);
  }

  /// Where between [a] and [b] the eraser is deepest. Distance to a sweep is
  /// a convex function along a line, so narrowing in on the least works.
  double _deepest(InkStroke stroke, InkPoint a, InkPoint b) {
    var low = 0.0, high = 1.0;
    for (var i = 0; i < 24; i++) {
      final third = (high - low) / 3;
      final left = _depth(stroke, a.lerp(b, low + third));
      final right = _depth(stroke, a.lerp(b, high - third));
      if (left <= right) {
        high -= third;
      } else {
        low += third;
      }
    }
    return (low + high) / 2;
  }

  /// The part of the line from [a] to [b] under the eraser, as fractions.
  (double, double)? _covered(InkStroke stroke, InkPoint a, InkPoint b) {
    final startIn = _depth(stroke, a) <= 0, endIn = _depth(stroke, b) <= 0;
    if (startIn && endIn) return (0, 1);
    final inside = startIn
        ? 0.0
        : endIn
        ? 1.0
        : _deepest(stroke, a, b);
    if (_depth(stroke, a.lerp(b, inside)) > 0) return null;
    double edge(double inner, double outer) {
      for (var i = 0; i < 20; i++) {
        final middle = (inner + outer) / 2;
        if (_depth(stroke, a.lerp(b, middle)) <= 0) {
          inner = middle;
        } else {
          outer = middle;
        }
      }
      return outer;
    }

    return (startIn ? 0 : edge(inside, 0), endIn ? 1 : edge(inside, 1));
  }

  static double _distance(InkPoint a, InkPoint b) => Offset(b.x - a.x, b.y - a.y).distance;

  static double _length(List<InkPoint> points) {
    var length = 0.0;
    for (var i = 1; i < points.length; i++) {
      length += _distance(points[i - 1], points[i]);
    }
    return length;
  }
}
