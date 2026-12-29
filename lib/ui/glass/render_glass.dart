import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../core/settings/app_settings.dart';
import 'glass_geometry.dart';
import 'glass_optics.dart';
import 'glass_painter.dart';
import 'glass_shader.dart';

/// Counts the surfaces that are filtering a backdrop right now, so the
/// governor only judges frames that glass had a part in.
abstract final class GlassActivity {
  static int _filtering = 0;

  /// Whether any surface on screen filters its backdrop.
  static bool get isFiltering => _filtering > 0;
}

/// The body of a glass surface: everything but its child.
///
/// One render object draws all three tiers from the same [GlassGeometry].
/// It absorbs touches that land on the glass and lets those in the cradle, or
/// outside a corner, through.
class RenderGlass extends RenderBox {
  /// Creates the body.
  RenderGlass({
    required this._quality,
    required this._shape,
    required this._material,
    required this._lamp,
    required this._touch,
    required this._contentUnderneath,
    required this._shadow,
    this._presence,
  });

  /// The most blur (sigma, logical pixels) the shader's own nine taps can give
  /// without showing them. More than this is a second filter after the lens.
  static const double _maxShaderBlur = 1;

  GlassQuality _quality;

  /// The tier to draw.
  set quality(GlassQuality value) {
    if (_quality == value) return;
    _quality = value;
    _changed();
  }

  GlassShape _shape;

  /// The outline.
  set shape(GlassShape value) {
    if (_shape == value) return;
    _shape = value;
    _dropPainter();
    _changed();
  }

  GlassMaterial _material;

  /// The material.
  set material(GlassMaterial value) {
    if (_material == value) return;
    _material = value;
    _dropPainter();
    _changed();
  }

  GlassLamp? _lamp;

  /// The lamp shining on the surface.
  set lamp(GlassLamp? value) {
    if (_lamp == value) return;
    _lamp = value;
    _dropPainter();
    markNeedsPaint();
  }

  GlassTouch _touch;

  /// The touch light.
  set touch(GlassTouch value) {
    if (_touch == value) return;
    _touch = value;
    markNeedsPaint();
  }

  bool _contentUnderneath;

  /// Whether anything but plain black lies under the glass.
  set contentUnderneath(bool value) {
    if (_contentUnderneath == value) return;
    _contentUnderneath = value;
    _changed();
  }

  bool _shadow;

  /// Whether the surface throws a shadow.
  set shadow(bool value) {
    if (_shadow == value) return;
    _shadow = value;
    markNeedsPaint();
  }

  ValueListenable<double>? _presence;

  /// How much of the surface is there, 0 to 1; whole without one.
  set presence(ValueListenable<double>? value) {
    if (_presence == value) return;
    if (attached) {
      _presence?.removeListener(_onPresence);
      value?.addListener(_onPresence);
    }
    _presence = value;
    _onPresence();
  }

  double get _shown => (_presence?.value ?? 1).clamp(0.0, 1.0);
  double _painted = 1;

  void _onPresence() {
    if (_shown != _painted) markNeedsPaint();
  }

  GlassPainter? _painter;
  GlassLens? _lens;
  bool _counted = false;
  final LayerHandle<ClipPathLayer> _clip = LayerHandle<ClipPathLayer>();
  final LayerHandle<GlassFilterLayer> _filter = LayerHandle<GlassFilterLayer>();

  /// The surface tint of the current tier.
  Color get _tint => _quality == GlassQuality.refractive ? _material.tint : _material.frostedTint;

  /// Whether the backdrop is filtered: not on the solid tier, not over plain
  /// black, and not under a tint that hides it anyway.
  bool get isFiltering => _quality != GlassQuality.solid && _contentUnderneath && _tint.a < 0.995;

  void _changed() {
    _syncActivity();
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  void _syncActivity() {
    final counts = attached && isFiltering;
    if (counts == _counted) return;
    _counted = counts;
    GlassActivity._filtering += counts ? 1 : -1;
  }

  void _dropPainter() {
    _painter?.dispose();
    _painter = null;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _presence?.addListener(_onPresence);
    _onPresence();
    _syncActivity();
  }

  @override
  void detach() {
    _presence?.removeListener(_onPresence);
    super.detach();
    _syncActivity();
  }

  @override
  void dispose() {
    _dropPainter();
    _clip.layer = null;
    _filter.layer = null;
    _lens?.dispose();
    super.dispose();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performResize() {
    super.performResize();
    _dropPainter();
  }

  @override
  bool get alwaysNeedsCompositing => isFiltering;

  @override
  bool hitTestSelf(Offset position) => _shape.resolve(size).contains(position);

  @override
  void paint(PaintingContext context, Offset offset) {
    final shown = _painted = _shown;
    if (size.isEmpty || shown == 0) {
      _clip.layer = null;
      _filter.layer = null;
      return;
    }
    final painter = _painter ??= GlassPainter(
      geometry: _shape.resolve(size),
      material: _material,
      lamp: _lamp,
    );
    if (_shadow) _at(context.canvas, offset, painter.paintShadow);

    if (!isFiltering) {
      _clip.layer = null;
      _filter.layer = null;
      _at(context.canvas, offset, _paintUnfiltered);
      return;
    }

    final program = _quality == GlassQuality.refractive ? GlassShader.program : null;
    if (program != null) {
      _lens ??= GlassLens(program);
    } else {
      _lens?.dispose();
      _lens = null;
    }
    // The shader antialiases its own edge, so its clip stays clear of it.
    final lit = _isLitByShader;
    final clip = lit ? painter.geometry.inflate(1).path() : painter.path;
    _clip.layer = context.pushClipPath(true, offset, (Offset.zero & size).inflate(1), clip, (
      context,
      offset,
    ) {
      final layer = _filter.layer ??= GlassFilterLayer();
      layer
        ..source = this
        ..origin = offset;
      context.pushLayer(
        layer,
        (context, offset) => _at(context.canvas, offset, _paintOverBackdrop),
        offset,
        childPaintBounds: offset & size,
      );
    }, oldLayer: _clip.layer);
  }

  /// Whether the shader draws tint and light itself. It does unless a second
  /// blur has to run after it.
  bool get _isLitByShader => _lens != null && _material.blur <= _maxShaderBlur;

  void _at(Canvas canvas, Offset offset, void Function(Canvas) paint) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    _fade(canvas, paint);
    canvas.restore();
  }

  /// Runs [paint] at the strength of the surface's presence. Only paint goes
  /// into this layer, never the backdrop, so nothing stops being filtered.
  void _fade(Canvas canvas, void Function(Canvas) paint) {
    if (_painted == 1) return paint(canvas);
    canvas.saveLayer(
      (Offset.zero & size).inflate(GlassPainter.shadowReach),
      Paint()..color = Color.fromRGBO(0, 0, 0, _painted),
    );
    paint(canvas);
    canvas.restore();
  }

  /// The whole surface without a backdrop: the solid tier, or any tier over
  /// plain black.
  void _paintUnfiltered(Canvas canvas) {
    final painter = _painter!;
    if (_quality == GlassQuality.solid) {
      painter.paintSolidFace(canvas);
    } else {
      _material.clearWhenIdle
          ? painter.paintTint(canvas, _tint)
          : painter.paintIdleFace(canvas, _tint);
    }
    _paintLight(canvas);
  }

  void _paintLight(Canvas canvas) => _painter!
    ..paintBezelLight(canvas)
    ..paintLamp(canvas)
    ..paintTouch(canvas, _touch);

  /// What is drawn over the filtered backdrop.
  void _paintOverBackdrop(Canvas canvas) {
    final painter = _painter!;
    if (_isLitByShader) {
      // A backdrop layer with nothing in it may be dropped by the engine;
      // this fill is too faint to see and gives it the bounds of the glass.
      painter
        ..paintTint(canvas, const Color(0x01000000))
        ..paintLamp(canvas);
      return;
    }
    painter.paintTint(canvas, _tint);
    _paintLight(canvas);
  }

  /// The backdrop filter for the surface at [origin], [scale] physical pixels
  /// per logical one.
  ///
  /// While the surface is partly present its filtered backdrop is made partly
  /// transparent and lies over the untouched one: a cross-fade from the bare
  /// screen to the glass, with the blur and the bend at their final strength.
  ui.ImageFilter _backdropFilter(Offset origin, double scale) {
    final whole = _wholeFilter(origin, scale);
    if (_painted == 1) return whole;
    return ui.ImageFilter.compose(
      outer: ui.ColorFilter.matrix(<double>[
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, _painted, 0, //
      ]),
      inner: whole,
    );
  }

  ui.ImageFilter _wholeFilter(Offset origin, double scale) {
    final lens = _lens;
    if (lens == null) return _soften(_material.frostedBlur);
    final lit = _isLitByShader;
    final bent = lens.filter(
      geometry: _painter!.geometry,
      material: _material,
      touch: _touch,
      origin: origin,
      scale: scale,
      lit: lit,
    );
    // The lens works on the sharp backdrop and the blur softens its result:
    // the other way round it would stretch the blur's coarse image.
    return lit ? bent : ui.ImageFilter.compose(outer: _soften(_material.blur), inner: bent);
  }

  ui.ImageFilter _soften(double sigma) => ui.ImageFilter.compose(
    outer: ui.ColorFilter.matrix(saturationMatrix(_material.saturation)),
    inner: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: ui.TileMode.mirror),
  );

  /// A colour matrix that scales saturation by [s].
  static List<double> saturationMatrix(double s) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final ir = (1 - s) * r, ig = (1 - s) * g, ib = (1 - s) * b;
    return <double>[
      ir + s, ig, ib, 0, 0, //
      ir, ig + s, ib, 0, 0, //
      ir, ig, ib + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }
}

/// The backdrop layer of a glass surface.
///
/// The shader works in screen pixels, so it has to know where the glass is on
/// screen. That is worked out here, each time the scene is built, from the
/// layers above: a bar that slides or a sheet that is dragged moves by
/// changing a transform, without repainting, and its refraction still lands
/// exactly in the same frame.
class GlassFilterLayer extends ContainerLayer {
  /// The surface this layer belongs to.
  late RenderGlass source;

  /// The top left corner of the surface in this layer's coordinates.
  late Offset origin;

  /// The transform above may change without this layer being touched.
  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final placement = _placement();
    if (placement == null) {
      // Inside a fade or a snapshot there is no backdrop to read. Stand in
      // the unfiltered face, which fades like any other surface.
      engineLayer = null;
      builder.addPicture(
        origin,
        _record((canvas) => source._fade(canvas, source._paintUnfiltered)),
      );
      return;
    }
    engineLayer = builder.pushBackdropFilter(
      source._backdropFilter(placement.origin, placement.scale),
      oldLayer: engineLayer as ui.BackdropFilterEngineLayer?,
    );
    addChildrenToScene(builder);
    builder.pop();
  }

  static ui.Picture _record(void Function(Canvas) paint) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    return recorder.endRecording();
  }

  /// Where the surface is on screen, in physical pixels, or `null` when it is
  /// drawn into an offscreen image instead of onto the screen.
  ({Offset origin, double scale})? _placement() {
    final chain = <ContainerLayer>[this];
    for (var layer = parent; layer != null; layer = layer.parent) {
      if (_isOffscreen(layer)) return null;
      chain.add(layer);
    }
    // The render view's own layer carries the device pixel ratio.
    if (chain.last is! TransformLayer) return null;
    final matrix = Matrix4.identity();
    for (var i = chain.length - 1; i > 0; i--) {
      chain[i].applyTransform(chain[i - 1], matrix);
    }
    final m = matrix.storage;
    return (
      origin: MatrixUtils.transformPoint(matrix, origin),
      scale: math.sqrt(m[0] * m[0] + m[1] * m[1]),
    );
  }

  static bool _isOffscreen(ContainerLayer layer) =>
      (layer is OpacityLayer && (layer.alpha ?? 255) < 255) ||
      layer is ShaderMaskLayer ||
      layer is ColorFilterLayer ||
      layer is ImageFilterLayer ||
      layer is BackdropFilterLayer ||
      layer is GlassFilterLayer;
}
