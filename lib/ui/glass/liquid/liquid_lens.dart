import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'drop_physics.dart';
import 'drop_shader.dart';
import 'drop_shape.dart';

/// A bubble of liquid glass that slides over a row of labels and shows them
/// through itself: bent, a little larger and with a trace of colour at its
/// edge (owner decision 57).
///
/// It is told only where it should be and how fast that place moves; how it
/// stretches, leans, overshoots and settles is its own ([DropPhysics]). While
/// it rests nothing runs.
///
/// ```dart
/// LiquidLens(
///   motion: pager,                      // notifies while the place moves
///   target: (size) => DropTarget(center: …, width: …, velocity: …),
///   held: held,                         // a finger is on it
///   child: row,                         // the labels, under the bubble
/// )
/// ```
///
/// Put it on a glass bar or slab; it is not a glass surface of its own and
/// reads no backdrop, only its [child]. That child is drawn into an image, so
/// it must not hold a [RepaintBoundary] (nor a plain [Flow], which adds them)
/// or a platform view. Where [isAvailable] is false show a plain mark instead.
class LiquidLens extends StatefulWidget {
  /// Creates the bubble over [child].
  const LiquidLens({
    super.key,
    required this.motion,
    required this.target,
    required this.child,
    this.held,
    this.inset = 6,
    this.obstacle,
  });

  /// Notifies whenever [target] would answer differently.
  final Listenable motion;

  /// Where the bubble should be on a bar of the given size.
  final DropTarget Function(Size size) target;

  /// Whether a finger is on it: it swells.
  final ValueListenable<bool>? held;

  /// The space over and under the bubble at rest.
  final double inset;

  /// What it has to flow round on a bar of the given size.
  final DropObstacle Function(Size size)? obstacle;

  /// The row under it.
  final Widget child;

  /// Whether the shader is loaded, so that the bubble can be drawn.
  static bool get isAvailable => DropShader.program != null;

  /// Loads the shader. Await it during start-up.
  static Future<bool> load() => DropShader.load();

  @override
  State<LiquidLens> createState() => _LiquidLensState();
}

class _LiquidLensState extends State<LiquidLens> with SingleTickerProviderStateMixin {
  final DropPhysics _drop = DropPhysics();
  final _Frame _frame = _Frame();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  Size? _size;

  @override
  void initState() {
    super.initState();
    _listen(widget);
  }

  @override
  void didUpdateWidget(LiquidLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.motion != widget.motion || oldWidget.held != widget.held) {
      _unlisten(oldWidget);
      _listen(widget);
    }
    _wake();
  }

  @override
  void dispose() {
    _unlisten(widget);
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _listen(LiquidLens lens) {
    lens.motion.addListener(_wake);
    lens.held?.addListener(_wake);
  }

  void _unlisten(LiquidLens lens) {
    lens.motion.removeListener(_wake);
    lens.held?.removeListener(_wake);
  }

  void _wake() {
    if (_ticker.isActive || _size == null) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final size = _size;
    if (size == null) return;
    // The first tick only starts the clock; one frame stands for it.
    final seconds = _last == Duration.zero
        ? 1 / 60
        : (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed == Duration.zero ? const Duration(microseconds: 1) : elapsed;
    _drop.advance(seconds, widget.target(size), held: widget.held?.value ?? false);
    if (_drop.isResting) _ticker.stop();
    _frame.show();
  }

  /// A bar of another size is another place: the bubble is there at once.
  void _resized(Size size) {
    if (_size == size) return;
    _size = size;
    if (!size.isEmpty) _drop.jumpTo(widget.target(size));
  }

  @override
  Widget build(BuildContext context) => _LensBody(
    drop: _drop,
    frame: _frame,
    inset: widget.inset,
    obstacle: widget.obstacle,
    pixelRatio: MediaQuery.devicePixelRatioOf(context),
    onSize: _resized,
    child: widget.child,
  );
}

class _Frame extends ChangeNotifier {
  void show() => notifyListeners();
}

class _LensBody extends SingleChildRenderObjectWidget {
  const _LensBody({
    required this.drop,
    required this.frame,
    required this.inset,
    required this.obstacle,
    required this.pixelRatio,
    required this.onSize,
    required super.child,
  });

  final DropPhysics drop;
  final Listenable frame;
  final double inset;
  final DropObstacle Function(Size size)? obstacle;
  final double pixelRatio;
  final ValueChanged<Size> onSize;

  @override
  RenderLiquidLens createRenderObject(BuildContext context) => RenderLiquidLens(
    drop: drop,
    frame: frame,
    inset: inset,
    obstacle: obstacle,
    pixelRatio: pixelRatio,
    onSize: onSize,
  );

  @override
  void updateRenderObject(BuildContext context, RenderLiquidLens renderObject) {
    renderObject
      ..inset = inset
      ..obstacle = obstacle
      ..pixelRatio = pixelRatio;
  }
}

/// Draws the child into an image, and the image with the bubble on it.
class RenderLiquidLens extends RenderProxyBox {
  /// Creates the render object.
  RenderLiquidLens({
    required this.drop,
    required this.frame,
    required this._inset,
    required this._obstacle,
    required this._pixelRatio,
    required this.onSize,
  });

  /// The bubble's present state.
  final DropPhysics drop;

  /// Notifies when [drop] has moved.
  final Listenable frame;

  /// Called during layout with the size of the bar.
  final ValueChanged<Size> onSize;

  double _inset;

  /// The space over and under the bubble at rest.
  set inset(double value) {
    if (_inset == value) return;
    _inset = value;
    markNeedsPaint();
  }

  DropObstacle Function(Size size)? _obstacle;

  /// What the bubble flows round.
  set obstacle(DropObstacle Function(Size size)? value) {
    if (_obstacle == value) return;
    _obstacle = value;
    markNeedsPaint();
  }

  double _pixelRatio;

  /// Physical pixels per logical one.
  set pixelRatio(double value) {
    if (_pixelRatio == value) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  DropInk? _ink;

  /// The bubble and the labels that move with it repaint nothing around them.
  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    frame.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    frame.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _ink?.dispose();
    super.dispose();
  }

  @override
  void performLayout() {
    super.performLayout();
    onSize(size);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final program = DropShader.program;
    if (program == null || size.isEmpty) return super.paint(context, offset);
    final frame = _alignedFrame();
    final row = _drawRow(frame);
    final channel = DropChannel(size: size, inset: _inset, obstacle: _obstacle?.call(size));
    final canvas = context.canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    (_ink ??= DropInk(program)).paint(
      canvas,
      row: row,
      imageRect: frame.topLeft & Size(row.width / _pixelRatio, row.height / _pixelRatio),
      pixel: 1 / _pixelRatio,
      channel: channel,
      shape: DropShape.of(drop, channel),
      energy: drop.energy,
    );
    canvas.restore();
    // The canvas keeps what it needs of it.
    row.dispose();
  }

  /// The bounds of the image, moved out to whole pixels of the screen: so each
  /// pixel of the image is one of the screen, and text on it stays sharp.
  Rect _alignedFrame() {
    final corner = localToGlobal(Offset.zero) * _pixelRatio;
    double before(double at) => at.isFinite ? (at - at.floorToDouble()) / _pixelRatio : 0;
    return Rect.fromLTRB(
      -before(corner.dx),
      -before(corner.dy),
      size.width + 1 / _pixelRatio,
      size.height + 1 / _pixelRatio,
    );
  }

  ui.Image _drawRow(Rect frame) {
    final layer = OffsetLayer();
    final context = PaintingContext(layer, frame);
    super.paint(context, Offset.zero);
    // Ends the recording that is still open.
    // ignore: invalid_use_of_protected_member
    context.stopRecordingIfNeeded();
    final image = layer.toImageSync(frame, pixelRatio: _pixelRatio);
    layer.dispose();
    return image;
  }
}
