import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';
import 'glass_geometry.dart';
import 'glass_optics.dart';

/// Draws the parts of a glass surface that need no shader: its face, the
/// light on its bezel, the lamp and the touch light.
///
/// The bezel light is not an approximation by gradients. The outline is
/// walked, moved inward in rings, and [GlassOptics.light] is evaluated at
/// every vertex of the resulting mesh, so the rim turns with the shape round
/// corners and cradle exactly as the shader's does. The mesh is built once
/// per outline and material.
class GlassPainter {
  /// Creates a painter for one resolved outline and material.
  GlassPainter({required this.geometry, required this.material, this.lamp});

  /// The outline.
  final GlassGeometry geometry;

  /// The material.
  final GlassMaterial material;

  /// The lamp shining on the surface, if any.
  final GlassLamp? lamp;

  /// The outline as a path.
  late final Path path = geometry.path();

  ui.Vertices? _bezelLight;

  Rect get _bounds => Offset.zero & geometry.size;

  /// Where the lamp is on this surface.
  Offset get _lampCenter => lamp!.center + Offset(geometry.size.width / 2, 0);

  /// Fills the outline with the solid tier's gradient.
  void paintSolidFace(Canvas canvas) {
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          _bounds.topCenter,
          _bounds.bottomCenter,
          _spread(material.solidFace),
        ),
    );
  }

  /// Fills the outline with [tint] over the app's black: what the filtered
  /// tiers look like when nothing lies underneath.
  void paintIdleFace(Canvas canvas, Color tint) =>
      canvas.drawPath(path, Paint()..color = Color.alphaBlend(tint, AppColors.black));

  /// Lays [tint] over a filtered backdrop.
  void paintTint(Canvas canvas, Color tint) => canvas.drawPath(path, Paint()..color = tint);

  /// Lights the bezel: the rim, the thickness, and shade on the far side.
  void paintBezelLight(Canvas canvas) {
    final mesh = _bezelLight ??= _buildBezelLight();
    canvas.save();
    canvas.clipPath(path);
    final paint = Paint()..color = const Color(0xFFFFFFFF);
    if (geometry.hasCradle) {
      // Where the edge turns into the cradle the mesh folds over itself. Every
      // vertex carries the light of its own position, so in a layer of its own
      // the overlap can simply replace instead of adding up.
      canvas.saveLayer(_bounds, Paint());
      canvas.drawVertices(mesh, BlendMode.dst, paint..blendMode = BlendMode.src);
      canvas.restore();
    } else {
      canvas.drawVertices(mesh, BlendMode.dst, paint);
    }
    canvas.restore();
  }

  /// Lets the lamp's light fall on the surface and run along the rim.
  void paintLamp(Canvas canvas) {
    final lamp = this.lamp;
    if (lamp == null) return;
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.radial(
          _lampCenter,
          lamp.radius,
          <Color>[_white(lamp.strength), _white(lamp.strength * 0.3), _white(0)],
          const <double>[0, 0.5, 1],
        ),
    );
    _paintRim(
      canvas,
      ui.Gradient.radial(_lampCenter, lamp.rimRadius, <Color>[_white(lamp.rimStrength), _white(0)]),
    );
  }

  /// Draws the touch light: a pool under the finger that catches the rim.
  void paintTouch(Canvas canvas, GlassTouch touch) {
    if (touch.strength <= 0) return;
    canvas.drawPath(path, Paint()..shader = _pool(touch, GlassTouch.surfaceGain));
    _paintRim(canvas, _pool(touch, GlassTouch.rimGain));
  }

  /// How far past the outline the shadow is drawn.
  static const double shadowReach = 64;

  /// Draws the shadow the surface throws on what is under it, and nothing
  /// where the glass itself is, so it never darkens the refracted backdrop.
  void paintShadow(Canvas canvas) {
    final slab = RRect.fromRectAndRadius(geometry.rect, Radius.circular(geometry.radius));
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(geometry.rect.inflate(shadowReach)),
        path,
      ),
    );
    canvas.drawRRect(
      slab.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.restore();
  }

  /// Frees the mesh.
  void dispose() {
    _bezelLight?.dispose();
    _bezelLight = null;
  }

  /// A hairline just inside the outline: half of the stroke is clipped.
  void _paintRim(Canvas canvas, Shader shader) {
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = shader,
    );
    canvas.restore();
  }

  static Shader _pool(GlassTouch touch, double gain) {
    // The shader's falloff is (1 - distance)^2; five stops follow it closely.
    const stops = <double>[0, 0.25, 0.5, 0.75, 1];
    final peak = gain * touch.strength.clamp(0.0, 1.0);
    return ui.Gradient.radial(touch.position, GlassTouch.radius, <Color>[
      for (final s in stops) _white(peak * (1 - s) * (1 - s)),
    ], stops);
  }

  static Color _white(double alpha) =>
      const Color(0xFFFFFFFF).withValues(alpha: alpha.clamp(0.0, 1.0));

  static List<Color> _spread(List<Color> colors) =>
      colors.length == 1 ? <Color>[colors.first, colors.first] : colors;

  /// Distances in from the outline at which the light is evaluated: dense
  /// where the rim falls off, sparse where little is left.
  static const List<double> _rings = <double>[0, 0.3, 0.7, 1.1, 2.5, 4, 6.5, 10, 15, 21];

  ui.Vertices _buildBezelLight() {
    final points = geometry.outline();
    final count = points.length;
    final bezel = geometry.fitBezel(material.bezel);
    final rings = <double>[
      for (final ring in _rings)
        if (ring < bezel - 1) ring,
      bezel,
    ];
    final normals = <Offset>[for (final p in points) geometry.normalAt(p)];
    final reach = <double>[
      for (var i = 0; i < count; i++) _ridgeDepth(points[i], normals[i], bezel),
    ];
    final positions = Float32List(count * rings.length * 2);
    final colors = Int32List(count * rings.length);
    final toLight = material.light;

    for (var j = 0; j < rings.length; j++) {
      for (var i = 0; i < count; i++) {
        final p = points[i] - normals[i] * math.min(rings[j], reach[i]);
        // Lit from the field at the vertex, as the shader lights a pixel.
        final light = GlassOptics.light(
          inside: geometry.insideDistance(p),
          bezel: bezel,
          normal: geometry.normalAt(p),
          toLight: toLight,
          rim: material.rim,
          rimSide: material.rimSide,
          haze: material.haze,
          shade: material.shade,
        );
        final optic = geometry.opticAt(p);
        final v = j * count + i;
        positions[v * 2] = p.dx;
        positions[v * 2 + 1] = p.dy;
        colors[v] = _whiteOverShade(light.white * optic, light.shade * optic);
      }
    }

    final indices = Uint16List((rings.length - 1) * count * 6);
    var n = 0;
    for (var j = 0; j < rings.length - 1; j++) {
      for (var i = 0; i < count; i++) {
        final a = j * count + i, b = j * count + (i + 1) % count;
        final c = a + count, d = b + count;
        indices
          ..[n++] = a
          ..[n++] = b
          ..[n++] = c
          ..[n++] = b
          ..[n++] = d
          ..[n++] = c;
      }
    }
    return ui.Vertices.raw(ui.VertexMode.triangles, positions, colors: colors, indices: indices);
  }

  /// Where the light coming in from [point] meets the light from another side:
  /// the depth at which the field stops deepening. Rings past it collapse.
  double _ridgeDepth(Offset point, Offset normal, double bezel) {
    if (!geometry.hasCradle) return bezel;
    const step = 0.5;
    var inside = 0.0;
    for (var depth = step; depth < bezel; depth += step) {
      final next = -geometry.signedDistance(point - normal * depth);
      if (next - inside < step * 0.3) return depth - step;
      inside = next;
    }
    return bezel;
  }

  /// One colour equal to [white] of white laid over [shade] of black.
  static int _whiteOverShade(double white, double shade) {
    final alpha = white + shade * (1 - white);
    if (alpha <= 0) return 0x00FFFFFF;
    final level = (white / alpha * 255).round().clamp(0, 255);
    return (alpha * 255).round().clamp(0, 255) << 24 | level << 16 | level << 8 | level;
  }
}
