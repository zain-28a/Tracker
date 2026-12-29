import 'dart:math' as math;
import 'dart:ui';

/// The curve a line follows from one of its points to the next.
///
/// The outline draws it and the eraser cuts along it, so that what is erased
/// is what is seen. No two neighbouring points given may coincide.
class InkCurve {
  /// The curve from [from] to [to], shaped by the points [before] and
  /// [after] them, which are null at the ends of the line.
  factory InkCurve(Offset? before, Offset from, Offset to, Offset? after) {
    final chord = to - from;
    final length = chord.distance;
    final startTangent = _tangent(before, from, to);
    final endTangent = _tangent(from, to, after);
    return InkCurve._(
      from,
      to,
      startTangent * length,
      endTangent * length,
      length,
      _angle(startTangent, chord) + _angle(chord, endTangent),
    );
  }

  const InkCurve._(this.from, this.to, this._start, this._end, this.length, this.turn);

  /// How far the drawn line may stray from the true curve, in page units.
  static const double _tolerance = 0.04;

  /// Where the curve starts.
  final Offset from;

  /// Where it ends.
  final Offset to;

  // The curve's derivative at both ends.
  final Offset _start;
  final Offset _end;

  /// The straight distance between the ends.
  final double length;

  /// How much the curve turns, in radians.
  final double turn;

  /// How many straight steps follow the curve closely enough for a line of
  /// half width [half] around it.
  int stepsFor(double half) {
    if (turn <= 1e-3) return 1;
    final radius = length / turn + half;
    return (turn / math.sqrt(8 * _tolerance / radius)).ceil().clamp(1, 24);
  }

  /// The place at [t], 0 to 1.
  Offset at(double t) {
    final t2 = t * t, t3 = t2 * t;
    return from * (2 * t3 - 3 * t2 + 1) +
        _start * (t3 - 2 * t2 + t) +
        to * (3 * t2 - 2 * t3) +
        _end * (t3 - t2);
  }

  /// The direction at [t], one unit long.
  Offset headingAt(double t) {
    final t2 = t * t;
    return _unit(
          from * (6 * t2 - 6 * t) +
              _start * (3 * t2 - 4 * t + 1) +
              to * (6 * t - 6 * t2) +
              _end * (3 * t2 - 2 * t),
        ) ??
        (to - from) / length;
  }

  /// The direction of the line at [at], at most one unit long. The nearer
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
