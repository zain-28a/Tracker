import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Lets a finger take the page of [route] back.
///
/// * On Android the system reports its back gesture as it happens, from either
///   edge. The page always moves to the right.
/// * On iOS a swipe from the left edge does the same.
///
/// Only the page on top reacts, and only while it may be left: a `PopScope`
/// that says no keeps it still, and the system's back then asks as usual.
/// Whether the finger went far enough is for the system to say on Android; it
/// also gives its own tick there, so none is added.
class BackGestureArea extends StatefulWidget {
  /// Wraps [child], the page of [route].
  const BackGestureArea({super.key, required this.route, required this.child});

  /// The route the gesture moves.
  final PageRoute<dynamic> route;

  /// The page.
  final Widget child;

  /// How wide the strip is from which the page can be swiped away on iOS.
  static const double edgeWidth = 22;

  @override
  State<BackGestureArea> createState() => _BackGestureAreaState();
}

class _BackGestureAreaState extends State<BackGestureArea> with WidgetsBindingObserver {
  late final HorizontalDragGestureRecognizer _drag = HorizontalDragGestureRecognizer()
    ..onStart = _start
    ..onUpdate = _update
    ..onEnd = _end
    ..onCancel = handleCancelBackGesture;

  /// Whether a gesture is moving the page.
  bool _active = false;
  double _swiped = 0;

  bool get _canGoBack => widget.route.isCurrent && widget.route.popGestureEnabled;

  double get _width => context.size?.width ?? 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _drag.dispose();
    // Removed in the middle of a gesture: the navigator must not wait for it.
    if (_active) {
      final navigator = widget.route.navigator;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator?.mounted ?? false) navigator!.didStopUserGesture();
      });
    }
    super.dispose();
  }

  // Android's back gesture.

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent || _active || !_canGoBack) return false;
    _active = true;
    widget.route.handleStartBackGesture(progress: 1 - backEvent.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (_active) widget.route.handleUpdateBackGestureProgress(progress: 1 - backEvent.progress);
  }

  @override
  void handleCommitBackGesture() => _finish(goBack: true);

  @override
  void handleCancelBackGesture() => _finish(goBack: false);

  // The binding still calls after the page has gone; there is nothing left to
  // move then.
  void _finish({required bool goBack}) {
    if (!_active) return;
    _active = false;
    goBack ? widget.route.handleCommitBackGesture() : widget.route.handleCancelBackGesture();
  }

  // The edge swipe on iOS.

  void _start(DragStartDetails details) {
    if (_active || !_canGoBack) return;
    _active = true;
    _swiped = 0;
    widget.route.handleStartBackGesture(progress: 1);
  }

  void _update(DragUpdateDetails details) {
    if (!_active) return;
    _swiped = (_swiped + details.delta.dx / _width).clamp(0.0, 1.0);
    widget.route.handleUpdateBackGestureProgress(progress: 1 - _swiped);
  }

  void _end(DragEndDetails details) {
    if (!_active) return;
    // Where the page would drift to with the speed it has.
    final speed = details.velocity.pixelsPerSecond.dx / _width;
    _finish(goBack: _swiped + speed * 0.25 > 0.5);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: <Widget>[
      widget.child,
      if (defaultTargetPlatform == TargetPlatform.iOS)
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: BackGestureArea.edgeWidth + MediaQuery.paddingOf(context).left,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (event) {
              if (_canGoBack) _drag.addPointer(event);
            },
          ),
        ),
    ],
  );
}
