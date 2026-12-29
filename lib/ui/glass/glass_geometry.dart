import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The sides on which a surface continues past its own bounds.
///
/// An open side has no bezel, no rim and no corners: the top bar hangs from
/// above the screen, a sheet rises from below it. The optics of the two
/// neighbouring sides fade out toward the open one.
@immutable
class GlassBleed {
  /// Opens the given sides.
  const GlassBleed({this.left = false, this.top = false, this.right = false, this.bottom = false});

  /// A closed outline: every side is an edge.
  static const GlassBleed none = GlassBleed();

  /// Whether the surface continues past this side.
  final bool left, top, right, bottom;

  @override
  bool operator ==(Object other) =>
      other is GlassBleed &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);
}

/// The outline of a glass surface, before it knows its size.
@immutable
sealed class GlassShape {
  const GlassShape();

  /// The outline for a surface of [size], in its local logical pixels.
  GlassGeometry resolve(Size size);
}

/// A rounded rectangle, closed or open on some sides.
class GlassRoundedShape extends GlassShape {
  /// Creates a shape with one corner [radius].
  const GlassRoundedShape({required this.radius, this.bleed = GlassBleed.none});

  /// The corner radius; capped at half the shorter side, so a large value
  /// makes a capsule.
  final double radius;

  /// The sides the surface continues past.
  final GlassBleed bleed;

  @override
  GlassGeometry resolve(Size size) {
    // Far enough out that neither the bezel nor the corners reach back in.
    final reach = radius.clamp(0.0, 200.0) + 64;
    final rect = Rect.fromLTRB(
      bleed.left ? -reach : 0,
      bleed.top ? -reach : 0,
      size.width + (bleed.right ? reach : 0),
      size.height + (bleed.bottom ? reach : 0),
    );
    final r = math.max(0.0, math.min(radius, rect.shortestSide / 2));
    return GlassGeometry(
      size: size,
      rect: rect,
      radius: r,
      fadeX: _fade(size.width, r, start: bleed.left, end: bleed.right),
      fadeY: _fade(size.height, r, start: bleed.top, end: bleed.bottom),
    );
  }

  static GlassFade _fade(double extent, double radius, {required bool start, required bool end}) {
    if (start == end) return GlassFade.none;
    if (start) return GlassFade(0, math.max(1, extent - radius));
    return GlassFade(extent, math.min(extent - 1, radius));
  }

  @override
  bool operator ==(Object other) =>
      other is GlassRoundedShape && other.radius == radius && other.bleed == bleed;

  @override
  int get hashCode => Object.hash(radius, bleed);
}

/// A capsule with a round cradle carved out of the middle of its top edge.
///
/// The cradle is a circle taken away with a smooth subtraction, so the edge
/// flows into it with no corner. This is the bottom bar wrapped round the
/// add button.
class GlassCradleShape extends GlassShape {
  /// Creates the shape. [centerY] is measured down from the top edge.
  const GlassCradleShape({
    required this.cradleRadius,
    required this.centerY,
    required this.smoothing,
  });

  /// The radius of the carved circle.
  final double cradleRadius;

  /// The centre of the circle, below the top edge.
  final double centerY;

  /// How softly the top edge turns into the cradle.
  final double smoothing;

  @override
  GlassGeometry resolve(Size size) => GlassGeometry(
    size: size,
    rect: Offset.zero & size,
    radius: size.shortestSide / 2,
    cradleCenter: Offset(size.width / 2, centerY),
    cradleRadius: cradleRadius,
    cradleSmoothing: smoothing,
  );

  @override
  bool operator ==(Object other) =>
      other is GlassCradleShape &&
      other.cradleRadius == cradleRadius &&
      other.centerY == centerY &&
      other.smoothing == smoothing;

  @override
  int get hashCode => Object.hash(cradleRadius, centerY, smoothing);
}

/// Where the optics fade along one axis: absent at [zero], whole at [one].
@immutable
class GlassFade {
  /// Fades between two positions, in either order.
  const GlassFade(this.zero, this.one);

  /// No fade: whole everywhere on the surface.
  static const GlassFade none = GlassFade(-1000, -999);

  /// The position with no optics.
  final double zero;

  /// The position from which the optics are whole.
  final double one;

  /// The strength at [position], eased at both ends.
  double at(double position) {
    final s = ((position - zero) / (one - zero)).clamp(0.0, 1.0);
    return s * s * (3 - 2 * s);
  }

  @override
  bool operator ==(Object other) => other is GlassFade && other.zero == zero && other.one == one;

  @override
  int get hashCode => Object.hash(zero, one);
}

/// A resolved glass outline: one signed distance field.
///
/// This is the Dart half of `shaders/liquid_glass.frag`. The shader refracts
/// with this field; the painted tiers clip, light and rim with it; hit testing
/// asks it too. So every tier is the same object.
@immutable
class GlassGeometry {
  /// Creates an outline. Use [GlassShape.resolve].
  const GlassGeometry({
    required this.size,
    required this.rect,
    required this.radius,
    this.cradleCenter = Offset.zero,
    this.cradleRadius = 0,
    this.cradleSmoothing = 0,
    this.fadeX = GlassFade.none,
    this.fadeY = GlassFade.none,
  });

  /// The size of the widget.
  final Size size;

  /// The slab, larger than [size] on open sides.
  final Rect rect;

  /// The corner radius of the slab.
  final double radius;

  /// The centre of the carved circle.
  final Offset cradleCenter;

  /// The radius of the carved circle; 0 for none.
  final double cradleRadius;

  /// The width over which the slab and the circle blend.
  final double cradleSmoothing;

  /// How the optics fade across.
  final GlassFade fadeX;

  /// How the optics fade down.
  final GlassFade fadeY;

  /// Whether a cradle is carved.
  bool get hasCradle => cradleRadius > 0;

  /// Signed distance from [p] to the outline: negative inside, 0 on the rim.
  ///
  /// Exact for a rounded rectangle. Where the cradle blends in it is slightly
  /// off; [insideDistance] corrects for that.
  double signedDistance(Offset p) {
    final center = rect.center;
    final qx = (p.dx - center.dx).abs() - (rect.width / 2 - radius);
    final qy = (p.dy - center.dy).abs() - (rect.height / 2 - radius);
    final ox = math.max(qx, 0.0), oy = math.max(qy, 0.0);
    final slab = math.sqrt(ox * ox + oy * oy) + math.min(math.max(qx, qy), 0.0) - radius;
    if (!hasCradle) return slab;
    final disc = (p - cradleCenter).distance - cradleRadius;
    final k = math.max(cradleSmoothing, 0.001);
    final m = math.max(k - (-slab - disc).abs(), 0.0) / k;
    return m * m * k * 0.25 - math.min(-slab, disc);
  }

  /// The slope of the field at [p]: it points out of the glass.
  Offset gradient(Offset p) {
    const e = 0.1;
    return Offset(
      (signedDistance(p + const Offset(e, 0)) - signedDistance(p - const Offset(e, 0))) / (2 * e),
      (signedDistance(p + const Offset(0, e)) - signedDistance(p - const Offset(0, e))) / (2 * e),
    );
  }

  /// The direction the outline faces near [p], as a unit vector.
  Offset normalAt(Offset p) {
    final g = gradient(p);
    return g / math.max(g.distance, 0.02);
  }

  /// How far [p] is in from the outline; negative outside.
  double insideDistance(Offset p) => -signedDistance(p) / math.max(gradient(p).distance, 0.02);

  /// Whether [p] is on the glass.
  bool contains(Offset p) => signedDistance(p) <= 0;

  /// The strength of the optics at [p]: less than 1 near an open side.
  double opticAt(Offset p) => fadeX.at(p.dx) * fadeY.at(p.dy);

  /// The bezel depth that fits this outline when [wanted] is asked for.
  ///
  /// It stays under half the thickness, so opposite bezels never meet, and
  /// under the corner radius, so the inner contour keeps round corners.
  double fitBezel(double wanted) {
    final half = rect.shortestSide / 2 - 1;
    return math.max(1, math.min(wanted, math.min(half, math.max(radius, 8))));
  }

  /// The same outline moved outward by [d], for clips that must not cut into
  /// an antialiased edge.
  GlassGeometry inflate(double d) => GlassGeometry(
    size: size,
    rect: rect.inflate(d),
    radius: radius + d,
    cradleCenter: cradleCenter,
    cradleRadius: hasCradle ? math.max(0.001, cradleRadius - d) : 0,
    cradleSmoothing: cradleSmoothing,
    fadeX: fadeX,
    fadeY: fadeY,
  );

  /// Points along the outline, clockwise from the end of the top left corner.
  ///
  /// Curves are sampled finely. Straight runs are sampled too, because the
  /// light changes along them: gently near an open side, quickly near a cradle.
  List<Offset> outline() {
    final points = <Offset>[];
    final r = radius;
    void run(Offset a, Offset b, {double every = 24}) {
      final steps = math.max(1, ((b - a).distance / every).ceil());
      for (var i = 0; i < steps; i++) {
        points.add(Offset.lerp(a, b, i / steps)!);
      }
    }

    void corner(Offset center, double from) {
      final steps = math.max(1, (r * math.pi / 2 / 1.5).ceil());
      for (var i = 0; i < steps; i++) {
        points.add(center + Offset.fromDirection(from + math.pi / 2 * i / steps, r));
      }
    }

    final topLeft = Offset(rect.left + r, rect.top);
    final topRight = Offset(rect.right - r, rect.top);
    final cradle = _cradleOutline();
    if (cradle.isEmpty) {
      run(topLeft, topRight);
    } else {
      run(topLeft, cradle.first, every: 2);
      points.addAll(cradle.take(cradle.length - 1));
      run(cradle.last, topRight, every: 2);
    }
    corner(Offset(rect.right - r, rect.top + r), -math.pi / 2);
    run(Offset(rect.right, rect.top + r), Offset(rect.right, rect.bottom - r));
    corner(Offset(rect.right - r, rect.bottom - r), 0);
    run(Offset(rect.right - r, rect.bottom), Offset(rect.left + r, rect.bottom));
    corner(Offset(rect.left + r, rect.bottom - r), math.pi / 2);
    run(Offset(rect.left, rect.bottom - r), Offset(rect.left, rect.top + r));
    corner(Offset(rect.left + r, rect.top + r), math.pi);
    return points;
  }

  /// The outline as a path.
  Path path() {
    if (!hasCradle) {
      return Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    }
    return Path()..addPolygon(outline(), true);
  }

  /// The curve from the top edge round the cradle and back, left to right.
  ///
  /// The left half is walked in small steps along the outline, each pulled back
  /// onto the zero of the field; the right half is its mirror image. Steps
  /// shorten where the edge turns sharply, so the light spreads evenly there.
  List<Offset> _cradleOutline() {
    if (!hasCradle) return const <Offset>[];
    // Beyond this distance from the centre the circle no longer bends the edge.
    final outer = cradleRadius + cradleSmoothing;
    final rise = cradleCenter.dy - rect.top;
    if (rise.abs() >= outer) return const <Offset>[];
    var p = Offset(cradleCenter.dx - math.sqrt(outer * outer - rise * rise), rect.top);
    final left = <Offset>[p];
    // Far more than the walk takes; it only bounds the loop.
    for (var i = 0; i < 2000; i++) {
      final next = _stepAlong(p);
      if (next.dx >= cradleCenter.dx) break;
      left.add(p = next);
    }
    return <Offset>[
      ...left,
      for (final q in left.reversed) Offset(2 * cradleCenter.dx - q.dx, q.dy),
    ];
  }

  /// The next outline point clockwise from [p]: 1 px on, or less where the
  /// outline would turn by more than about four degrees.
  Offset _stepAlong(Offset p) {
    final n = normalAt(p);
    // The normal turned a quarter clockwise runs along the outline.
    final along = Offset(-n.dy, n.dx);
    var next = p;
    for (var step = 1.0; step > 0.06; step /= 2) {
      next = p + along * step;
      for (var i = 0; i < 4; i++) {
        next += normalAt(next) * insideDistance(next);
      }
      final turned = normalAt(next);
      if (turned.dx * n.dx + turned.dy * n.dy > 0.9975) break;
    }
    return next;
  }

  @override
  bool operator ==(Object other) =>
      other is GlassGeometry &&
      other.size == size &&
      other.rect == rect &&
      other.radius == radius &&
      other.cradleCenter == cradleCenter &&
      other.cradleRadius == cradleRadius &&
      other.cradleSmoothing == cradleSmoothing &&
      other.fadeX == fadeX &&
      other.fadeY == fadeY;

  @override
  int get hashCode =>
      Object.hash(size, rect, radius, cradleCenter, cradleRadius, cradleSmoothing, fadeX, fadeY);
}
