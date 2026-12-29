import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../glass_optics.dart';
import 'drop_shape.dart';

/// Loads the drop's shader once for the whole app.
abstract final class DropShader {
  static const String _asset = 'shaders/liquid_drop.frag';

  static ui.FragmentProgram? _program;
  static Future<bool>? _loading;
  static bool _upsideDown = false;

  /// The compiled program, or `null` until [load] has proved it works.
  static ui.FragmentProgram? get program => _program;

  /// Loads the shader and draws once with it. Completes with false, never an
  /// error, where that fails; a plain mark is shown there instead.
  static Future<bool> load() => _loading ??= _probe();

  static Future<bool> _probe() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(_asset);
      _upsideDown = !await _drawsUpright(program);
      _program = program;
      return true;
    } catch (error) {
      debugPrint('The liquid drop is unavailable: $error');
      return false;
    }
  }

  /// Some renderers hand an image that was drawn on the GPU to a shader upside
  /// down. Which ones has changed with the engine, so it is tried: a picture
  /// that is white above and black below goes through the shader once.
  static Future<bool> _drawsUpright(ui.FragmentProgram program) async {
    ui.Image draw(void Function(ui.Canvas) paint) {
      final recorder = ui.PictureRecorder();
      paint(ui.Canvas(recorder));
      final picture = recorder.endRecording();
      final image = picture.toImageSync(4, 4);
      picture.dispose();
      return image;
    }

    const all = Rect.fromLTWH(0, 0, 4, 4);
    final row = draw(
      (canvas) => canvas
        ..drawRect(all, Paint()..color = const Color(0xFF000000))
        ..drawRect(const Rect.fromLTWH(0, 0, 4, 2), Paint()..color = const Color(0xFFFFFFFF)),
    );
    final ink = DropInk(program);
    final seen = draw((canvas) => ink.paintRowOnly(canvas, all, row));
    final bytes = (await seen.toByteData())!;
    row.dispose();
    seen.dispose();
    ink.dispose();
    final above = bytes.getUint8(4 * 4 * 0 + 4), below = bytes.getUint8(4 * 4 * 3 + 4);
    if ((above - below).abs() < 100) throw StateError('nothing was drawn');
    return above > below;
  }

  /// Forgets the loaded program, so a test can start clean.
  @visibleForTesting
  static void debugReset() {
    _program = null;
    _loading = null;
  }
}

/// One drop's own set of uniforms, and the paint made from them.
class DropInk {
  /// Creates the paint from the loaded program.
  DropInk(ui.FragmentProgram program) : _shader = program.fragmentShader();

  final ui.FragmentShader _shader;

  /// Draws [row], an image of what lies under the drop that covers [imageRect],
  /// over the whole bar of [channel], with the drop of form [shape] on it.
  void paint(
    Canvas canvas, {
    required ui.Image row,
    required Rect imageRect,
    required double pixel,
    required DropChannel channel,
    required DropShape shape,
    required double energy,
  }) {
    final obstacle = channel.obstacle;
    final light = GlassMaterial.bottomBar.light;
    final thickness = channel.radius;
    _set(row, <double>[
      // uImage
      imageRect.left, imageRect.top, imageRect.width, imageRect.height,
      // uEnds
      shape.left, shape.leftRadius, shape.right, shape.rightRadius,
      // uPose
      shape.middle, shape.lean, channel.size.width, channel.size.height,
      // uWalls
      shape.bulge, obstacle?.center.dx ?? 0, obstacle?.center.dy ?? 0, obstacle?.reach ?? 0,
      // uOptics: at rest the bend stays at the very edge, clear of the label.
      ui.lerpDouble(thickness * 0.2, thickness * 0.48, energy)!,
      ui.lerpDouble(2.4, 6.5, energy)!,
      ui.lerpDouble(0.1, 0.16, energy)!,
      1 + 0.1 * energy,
      // uLight
      light.dx, light.dy, ui.lerpDouble(0.5, 0.72, energy)!, pixel,
      // uTone
      ui.lerpDouble(0.17, 0.13, energy)!, ui.lerpDouble(0.07, 0.05, energy)!,
      ui.lerpDouble(0.12, 0.2, energy)!, shape.softness,
      // uGlow
      obstacle?.light ?? 0, obstacle?.radius ?? 0, 0.3, DropShader._upsideDown ? 1 : 0,
    ]);
    canvas.drawRect(imageRect, Paint()..shader = _shader);
  }

  /// Draws only the image, with the drop far away.
  @visibleForTesting
  void paintRowOnly(Canvas canvas, Rect rect, ui.Image row) {
    _set(row, <double>[
      rect.left, rect.top, rect.width, rect.height, //
      -9000, 1, -8999, 1, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 1, 0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0,
    ]);
    canvas.drawRect(rect, Paint()..shader = _shader);
  }

  Float32List? _last;

  void _set(ui.Image row, List<double> values) {
    final packed = Float32List.fromList(values);
    if (!listEquals(packed, _last)) {
      for (var i = 0; i < packed.length; i++) {
        _shader.setFloat(i, packed[i]);
      }
      _last = packed;
    }
    _shader.setImageSampler(0, row, filterQuality: FilterQuality.low);
  }

  /// Frees the shader.
  void dispose() => _shader.dispose();
}
