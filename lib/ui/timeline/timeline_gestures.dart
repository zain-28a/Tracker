import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import 'engine/timeline_index.dart';
import 'engine/timeline_viewport.dart';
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
/// * A long press on an open task picks it up.
/// * The wheel pans; with Ctrl or Command it zooms about the pointer.
/// * Left and right move, up and down (or + and -) zoom, Shift with left or
///   right steps through the items, Home returns to now, Escape lets go.
class TimelineGestures extends StatelessWidget {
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

  /// The part of the width one arrow key moves.
  static const double _step = 0.25;

  /// The zoom of one arrow key.
  static final double _zoomStep = math.log(1.7);

  void _select(BuildContext context, String? id) {
    if (id == controller.selectedId) return;
    if (id != null) FeedbackScope.of(context).play(FeedbackToken.selection);
    controller.select(id);
    onSelect?.call(id);
  }

  void _tap(BuildContext context, Offset at) {
    final target = scene.targetAt(at.dx, at.dy);
    if (target == null) return _select(context, null);
    if (target.ids.length == 1) return _select(context, target.ids.single);
    if (target.canPart) return _open(context, target);
    final onGroup = this.onGroup;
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

  void _pickUp(Offset at) {
    if (onReschedule == null) return;
    final target = scene.targetAt(at.dx, at.dy);
    if (target == null || target.ids.length != 1) return;
    final index = scene.index(nowMs());
    final point = index.points[target.ids.single];
    if (point == null || !point.isTask || point.isDone) return;
    final ms = index.overdue.contains(point.id) ? nowMs() : index.anchors[point.id]!;
    // Taken by its pendant or its branch, it comes to the finger.
    final itemX = camera.viewport.xOf(ms);
    final isNear = (itemX - at.dx).abs() < 28;
    drag.pickUp(point, index, itemX, at.dx, grabsOffset: isNear);
  }

  void _drop() {
    final id = drag.value?.id;
    final start = drag.drop();
    if (id != null && start != null) onReschedule?.call(id, start);
  }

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
        } else if (controller.selectedId != null) {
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
    autofocus: autofocus,
    onKeyEvent: (_, event) => _onKey(context, event),
    child: Listener(
      onPointerSignal: _onSignal,
      child: Semantics(
        container: true,
        label: semanticLabel,
        // The builder's context is inside the focus node above.
        child: Builder(builder: _buildDetector),
      ),
    ),
  );

  Widget _buildDetector(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTapUp: (details) {
      Focus.of(context).requestFocus();
      _tap(context, details.localPosition);
    },
    onScaleStart: (details) => camera.hold(details.localFocalPoint.dx),
    onScaleUpdate: (details) => camera.follow(details.localFocalPoint.dx, details.scale),
    onScaleEnd: (details) => camera.release(details.velocity.pixelsPerSecond.dx),
    onLongPressStart: (details) => _pickUp(details.localPosition),
    onLongPressMoveUpdate: (details) => drag.moveTo(details.localPosition.dx),
    onLongPressEnd: (_) => _drop(),
    onLongPressCancel: drag.cancel,
    child: child,
  );
}
