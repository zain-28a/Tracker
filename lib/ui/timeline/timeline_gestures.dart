import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import 'engine/drag_snap.dart';
import 'engine/timeline_index.dart';

import 'engine/timeline_viewport.dart';
import 'scene/frame_context.dart';
import 'scene/timeline_frame.dart';
import 'scene/timeline_scene.dart';
import 'timeline_camera.dart';
import 'timeline_controller.dart';
import 'timeline_drag.dart';
import 'timeline_items.dart';

/// Fingers, wheel and keys for the timeline.
///
/// * One finger pans with momentum, two zoom about the point between them.
/// * A tap selects an item, opens a group, or lets go of the selection.
/// * A long press picks up what can be moved; on empty time it points there.
/// * The ends of the selected item can be dragged.
/// * The wheel pans; with Ctrl or Command it zooms about the pointer.
/// * Left and right move, up and down (or + and -) zoom, Shift with left or
///   right steps through the items, Home returns to now, Escape lets go.
class TimelineGestures extends StatefulWidget {
  /// Wraps [child], the picture.
  const TimelineGestures({
    super.key,
    required this.camera,
    required this.drag,
    required this.scene,
    required this.controller,
    required this.nowMs,
    required this.threadY,
    required this.semanticLabel,
    required this.child,
    this.onSelect,
    this.onGroup,
    this.onReschedule,
    this.onStretch,
    this.opens = false,
    this.autofocus = false,
  });

  /// Moves the view.
  final TimelineCamera camera;

  /// Moves a task.
  final TimelineDragController drag;

  /// Knows what is where.
  final TimelineScene scene;

  /// Holds the selection.
  final TimelineController controller;

  /// The present.
  final double Function() nowMs;

  /// The height of the thread.
  final double Function() threadY;

  /// What a screen reader calls the picture.
  final String semanticLabel;

  /// The picture.
  final Widget child;

  /// See `TimelineView.onSelect`.
  final ValueChanged<String?>? onSelect;

  /// See `TimelineView.onGroup`.
  final ValueChanged<List<String>>? onGroup;

  /// See `TimelineView.onReschedule`.
  final void Function(String id, DateTime start)? onReschedule;

  /// Whether to take the keyboard when first shown.
  final bool autofocus;

  /// See `TimelineView.onStretch`.
  final void Function(String id, DateTime start, DateTime end)? onStretch;

  /// See `TimelineView.opens`.
  final bool opens;

  @override
  State<TimelineGestures> createState() => _TimelineGesturesState();
}

class _TimelineGesturesState extends State<TimelineGestures> {
  TimelineCamera get camera => widget.camera;
  TimelineDragController get drag => widget.drag;
  TimelineScene get scene => widget.scene;
  TimelineController get controller => widget.controller;
  double nowMs() => widget.nowMs();

  /// Where the last finger came down: a drag is recognised a little later.
  Offset _down = Offset.zero;

  /// What a long press is doing.
  bool _isPointing = false;

  /// The part of the width one arrow key moves.
  static const double _step = 0.25;

  /// The zoom of one arrow key.
  static final double _zoomStep = math.log(1.7);

  void _select(BuildContext context, String? id) {
    if (id == controller.selectedId && controller.opening == null) return;
    if (id != null) FeedbackScope.of(context).play(FeedbackToken.selection);
    controller.select(id);
    widget.onSelect?.call(id);
  }

  void _tap(BuildContext context, Offset at) {
    final target = scene.targetAt(at.dx, at.dy);
    if (target == null) {
      final isIdle = controller.selectedId == null && controller.opening == null;
      return isIdle && widget.opens ? _pointAt(at.dx) : _select(context, null);
    }
    if (target.ids.length == 1) return _select(context, target.ids.single);
    if (target.canPart) return _open(context, target);
    final onGroup = widget.onGroup;
    if (onGroup == null) return _select(context, target.ids.first);
    FeedbackScope.of(context).play(FeedbackToken.selection);
    onGroup(target.ids);
  }

  /// Flies into a group until it comes apart.
  void _open(BuildContext context, TimelineTarget target) {
    FeedbackScope.of(context).play(FeedbackToken.selection);
    final index = scene.index(nowMs());
    var first = double.infinity;
    var last = double.negativeInfinity;
    for (final id in target.ids) {
      final ms = index.anchors[id]!;
      first = math.min(first, ms);
      last = math.max(last, index.overdue.contains(id) ? nowMs() : ms);
    }
    final width = camera.viewport.width;
    final log = math.log(width * 0.5 / math.max(last - first, 1) * kMsPerDay);
    camera.flyTo(
      TimelineViewport(
        centerMs: (first + last) / 2,
        logScale: math.max(log, camera.viewport.logScale + _zoomStep),
        width: width,
      ),
    );
  }

  /// Points at the empty moment under [x], rounded as a drag would be.
  void _pointAt(double x, {FeedbackToken feedback = FeedbackToken.selection}) {
    final viewport = camera.viewport;
    final step = DragSnap.stepMinutes(viewport.pxPerDay);
    final at = DragSnap(scene.index(nowMs()).logicalDay).snap(
      viewport.msAt(x),
      original: DateTime.fromMillisecondsSinceEpoch(viewport.msAt(x).round()),
      pxPerDay: viewport.pxPerDay,
    );
    final opening = TimelineOpening(at, dateOnly: step == null);
    if (opening == controller.opening) return;
    FeedbackScope.of(context).play(feedback);
    controller.open(opening);
  }

  void _press(Offset at) {
    _isPointing = false;
    final target = scene.targetAt(at.dx, at.dy);
    if (target == null) {
      if (!widget.opens) return;
      _isPointing = true;
      return _pointAt(at.dx, feedback: FeedbackToken.longPress);
    }
    if (widget.onReschedule == null || target.ids.length != 1) return;
    final index = scene.index(nowMs());
    final id = target.ids.single;
    final point = index.points[id];
    final span = index.spansById[id];
    final double ms;
    final TimelineHeld held;
    if (point != null && point.isMovable) {
      ms = index.overdue.contains(id) ? nowMs() : index.anchors[id]!;
      held = TimelineHeld.point(point);
    } else if (span != null && span.bounds != null) {
      ms = msOf(span.start);
      held = TimelineHeld.span(span, DateTime.fromMillisecondsSinceEpoch(nowMs().round()));
    } else {
      return;
    }
    // Taken by its name or its branch it comes to the finger; taken anywhere
    // on its length it stays under it.
    final itemX = camera.viewport.xOf(ms);
    final endMs = held.end == null || held.allDay ? ms : ms + msOf(held.end!) - msOf(held.start);
    final isOnIt = at.dx > itemX - 28 && at.dx < camera.viewport.xOf(endMs) + 28;
    final isNear = isOnIt && (at.dy - widget.threadY()).abs() < 40;
    drag.pickUp(held, index.logicalDay, itemX, at.dx, grabsOffset: isNear);
  }

  void _pressMoved(Offset at) =>
      _isPointing ? _pointAt(at.dx, feedback: FeedbackToken.dragSnap) : drag.moveTo(at.dx);

  void _drop() {
    _isPointing = false;
    final id = drag.value?.id;
    final wasHeld = drag.isHeld;
    final dropped = drag.drop();
    if (id == null || !wasHeld) return;
    if (dropped == null) {
      // Held and let go on the spot: that means this one.
      if (controller.selectedId == id) return;
      controller.select(id);
      return widget.onSelect?.call(id);
    }
    if (dropped.grip == TimelineGrip.whole) {
      widget.onReschedule?.call(id, dropped.start);
    } else {
      widget.onStretch?.call(id, dropped.start, dropped.end!);
    }
  }

  void _scaleStart(ScaleStartDetails details) {
    final grip = details.pointerCount > 1 || widget.onStretch == null
        ? null
        : scene.gripAt(_down.dx, _down.dy, widget.threadY());
    if (grip != null) {
      final (id, part, x) = grip;
      final index = scene.index(nowMs());
      final point = index.points[id];
      final span = index.spansById[id];
      if (point != null || span != null) {
        final now = DateTime.fromMillisecondsSinceEpoch(nowMs().round());
        drag.pickUp(
          point != null ? TimelineHeld.point(point) : TimelineHeld.span(span!, now),
          index.logicalDay,
          x,
          _down.dx,
          grip: part,
        );
        return drag.moveTo(details.localFocalPoint.dx);
      }
    }
    camera.hold(details.localFocalPoint.dx);
  }

  void _scaleUpdate(ScaleUpdateDetails details) => drag.isHeld
      ? drag.moveTo(details.localFocalPoint.dx)
      : camera.follow(details.localFocalPoint.dx, details.scale);

  void _scaleEnd(ScaleEndDetails details) =>
      drag.isHeld ? _drop() : camera.release(details.velocity.pixelsPerSecond.dx);

  void _onSignal(PointerSignalEvent event) {
    if (event is PointerScaleEvent) {
      GestureBinding.instance.pointerSignalResolver.register(
        event,
        (_) => camera.zoomAbout(event.localPosition.dx, math.log(event.scale)),
      );
    } else if (event is PointerScrollEvent) {
      GestureBinding.instance.pointerSignalResolver.register(event, (_) {
        final keys = HardwareKeyboard.instance;
        final delta = event.scrollDelta;
        if (keys.isControlPressed || keys.isMetaPressed) {
          // 100 pixels of wheel, one notch on most mice, is a fifth.
          camera.zoomAbout(event.localPosition.dx, -delta.dy.clamp(-240.0, 240.0) * 0.0022);
        } else {
          camera.panBy(-(delta.dx.abs() > delta.dy.abs() ? delta.dx : delta.dy));
        }
      });
    }
  }

  KeyEventResult _onKey(BuildContext context, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    void pan(double part) => camera.flyTo(camera.destination.panBy(-camera.viewport.width * part));
    void zoom(double by) =>
        camera.flyTo(camera.destination.zoomAbout(camera.viewport.width / 2, by));
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft when keys.isShiftPressed:
        _stepSelection(context, -1);
      case LogicalKeyboardKey.arrowRight when keys.isShiftPressed:
        _stepSelection(context, 1);
      case LogicalKeyboardKey.arrowLeft:
        pan(-_step);
      case LogicalKeyboardKey.arrowRight:
        pan(_step);
      case LogicalKeyboardKey.pageUp:
        pan(-0.9);
      case LogicalKeyboardKey.pageDown:
        pan(0.9);
      case LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.equal || LogicalKeyboardKey.add:
        zoom(_zoomStep);
      case LogicalKeyboardKey.numpadAdd:
        zoom(_zoomStep);
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.minus:
        zoom(-_zoomStep);
      case LogicalKeyboardKey.numpadSubtract:
        zoom(-_zoomStep);
      case LogicalKeyboardKey.home:
        controller.goToNow();
      case LogicalKeyboardKey.escape:
        if (drag.isHeld) {
          drag.cancel();
        } else if (controller.selectedId != null || controller.opening != null) {
          _select(context, null);
        } else {
          return KeyEventResult.ignored;
        }
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Selects the next task or appointment in time and brings it into view.
  void _stepSelection(BuildContext context, int direction) {
    final index = scene.index(nowMs());
    double placeOf(TimelinePoint p) =>
        index.overdue.contains(p.id) ? nowMs() : index.anchors[p.id]!;
    final points = [...index.points.values]
      ..sort((a, b) {
        final byTime = placeOf(a).compareTo(placeOf(b));
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    if (points.isEmpty) return;
    final current = points.indexWhere((p) => p.id == controller.selectedId);
    final next = current < 0
        ? lowerBound(points.length, (i) => placeOf(points[i]), camera.viewport.centerMs)
        : current + direction;
    final point = points[next.clamp(0, points.length - 1)];
    _select(context, point.id);
    final x = camera.destination.xOf(placeOf(point));
    if (x < 40 || x > camera.viewport.width - 120) {
      camera.flyTo(camera.destination.placing(placeOf(point), camera.viewport.width / 2));
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: widget.autofocus,
    onKeyEvent: (_, event) => _onKey(context, event),
    child: Listener(
      onPointerDown: (event) => _down = event.localPosition,
      onPointerSignal: _onSignal,
      child: Semantics(
        container: true,
        label: widget.semanticLabel,
        // The builder's context is inside the focus node above.
        child: Builder(builder: _buildDetector),
      ),
    ),
  );

  Widget _buildDetector(BuildContext context) {
    // Under everything here lies the row of the main screens, which a sideways
    // finger turns. On the thread that finger moves through time, so this has
    // to be sure of it first.
    final slop = MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: {
        _TimeDragRecognizer: GestureRecognizerFactoryWithHandlers<_TimeDragRecognizer>(
          _TimeDragRecognizer.new,
          (recognizer) => recognizer
            ..slop = slop
            ..onStart = _scaleStart
            ..onUpdate = _scaleUpdate
            ..onEnd = _scaleEnd,
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: (details) {
          Focus.of(context).requestFocus();
          _tap(context, details.localPosition);
        },
        onLongPressStart: (details) => _press(details.localPosition),
        onLongPressMoveUpdate: (details) => _pressMoved(details.localPosition),
        onLongPressEnd: (_) => _drop(),
        onLongPressCancel: drag.cancel,
        child: widget.child,
      ),
    );
  }
}

/// Pan and pinch in one, a little quicker to answer than anything beneath.
class _TimeDragRecognizer extends ScaleGestureRecognizer {
  /// The slop of the device.
  double slop = kTouchSlop;

  @override
  DeviceGestureSettings? get gestureSettings =>
      // A pan starts after twice the slop given here.
      DeviceGestureSettings(touchSlop: slop * 0.4);
}
