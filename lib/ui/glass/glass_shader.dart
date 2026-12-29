import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'glass_geometry.dart';
import 'glass_optics.dart';

/// Loads the refraction shader once for the whole app and answers whether
/// this device can use it.
abstract final class GlassShader {
  static const String _asset = 'shaders/liquid_glass.frag';

  static ui.FragmentProgram? _program;
  static Future<bool>? _loading;

  /// The compiled program, or `null` until [load] has proved it works.
  static ui.FragmentProgram? get program => _program;

  /// Whether the shader is loaded and usable as a backdrop filter.
  static bool get isReady => _program != null;

  /// Loads and probes the shader. Completes with false, never an error, where
  /// the renderer cannot run it (the web, or any engine without Impeller).
  ///
  /// Await it during start-up, so the first frame already has its glass.
  static Future<bool> load() => _loading ??= _probe();

  static Future<bool> _probe() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return false;
    try {
      final program = await ui.FragmentProgram.fromAsset(_asset);
      // Building a filter validates the uniforms on this backend.
      final shader = program.fragmentShader();
      ui.ImageFilter.shader(shader);
      shader.dispose();
      _program = program;
      return true;
    } catch (error) {
      debugPrint('Refractive glass is unavailable: $error');
      return false;
    }
  }

  /// Forgets the loaded program, so a test can start clean.
  @visibleForTesting
  static void debugReset() {
    _program = null;
    _loading = null;
  }
}

/// The uniforms of one glass surface and the filter built from them.
///
/// Each surface owns one: a [ui.FragmentShader] holds a single set of
/// uniforms, so surfaces cannot share it.
class GlassLens {
  /// Creates a lens from the loaded program.
  GlassLens(ui.FragmentProgram program) : _shader = program.fragmentShader() {
    // The engine replaces this image with the backdrop but keeps its sampling
    // quality. The default is nearest neighbour, under which refracted edges
    // step from pixel to pixel as content scrolls.
    _shader.setImageSampler(0, _stand, filterQuality: ui.FilterQuality.low);
  }

  static final ui.Image _stand = _onePixel();

  static ui.Image _onePixel() {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xFF000000), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1, 1);
    picture.dispose();
    return image;
  }

  final ui.FragmentShader _shader;

  /// Floats after the engine's own `uSize`, in the shader's order.
  static const int uniformCount = 33;

  Float32List? _last;
  ui.ImageFilter? _filter;

  /// The filter for a surface placed at [origin] (physical pixels on screen)
  /// and drawn at [scale] physical pixels per logical one.
  ///
  /// With [lit] false the lens only bends the backdrop. Heavily blurred
  /// surfaces use that: they blur the lens' result, which would smear the
  /// rim, so tint and light are painted on top instead.
  ui.ImageFilter filter({
    required GlassGeometry geometry,
    required GlassMaterial material,
    required GlassTouch touch,
    required Offset origin,
    required double scale,
    required bool lit,
  }) {
    final values = pack(
      geometry: geometry,
      material: material,
      touch: touch,
      origin: origin,
      scale: scale,
      lit: lit,
    );
    final cached = _filter;
    if (cached != null && listEquals(_last, values)) return cached;
    for (var i = 0; i < values.length; i++) {
      _shader.setFloat(i + 2, values[i]);
    }
    _last = values;
    return _filter = ui.ImageFilter.shader(_shader);
  }

  /// The uniform values, in the order `liquid_glass.frag` declares them.
  @visibleForTesting
  static Float32List pack({
    required GlassGeometry geometry,
    required GlassMaterial material,
    required GlassTouch touch,
    required Offset origin,
    required double scale,
    required bool lit,
  }) {
    double x(double value) => value * scale + origin.dx;
    double y(double value) => value * scale + origin.dy;
    final light = material.light;
    final tint = material.tint;
    return Float32List.fromList(<double>[
      // uRect
      x(geometry.rect.left), y(geometry.rect.top),
      geometry.rect.width * scale, geometry.rect.height * scale,
      // uRadius
      geometry.radius * scale,
      // uCradle
      x(geometry.cradleCenter.dx), y(geometry.cradleCenter.dy),
      geometry.cradleRadius * scale, geometry.cradleSmoothing * scale,
      // uFade
      x(geometry.fadeX.zero), x(geometry.fadeX.one),
      y(geometry.fadeY.zero), y(geometry.fadeY.one),
      // uOptics
      geometry.fitBezel(material.bezel) * scale, material.refraction * scale,
      material.chroma, lit ? material.blur * scale : 0,
      // uTint
      tint.r, tint.g, tint.b, lit ? tint.a : 0,
      // uLight
      light.dx, light.dy, lit ? material.rim : 0, scale,
      // uTouch
      x(touch.position.dx), y(touch.position.dy),
      GlassTouch.radius * scale, lit ? touch.strength.clamp(0.0, 1.0) : 0,
      // uTone
      lit ? material.saturation : 1, lit ? material.shade : 0,
      lit ? material.rimSide : 0, lit ? material.haze : 0,
    ]);
  }

  /// Frees the shader.
  void dispose() {
    _filter = null;
    _shader.dispose();
  }
}
