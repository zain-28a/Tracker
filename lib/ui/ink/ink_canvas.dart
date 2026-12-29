import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/motion_policy.dart';
import 'ink_controller.dart';
import 'ink_document.dart';
import 'ink_input.dart';
import 'ink_painters.dart';
import 'ink_recognizer.dart';
import 'ink_style.dart';
import 'ink_tile_cache.dart';
import 'ink_view_motion.dart';

/// The drawing surface: shows the document of an [InkController] and lets the
/// user draw on it.
///
/// It fills the space it is given, so the parent must bound its size; the
/// page's width fits the canvas at zoom 1. It has no toolbar: build one on
/// the controller. Inside a scrolling list it takes the pointers it draws
/// with or moves the page by, and leaves the rest to the list.
///
/// ```dart
/// SizedBox(
///   height: 420,
///   child: InkCanvas(controller: ink, semanticLabel: strings.drawingArea),
/// )
/// ```
class InkCanvas extends StatefulWidget {
  /// Creates a canvas for [controller].
  const InkCanvas({
    super.key,
    required this.controller,
    required this.semanticLabel,
    this.enabled = true,
    this.maxPictureBytes = 64 << 20,
    this.tone = InkTone.dark,
    this.paintsPage = true,
    this.standIn,
    this.onScrollAround,
  });

  /// The drawing and its tools. Owned, and disposed, by the caller.
  final InkController controller;

  /// What a screen reader calls the canvas, in the user's language.
  final String semanticLabel;

  /// Whether pointers do anything. When false the page only shows.
  final bool enabled;

  /// The bound on the memory of pictures of finished strokes.
  final int maxPictureBytes;

  /// The paper the ink stands on.
  final InkTone tone;

  /// Whether the canvas draws its page and what is printed on it. When false
  /// it is transparent, for a drawing on a sheet that its surroundings paint.
  final bool paintsPage;

  /// A picture of the whole page as it is now, shown for the moments it takes
  /// to draw a very full page for the first time.
  final ui.Image? standIn;

  /// Called with the movement of two fingers that move the page while all of
  /// it is in view: they mean to scroll what is around the canvas.
  final ValueChanged<double>? onScrollAround;

  @override
  State<InkCanvas> createState() => _InkCanvasState();
}

class _InkCanvasState extends State<InkCanvas>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late InkInput _input;
  late InkViewMotion _motion;
  late InkTileCache _tiles;
  late Listenable _contentChanges;
  final _Pulse _morePictures = _Pulse();
  MotionPolicy _policy = MotionPolicy.full;

  // A trackpad gesture under way: where it began.
  Offset? _trackpadAt;
  bool _trackpadHolds = false;
  VelocityTracker _trackpadVelocity = VelocityTracker.withKind(PointerDeviceKind.trackpad);

  // This canvas's own way to glide; another canvas may have set its own.
  void Function(double zoom, Offset offset)? _glide;

  InkController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tiles = InkTileCache(maxBytes: widget.maxPictureBytes);
    _attach();
  }

  void _attach() {
    _motion = InkViewMotion(vsync: this, viewport: _controller.viewport);
    _controller.viewport.glide = _glide = (zoom, offset) =>
        _motion.animateTo(zoom, offset, _policy);
    _input = InkInput(
      _controller,
      onHold: _motion.stop,
      onRelease: (velocity) => _motion.release(velocity, _policy),
      onScrollAround: (delta) => widget.onScrollAround?.call(delta),
      scrollsAround: () => widget.onScrollAround != null,
    );
    _contentChanges = Listenable.merge(<Listenable>[
      _controller.document,
      _controller.viewport,
      _morePictures,
    ]);
  }

  /// Lets go of [controller] when this canvas stops acting on it. Listeners
  /// around the canvas may rebuild on what that changes, so it waits until
  /// the frame being built is done.
  void _letGo(InkController controller) {
    _input.reset();
    _motion.stop();
    _trackpadAt = null;
    _trackpadHolds = false;
    if (!controller.isInteracting && !controller.viewport.isMoving) return;
    SchedulerBinding.instance.addPostFrameCallback((_) => controller.release());
  }

  void _detach(InkController controller) {
    _letGo(controller);
    if (identical(controller.viewport.glide, _glide)) controller.viewport.glide = null;
    _motion.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = MotionPolicy.of(context);
  }

  @override
  void didUpdateWidget(InkCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maxPictureBytes != widget.maxPictureBytes) {
      _tiles.clear();
      _tiles = InkTileCache(maxBytes: widget.maxPictureBytes);
    }
    if (oldWidget.controller != widget.controller) {
      _detach(oldWidget.controller);
      _attach();
    } else if (oldWidget.enabled && !widget.enabled) {
      _letGo(_controller);
    }
  }

  @override
  void didHaveMemoryPressure() => _tiles.clear();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system may take the graphics memory of an app in the background,
    // and pictures made then would come back blank.
    if (state == AppLifecycleState.hidden) _tiles.clearPictures();
    if (state == AppLifecycleState.resumed) {
      _tiles.clearPictures();
      _morePictures.beat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detach(_controller);
    _tiles.clear();
    _morePictures.dispose();
    super.dispose();
  }

  void _requestPictures() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _morePictures.beat();
    });
  }

  // Wheel and trackpad.

  void _handleSignal(PointerSignalEvent event) {
    final viewport = _controller.viewport;
    if (_controller.isInteracting) return;
    if (event is PointerScaleEvent) {
      _claimSignal(event, () => viewport.zoomBy(event.scale, event.localPosition));
      return;
    }
    if (event is! PointerScrollEvent) return;
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed) {
      // One notch of a wheel, about 100 pixels, zooms by a fifth.
      final factor = 1 - (event.scrollDelta.dy / 500).clamp(-0.5, 0.5);
      _claimSignal(event, () => viewport.zoomBy(factor, event.localPosition));
      return;
    }
    final delta = keys.isShiftPressed && event.scrollDelta.dx == 0
        ? Offset(event.scrollDelta.dy, 0)
        : event.scrollDelta;
    // At the page's edge the wheel goes on to scroll what is around it.
    final range = viewport.offsetRange(viewport.scale);
    final next = Offset(
      (viewport.offset.dx - delta.dx).clamp(range.minimum.dx, range.maximum.dx),
      (viewport.offset.dy - delta.dy).clamp(range.minimum.dy, range.maximum.dy),
    );
    if ((next - viewport.offset).distance < 0.5) return;
    _claimSignal(event, () => viewport.panBy(-delta));
  }

  void _claimSignal(PointerSignalEvent event, VoidCallback act) {
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _motion.stop();
      _controller.viewport.isMoving = false;
      act();
    });
  }

  void _handleTrackpadStart(PointerPanZoomStartEvent event) {
    if (_controller.isInteracting) return;
    _trackpadAt = event.localPosition;
    _trackpadHolds = false;
    _trackpadVelocity = VelocityTracker.withKind(PointerDeviceKind.trackpad);
  }

  void _handleTrackpadUpdate(PointerPanZoomUpdateEvent event) {
    final start = _trackpadAt;
    if (start == null) return;
    if (!_trackpadHolds) {
      // With the whole page in view a scroll is meant for the surroundings.
      final pinches = (event.scale - 1).abs() > InkArenaRecognizer.pinchThreshold;
      if (!_controller.viewport.canPan && !pinches) return;
      _trackpadHolds = true;
      _motion.stop();
      _controller.viewport.beginGesture(start);
    }
    _trackpadVelocity.addPosition(event.timeStamp, event.localPan);
    _controller.viewport.updateGesture(start + event.localPan, magnification: event.scale);
  }

  void _handleTrackpadEnd(PointerPanZoomEndEvent event) {
    _trackpadAt = null;
    if (!_trackpadHolds) return;
    _trackpadHolds = false;
    _motion.release(_trackpadVelocity.getVelocity().pixelsPerSecond, _policy);
  }

  /// The surroundings won a pointer: a finger, or a trackpad scroll.
  void _handleLost(int pointer) {
    _trackpadAt = null;
    if (_trackpadHolds) {
      _trackpadHolds = false;
      _motion.release(Offset.zero, _policy);
    }
    _input.abandon(pointer);
  }

  bool _claims(int pointer) =>
      _input.claims(pointer) || (_trackpadAt != null && _controller.viewport.canPan);

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final viewport = _controller.viewport;
    final layers = LayoutBuilder(
      builder: (context, constraints) {
        assert(constraints.hasBoundedWidth && constraints.hasBoundedHeight);
        viewport.layout(constraints.biggest);
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (widget.paintsPage)
              RepaintBoundary(
                child: ValueListenableBuilder<InkDocument>(
                  valueListenable: _controller.document,
                  builder: (context, document, _) => CustomPaint(
                    painter: InkPagePainter(
                      document: document,
                      viewport: viewport,
                      devicePixelRatio: devicePixelRatio,
                    ),
                  ),
                ),
              ),
            RepaintBoundary(
              child: CustomPaint(
                painter: InkFinishedPainter(
                  document: () => _controller.document.value,
                  viewport: viewport,
                  tiles: _tiles,
                  devicePixelRatio: devicePixelRatio,
                  onIncomplete: _requestPictures,
                  erasedArea: _controller.takeErasedArea,
                  tone: widget.tone,
                  standIn: widget.standIn,
                  changes: _contentChanges,
                ),
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                painter: InkLivePainter(
                  live: _controller.live,
                  viewport: viewport,
                  devicePixelRatio: devicePixelRatio,
                  tone: widget.tone,
                ),
              ),
            ),
          ],
        );
      },
    );

    return Semantics(
      container: true,
      image: true,
      label: widget.semanticLabel,
      child: ClipRect(child: widget.enabled ? _interactive(layers) : layers),
    );
  }

  Widget _interactive(Widget child) => RawGestureDetector(
    excludeFromSemantics: true,
    behavior: HitTestBehavior.opaque,
    gestures: <Type, GestureRecognizerFactory>{
      InkArenaRecognizer: GestureRecognizerFactoryWithHandlers<InkArenaRecognizer>(
        () => InkArenaRecognizer(claims: _claims, onLost: _handleLost),
        (_) {},
      ),
    },
    // Inside the detector, so that the input has judged a pointer by the
    // time the recogniser asks about it.
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _input.down,
      onPointerMove: _input.move,
      onPointerUp: _input.up,
      onPointerCancel: _input.cancel,
      onPointerHover: _input.hover,
      onPointerSignal: _handleSignal,
      onPointerPanZoomStart: _handleTrackpadStart,
      onPointerPanZoomUpdate: _handleTrackpadUpdate,
      onPointerPanZoomEnd: _handleTrackpadEnd,
      child: MouseRegion(cursor: SystemMouseCursors.precise, child: child),
    ),
  );
}

/// Asks for one more frame.
class _Pulse extends ChangeNotifier {
  void beat() => notifyListeners();
}
