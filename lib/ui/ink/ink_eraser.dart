import 'dart:math' as math;
import 'dart:ui';

import 'ink_curve.dart';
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

  /// How deep the tip must reach into a line to cut it, as a base and per
  /// unit of the line's width. An end just cut is rounded to the stroke's
  /// quanta and may lie this far under the tip again; without the margin a
  /// resting eraser would nibble at it.
  static const double _leastDepth = 0.1;
  static const double _leastDepthPerWidth = 0.03;

  /// Points added where a curve is cut are no nearer to each other.
  static const double _leastStep = 1;

  /// How often the remains of a stroke are cut again, at most.
  static const int _mostPasses = 6;

  /// A point this near a cut gives way to the new end. Rounding would turn so
  /// short a step askew, and the line before it with it.
  static const double _stub = 0.5;

  /// Remains shorter than this are dropped as crumbs.
  static const double _crumb = 0.75;

  /// Applies the eraser to [strokes]. Returns the new list, or `null` when
  /// nothing was touched.
  List<InkStroke>? apply(List<InkStroke> strokes, InkEraserMode mode) =>
      _replace(strokes, switch (mode) {
        InkEraserMode.stroke => (stroke) => touches(stroke) ? const <InkStroke>[] : null,
        InkEraserMode.partial => cut,
      });

  static List<InkStroke>? _replace(
    List<InkStroke> strokes,
    List<InkStroke>? Function(InkStroke stroke) remainsOf,
  ) {
    List<InkStroke>? result;
    for (var i = 0; i < strokes.length; i++) {
      final remains = remainsOf(strokes[i]);
      if (remains == null) {
        result?.add(strokes[i]);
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
    if (_depth(stroke, from) <= 0) return true;
    for (var i = 1; i < stroke.length; i++) {
      final to = stroke.pointAt(i);
      if (_near(stroke, from, to)) {
        for (final next in _along(stroke, i)) {
          if (_depth(stroke, from.lerp(next, _deepest(stroke, from, next))) <= 0) return true;
          from = next;
        }
      }
      from = to;
    }
    return false;
  }

  /// What remains of [stroke], in order, or `null` when it is untouched.
  ///
  /// A new end can pull the curve beside a sharp corner back under the tip,
  /// so the remains are cut again until they are clear of it.
  List<InkStroke>? cut(InkStroke stroke) {
    var remains = _cutOnce(stroke);
    for (var i = 1; remains != null && i < _mostPasses; i++) {
      final next = _replace(remains, _cutOnce);
      if (next == null) break;
      remains = next;
    }
    return remains;
  }

  List<InkStroke>? _cutOnce(InkStroke stroke) {
    if (!touches(stroke)) return null;
    if (stroke.length == 1) return const <InkStroke>[];
    // The line as a chain of straight links, fine enough near the eraser,
    // and the runs of it under the tip, counted in links from the start.
    final chain = <_Link>[_Link(stroke.pointAt(0), segment: 0, added: false)];
    final runs = <_Run>[];
    for (var i = 1; i < stroke.length; i++) {
      final to = stroke.pointAt(i);
      if (!_near(stroke, chain.last.end, to)) {
        chain.add(_Link(to, segment: i, added: false));
        continue;
      }
      for (final next in _along(stroke, i)) {
        final from = chain.last.end;
        final index = chain.length - 1;
        chain.add(_Link(next, segment: i, added: next != to));
        final covered = _covered(stroke, from, next);
        if (covered == null) continue;
        final (start, end) = covered;
        final depth = _depth(stroke, from.lerp(next, _deepest(stroke, from, next)));
        if (runs.isNotEmpty && runs.last.end == index + start) {
          runs.last
            ..end = index + end
            ..depth = math.min(runs.last.depth, depth);
        } else {
          runs.add(_Run(index + start, index + end, depth));
        }
      }
    }
    final least = _leastDepth + _leastDepthPerWidth * stroke.width;
    runs.removeWhere((run) => run.depth > -least);
    if (runs.isEmpty) return null;
    return <InkStroke>[
      for (final points in _between(runs, chain))
        if (_length(points) >= _crumb) stroke.withPoints(points),
    ];
  }

  /// The parts of [chain] outside [runs]. Of the links added to follow a
  /// curve, those in a segment with a cut in it, or at its very end, stay: they
  /// hold the rest of it in shape.
  static Iterable<List<InkPoint>> _between(List<_Run> runs, List<_Link> chain) sync* {
    final last = (chain.length - 1).toDouble();
    InkPoint at(double place) {
      final index = math.min(place.floor(), chain.length - 2);
      return chain[index].end.lerp(chain[index + 1].end, place - index);
    }

    final cut = <int>{};
    for (final place in runs.expand((run) => <double>[run.start, run.end])) {
      cut.add(chain[place.ceil()].segment);
      for (final link in <_Link>[chain[place.floor()], chain[place.ceil()]]) {
        if (link.added || _distance(link.end, at(place)) >= _stub) continue;
        cut.addAll(<int>[link.segment, link.segment + 1]);
      }
    }
    var from = 0.0;
    for (final run in runs.followedBy(<_Run>[_Run(last, last, 0)])) {
      if (run.start > from) {
        final start = at(from), end = at(run.start);
        bool isStub(InkPoint point) =>
            (from > 0 && _distance(start, point) < _stub) ||
            (run.start < last && _distance(point, end) < _stub);
        yield <InkPoint>[
          start,
          for (var i = from.floor() + 1; i < run.start; i++)
            if (!isStub(chain[i].end) && (!chain[i].added || cut.contains(chain[i].segment)))
              chain[i].end,
          end,
        ];
      }
      from = run.end;
    }
  }

  /// The points that follow the drawn curve from point [i] - 1 of [stroke]
  /// to point [i], without the first of them.
  static List<InkPoint> _along(InkStroke stroke, int i) {
    final from = stroke.pointAt(i - 1), to = stroke.pointAt(i);
    final start = _at(from), end = _at(to);
    if (start == end) return <InkPoint>[to];
    // Points that coincide with their neighbour give no direction.
    Offset? beyond(int index, int step, Offset from) {
      for (var j = index; j >= 0 && j < stroke.length; j += step) {
        final at = _at(stroke.pointAt(j));
        if (at != from) return at;
      }
      return null;
    }

    final curve = InkCurve(beyond(i - 2, -1, start), start, end, beyond(i + 1, 1, end));
    final steps = math.min(
      curve.stepsFor(
        math.max(
          InkWidths.half(stroke.brush, stroke.width, from),
          InkWidths.half(stroke.brush, stroke.width, to),
        ),
      ),
      math.max(1, curve.length ~/ _leastStep),
    );
    return <InkPoint>[
      for (var step = 1; step < steps; step++) _on(curve, from, to, step / steps),
      to,
    ];
  }

  static InkPoint _on(InkCurve curve, InkPoint from, InkPoint to, double t) {
    final at = curve.at(t), between = from.lerp(to, t);
    return InkPoint(at.dx, at.dy, pressure: between.pressure, tilt: between.tilt);
  }

  static Offset _at(InkPoint point) => Offset(point.x, point.y);

  bool _near(InkStroke stroke, InkPoint a, InkPoint b) {
    // A curve bulges from the straight way by less than a third of it.
    final reach = InkWidths.maxHalf(stroke.brush, stroke.width) + _distance(a, b) / 3;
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

/// A point of a line made of straight links, and the link that leads to it.
class _Link {
  const _Link(this.end, {required this.segment, required this.added});

  final InkPoint end;

  /// Which pair of the stroke's own points it lies between, by the later.
  final int segment;

  /// Whether the point is not one of the stroke's own.
  final bool added;
}

/// A part of a line under the eraser, and how deep the tip reaches into it.
class _Run {
  _Run(this.start, this.end, this.depth);

  final double start;
  double end;
  double depth;
}
