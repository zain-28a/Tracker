import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'drop_physics.dart';

/// A round thing the drop has to flow round, such as the add button in its
/// cradle: it carves the drop, and its light falls on it.
@immutable
class DropObstacle {
  /// Describes a disc at [center], in the bar's own pixels.
  const DropObstacle({
    required this.center,
    required this.radius,
    required this.clearance,
    this.light = 1,
  });

  /// The middle of the disc.
  final Offset center;

  /// Its radius.
  final double radius;

  /// How far the drop keeps from it.
  final double clearance;

  /// How much light it gives, 0 to 1.
  final double light;

  /// The radius of what the drop cannot enter.
  double get reach => radius + clearance;

  @override
  bool operator ==(Object other) =>
      other is DropObstacle &&
      other.center == center &&
      other.radius == radius &&
      other.clearance == clearance &&
      other.light == light;

  @override
  int get hashCode => Object.hash(center, radius, clearance, light);
}

/// The room the drop lives in: a bar with round ends, and what stands in it.
@immutable
class DropChannel {
  /// Describes a bar of [size]. The drop rests [inset] from its long sides.
  const DropChannel({required this.size, this.inset = 6, this.obstacle});

  /// The size of the bar.
  final Size size;

  /// The space over and under the resting drop.
  final double inset;

  /// What it flows round, if anything.
  final DropObstacle? obstacle;

  /// The least space the drop leaves to the bar's edge when it swells.
  static const double wall = 2.5;

  /// Half the height of the resting drop.
  double get radius => math.max(1, size.height / 2 - inset);

  @override
  bool operator ==(Object other) =>
      other is DropChannel &&
      other.size == size &&
      other.inset == inset &&
      other.obstacle == obstacle;

  @override
  int get hashCode => Object.hash(size, inset, obstacle);
}

/// The outline of the drop at one moment: two round ends of their own size,
/// joined by their tangents.
///
/// Its area is that of the resting drop. When it grows thin, or loses room to
/// the obstacle, it grows longer by as much, as a drop of liquid would. The
/// limits are those of taste: it never gets thinner than a third of its
/// height, nor longer than [maxSpan] times it.
@immutable
class DropShape {
  const DropShape._({
    required this.left,
    required this.leftRadius,
    required this.right,
    required this.rightRadius,
    required this.middle,
    required this.lean,
    required this.softness,
  });

  /// The form that [drop] takes in [channel].
  factory DropShape.of(DropPhysics drop, DropChannel channel) {
    final rest = channel.radius;
    final room = math.max(1.0, channel.size.height / 2 - DropChannel.wall);
    final width = math.max(drop.width, rest * 2 + 0.5);
    final swell = 1 + 0.09 * drop.swell;
    final volume = areaOf(rest, rest, width - rest * 2) * swell * swell;

    // Under the button it keeps to the floor of the bar and as thick as it
    // can, or too little of it would be left there.
    final under = _underOf(drop.center, width * math.exp(drop.stretch), channel);
    final thin = drop.stretch * (1 - 0.75 * under);
    final radius = (rest * swell * math.exp(-0.62 * thin)).clamp(rest * 0.36, room);
    final middle = channel.size.height / 2 + (room - radius) * 0.7 * under;

    final taper = drop.taper.abs() * (1 - 0.8 * under);
    final front = math.min(radius * (1 + 0.1 * taper), room);
    final back = radius * (1 - 0.42 * taper);
    final toRight = drop.taper >= 0;
    final a = toRight ? back : front, b = toRight ? front : back;

    var span = _spanFor(volume, a, b, rest);
    for (var i = 0; i < 4; i++) {
      final lost = _carved(drop.center, span, a, b, middle, channel);
      if (lost <= 0) break;
      span = _spanFor(volume + lost, a, b, rest);
    }
    // The ends differ in size: the middle of the whole length is the centre.
    // It is pushed off the ends of the bar rather than flattened against them.
    final length = span + a + b;
    const end = DropChannel.wall + 1;
    final spare = channel.size.width - length - end * 2;
    final from = drop.center - length / 2;
    final start = (spare > 0 ? from.clamp(end, end + spare) : from) + a;
    return DropShape._(
      left: start,
      leftRadius: a,
      right: start + span,
      rightRadius: b,
      middle: middle,
      lean: drop.lean * (1 - 0.8 * under),
      softness: 4 + 10 * under,
    );
  }

  /// The longest distance between the middles of the ends, in resting radii.
  static const double maxSpan = 7;

  /// The middle of the left end.
  final double left;

  /// The radius of the left end.
  final double leftRadius;

  /// The middle of the right end.
  final double right;

  /// The radius of the right end.
  final double rightRadius;

  /// The height of its axis.
  final double middle;

  /// How far it shifts sideways per pixel down.
  final double lean;

  /// How far its sides swell out between the ends.
  double get bulge => _bulgeOf(right - left);

  /// Over what distance the obstacle cuts into it.
  final double softness;

  /// Long sides are arcs of one large circle; short ones are all but straight.
  static double _bulgeOf(double span) => math.min(span * span / 2080, 3.2);

  /// Everything it covers, before the bar and the obstacle cut into it.
  Rect get bounds {
    final r = math.max(leftRadius, rightRadius) + bulge;
    final side = lean.abs() * r;
    return Rect.fromLTRB(
      left - leftRadius - side,
      middle - r,
      right + rightRadius + side,
      middle + r,
    );
  }

  /// Its area, before the obstacle cuts into it.
  double get area => areaOf(leftRadius, rightRadius, right - left);

  /// Its area after the obstacle in [channel] cut into it.
  double areaIn(DropChannel channel) =>
      area -
      _carved(
        (left - leftRadius + right + rightRadius) / 2,
        right - left,
        leftRadius,
        rightRadius,
        middle,
        channel,
      );

  /// The area of two discs [span] apart with everything between their outer
  /// tangents.
  static double areaOf(double a, double b, double span) {
    if (span <= (a - b).abs()) return math.pi * math.max(a, b) * math.max(a, b);
    final angle = math.asin((a - b) / span);
    final skin = _bulgeOf(span) * span * 16 / 15;
    return (a + b) * span * math.cos(angle) +
        skin +
        a * a * (math.pi / 2 + angle) +
        b * b * (math.pi / 2 - angle);
  }

  /// How far apart the ends must be for the drop to hold [volume].
  static double _spanFor(double volume, double a, double b, double rest) {
    var low = (a - b).abs() + 0.01, high = rest * maxSpan;
    if (areaOf(a, b, low) >= volume) return low;
    for (var i = 0; i < 22; i++) {
      final mid = (low + high) / 2;
      areaOf(a, b, mid) < volume ? low = mid : high = mid;
    }
    return high;
  }

  /// How much of the drop is beside or under the obstacle, 0 to 1.
  static double _underOf(double center, double width, DropChannel channel) {
    final obstacle = channel.obstacle;
    if (obstacle == null) return 0;
    final far = obstacle.reach + width / 2;
    final t = (1 - (center - obstacle.center.dx).abs() / far).clamp(0.0, 1.0) * 2.4;
    final s = math.min(t, 1.0);
    return s * s * (3 - 2 * s);
  }

  /// The area the obstacle takes from a drop.
  static double _carved(
    double center,
    double span,
    double a,
    double b,
    double middle,
    DropChannel channel,
  ) {
    final obstacle = channel.obstacle;
    if (obstacle == null) return 0;
    final start = center - (span + a + b) / 2;
    final end = start + span + a + b;
    final reach = obstacle.reach;
    final from = math.max(start, obstacle.center.dx - reach);
    final to = math.min(end, obstacle.center.dx + reach);
    if (from >= to) return 0;
    const steps = 24;
    final dx = (to - from) / steps;
    var sum = 0.0;
    for (var i = 0; i < steps; i++) {
      final x = from + (i + 0.5) * dx;
      final half = _halfHeight(x - start - a, span, a, b);
      final off = x - obstacle.center.dx;
      final rise = math.sqrt(math.max(0, reach * reach - off * off));
      final top = math.max(middle - half, obstacle.center.dy - rise);
      final bottom = math.min(middle + half, obstacle.center.dy + rise);
      sum += math.max(0, bottom - top) * dx;
    }
    return sum;
  }

  /// Half the height of the drop at [x] from the middle of its left end.
  static double _halfHeight(double x, double span, double a, double b) {
    final s = ((a - b) / math.max(span, 0.001)).clamp(-0.999, 0.999);
    final c = math.sqrt(1 - s * s);
    if (x < a * s) return math.sqrt(math.max(0, a * a - x * x));
    if (x > span + b * s) return math.sqrt(math.max(0, b * b - (x - span) * (x - span)));
    return (a - x * s) / c;
  }
}
