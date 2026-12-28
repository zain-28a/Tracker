import 'dart:math' as math;
import 'dart:ui';

import 'ink_stroke.dart';

/// The width of a line at a point.
abstract final class InkWidths {
  /// Half the width of [brush] at [point], for a nominal [width].
  ///
  /// A pen runs from 0.4 to 1.6 of its nominal width with pressure and grows
  /// by up to a half more as it leans over, like the side of a pencil. A
  /// highlighter is even.
  static double half(InkBrush brush, double width, InkPoint point) {
    if (brush == InkBrush.highlighter) return width / 2;
    final lean = ((point.tilt - _uprightTilt) / (1 - _uprightTilt)).clamp(0.0, 1.0);
    return width / 2 * (0.4 + 1.2 * point.pressure) * (1 + 0.5 * lean);
  }

  /// The most [half] can return.
  static double maxHalf(InkBrush brush, double width) =>
      brush == InkBrush.highlighter ? width / 2 : width / 2 * 1.6 * 1.5;

  /// The lean of a hand writing normally, about 45 degrees, which should not
  /// widen the line.
  static const double _uprightTilt = 0.5;
}

/// Geometry of finished strokes.
extension InkStrokeGeometry on InkStroke {
  /// Everything the stroke can touch when painted.
  Rect get paintBounds =>
      Rect.fromLTRB(left, top, right, bottom).inflate(InkWidths.maxHalf(brush, width));

  /// Builds the filled outline of the stroke.
  Path buildOutline() {
    final builder = InkOutlineBuilder(brush: brush, width: width);
    for (var i = 0; i < length; i++) {
      builder.add(pointAt(i));
    }
    return builder.build();
  }
}

/// Turns points into the filled outline of a line of varying width.
///
/// The centre line is a smooth curve through the points. The outline is one
/// path of ribbons, joints and round ends that all wind the same way, filled
/// with the non-zero rule. That has two uses: a small loop of a thick line
/// has no hole in it, and a translucent line that crosses itself does not
/// darken at the crossing.
///
/// Points are added as they arrive. All but the last piece of the outline is
/// final once built, so the cost of a frame does not grow with the stroke.
class InkOutlineBuilder {
  /// Creates a builder for a line of nominal [width] in page units.
  InkOutlineBuilder({required this.brush, required this.width});

  /// What the line is drawn with.
  final InkBrush brush;

  /// The nominal width.
  final double width;

  /// How far the drawn outline may stray from the true curve, in page units.
  static const double _tolerance = 0.04;

  /// Points nearer than this to the last one add nothing to the outline.
  static const double _coincident = 1e-3;

  final _Ribbon _final = _Ribbon();

  // The last three points; the piece between the last two is not final yet.
  _Node? _a, _b, _c;

  /// Appends [point] to the line.
  void add(InkPoint point) {
    final node = _nodeOf(point);
    final last = _c;
    if (last == null) {
      _final.start(node.at, node.half);
      _c = node;
      return;
    }
    if ((node.at - last.at).distance < _coincident) return;
    final before = _b;
    if (before != null) _piece(_final, _a, before, last, node);
    _a = _b;
    _b = _c;
    _c = node;
  }

  /// The outline so far, ending at [tail] if given, else at the last point.
  Path build({InkPoint? tail}) {
    final last = _c;
    if (last == null) return Path();
    final ribbon = _Ribbon.of(_final);
    var end = last;
    final before = _b;
    var tailNode = tail == null ? null : _nodeOf(tail);
    if (tailNode != null && (tailNode.at - last.at).distance < _coincident) tailNode = null;
    if (before != null) _piece(ribbon, _a, before, last, tailNode);
    if (tailNode != null) {
      _piece(ribbon, before, last, tailNode, null);
      end = tailNode;
    }
    return ribbon.finish(end.at, end.half);
  }

  _Node _nodeOf(InkPoint point) =>
      _Node(Offset(point.x, point.y), InkWidths.half(brush, width, point));

  /// Adds the curve from [from] to [to], shaped by the neighbours.
  static void _piece(_Ribbon ribbon, _Node? before, _Node from, _Node to, _Node? after) {
    final chord = to.at - from.at;
    final length = chord.distance;
    final startTangent = _tangent(before?.at, from.at, to.at);
    final endTangent = _tangent(from.at, to.at, after?.at);
    final turn = _angle(startTangent, chord) + _angle(chord, endTangent);
    var steps = 1;
    if (turn > 1e-3) {
      final radius = length / turn + math.max(from.half, to.half);
      steps = (turn / math.sqrt(8 * _tolerance / radius)).ceil().clamp(1, 24);
    }
    final m1 = startTangent * length;
    final m2 = endTangent * length;
    ribbon.face(_unit(m1) ?? chord / length);
    for (var i = 1; i <= steps; i++) {
      final t = i / steps, t2 = t * t, t3 = t2 * t;
      final at =
          from.at * (2 * t3 - 3 * t2 + 1) +
          m1 * (t3 - 2 * t2 + t) +
          to.at * (3 * t2 - 2 * t3) +
          m2 * (t3 - t2);
      final heading =
          from.at * (6 * t2 - 6 * t) +
          m1 * (3 * t2 - 4 * t + 1) +
          to.at * (6 * t - 6 * t2) +
          m2 * (3 * t2 - 2 * t);
      ribbon.lineTo(
        i == steps ? to.at : at,
        _unit(heading) ?? chord / length,
        from.half + (to.half - from.half) * t,
      );
    }
  }

  /// The direction of the curve at [at], at most one unit long. The nearer
  /// neighbour counts for more, which keeps uneven spacing from overshooting.
  static Offset _tangent(Offset? before, Offset at, Offset? after) {
    if (before == null && after == null) return Offset.zero;
    if (before == null) return (after! - at) / (after - at).distance;
    if (after == null) return (at - before) / (at - before).distance;
    final d0 = (at - before).distance;
    final d1 = (after - at).distance;
    return ((at - before) / d0 * d1 + (after - at) / d1 * d0) / (d0 + d1);
  }

  static double _angle(Offset a, Offset b) =>
      math.atan2((a.dx * b.dy - a.dy * b.dx).abs(), a.dx * b.dx + a.dy * b.dy);

  static Offset? _unit(Offset vector) {
    final length = vector.distance;
    return length < 1e-9 ? null : vector / length;
  }
}

class _Node {
  const _Node(this.at, this.half);

  final Offset at;
  final double half;
}

/// Collects the outline: a band between a left and a right edge, broken
/// where the line turns too sharply for the band not to fold over itself.
class _Ribbon {
  _Ribbon() : _path = Path(), _left = <Offset>[], _right = <Offset>[];

  _Ribbon.of(_Ribbon other)
    : _path = Path.from(other._path),
      _left = List<Offset>.of(other._left),
      _right = List<Offset>.of(other._right),
      _at = other._at,
      _heading = other._heading,
      _half = other._half;

  /// Bands are closed at this length, so that copying an open one is cheap.
  static const int _maxBand = 48;

  /// The cosine of the sharpest turn, about 18 degrees, left as it is.
  static const double _roundBelow = 0.95;

  final Path _path;
  final List<Offset> _left;
  final List<Offset> _right;
  Offset _at = Offset.zero;
  Offset? _heading;
  double _half = 0;

  void start(Offset at, double half) {
    _at = at;
    _half = half;
    _joint(at, half);
  }

  /// Sets the direction of the very first band; later calls change nothing,
  /// as pieces of the curve meet with one tangent.
  void face(Offset heading) {
    if (_heading != null) return;
    _heading = heading;
    _open(heading);
  }

  void lineTo(Offset at, Offset heading, double half) {
    final step = at - _at;
    final side = _sideOf(heading) * half;
    final left = at + side;
    final right = at - side;
    if (_ahead(_heading!, step) &&
        _ahead(heading, step) &&
        _ahead(left - _left.last, step) &&
        _ahead(right - _right.last, step)) {
      if (_left.length >= _maxBand) {
        // The next band overlaps this one by a step, so no seam can show.
        final lastLeft = _left[_left.length - 2], lastRight = _right[_right.length - 2];
        final endLeft = _left.last, endRight = _right.last;
        _close();
        _left.addAll(<Offset>[lastLeft, endLeft]);
        _right.addAll(<Offset>[lastRight, endRight]);
      }
      _left.add(left);
      _right.add(right);
      // The straight step cuts across the outside of a turn; round it off.
      if (_dot(_heading!, heading) < _roundBelow) _joint(at, half);
      _at = at;
      _heading = heading;
      _half = half;
      return;
    }
    // A sharp turn: this step becomes a straight bar with round ends.
    _close();
    final length = step.distance;
    if (length > 0) {
      final across = _sideOf(step / length);
      _path.addPolygon(<Offset>[
        _at + across * _half,
        at + across * half,
        at - across * half,
        _at - across * _half,
      ], true);
    }
    _joint(_at, _half);
    _joint(at, half);
    _at = at;
    _heading = heading;
    _half = half;
    _open(heading);
  }

  Path finish(Offset at, double half) {
    _close();
    _joint(at, half);
    return _path;
  }

  void _open(Offset heading) {
    final side = _sideOf(heading) * _half;
    _left.add(_at + side);
    _right.add(_at - side);
  }

  void _close() {
    if (_left.length > 1) _path.addPolygon(<Offset>[..._left, ..._right.reversed], true);
    _left.clear();
    _right.clear();
  }

  // Clockwise, as the bands are.
  void _joint(Offset at, double half) => _path.addOval(Rect.fromCircle(center: at, radius: half));

  static bool _ahead(Offset a, Offset b) => _dot(a, b) > 0;

  static double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

  static Offset _sideOf(Offset heading) => Offset(heading.dy, -heading.dx);
}
