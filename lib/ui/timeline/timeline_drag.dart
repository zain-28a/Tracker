import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/time/logical_day.dart';
import 'engine/drag_snap.dart';
import 'engine/timeline_index.dart';
import 'scene/frame_context.dart';
import 'timeline_camera.dart';
import 'timeline_items.dart';

/// What the hand needs to know about an item it holds.
class TimelineHeld {
  /// Holds a task or an appointment.
  TimelineHeld.point(TimelinePoint point)
    : this._(point.id, point.start, point.end, allDay: point.allDay, point: point);

  /// Holds a logged range.
  TimelineHeld.span(TimelineSpan span, DateTime now)
    : this._(span.id, span.start, span.end ?? now, bounds: span.bounds);

  const TimelineHeld._(
    this.id,
    this.start,
    this.end, {
    this.allDay = false,
    this.point,
    this.bounds,
  });

  /// The item.
  final String id;

  /// Where it was when it was picked up.
  final DateTime start;

  /// Its end, or null when it takes no time.
  final DateTime? end;

  /// Whether it moves by whole days only.
  final bool allDay;

  /// The task or appointment, or null for a logged range.
  final TimelinePoint? point;

  /// How early and how late it may go.
  final (DateTime, DateTime)? bounds;
}

/// An item in the hand: picked up from the thread with a long press and moved
/// whole, or taken by one of its ends and stretched.
///
/// It lifts, jumps from step to step with a tick at each, pulls the view
/// along near the edges and reports where it was dropped.
class TimelineDragController extends ChangeNotifier {
  /// Creates a controller that is idle.
  TimelineDragController({
    required TickerProvider vsync,
    required this.camera,
    required this.feedback,
    required this.policy,
  }) {
    _lift = SpringController(vsync: vsync, spring: AppSprings.release)..addListener(_onLift);
    _slide = SpringController(
      vsync: vsync,
      spring: AppSprings.interactive,
      tolerance: const Tolerance(distance: 0.2, velocity: 2),
    )..addListener(notifyListeners);
    _edge = vsync.createTicker(_onEdge);
  }

  /// The view, which follows a finger held at an edge.
  final TimelineCamera camera;

  /// Plays the pick-up, the ticks and the drop.
  FeedbackService feedback;

  /// The motion level in force.
  MotionPolicy policy;

  late final SpringController _lift;
  late final SpringController _slide;
  late final Ticker _edge;

  TimelineHeld? _item;
  TimelineGrip _grip = TimelineGrip.whole;
  late DragSnap _snap;

  /// Where the held part was, and where it would go: the start of the item, or
  /// the end that is being dragged.
  late DateTime _origin, _target;
  double _fingerX = 0;
  double _grabOffset = 0;
  double _pickedX = 0;
  bool _mayPull = false;
  Duration _lastEdge = Duration.zero;
  bool _isHeld = false;

  /// The least time an item can be squeezed to.
  static const Duration _least = Duration(minutes: 5);

  /// Whether an item is in the hand.
  bool get isHeld => _isHeld;

  /// What the frame needs to draw the drag, or null when idle.
  TimelineDrag? get value {
    final item = _item;
    if (item == null) return null;
    final (start, end) = _range(item);
    final viewport = camera.viewport;
    final heldX = viewport.xOf(_msOfTarget) + _slide.value;
    final (x, endX) = switch (_grip) {
      TimelineGrip.whole => (
        heldX,
        end == null || item.allDay ? null : heldX + (msOf(end) - msOf(start)) * viewport.pxPerMs,
      ),
      TimelineGrip.start => (heldX, viewport.xOf(msOf(end!))),
      TimelineGrip.end => (viewport.xOf(msOf(start)), heldX),
    };
    return TimelineDrag(
      id: item.id,
      target: start,
      end: end,
      grip: _grip,
      x: x,
      endX: endX,
      dateOnly: _isDateOnly,
      lift: _lift.value.clamp(0.0, 1.2),
    );
  }

  (DateTime, DateTime?) _range(TimelineHeld item) => switch (_grip) {
    TimelineGrip.whole => (
      _target,
      item.end == null ? null : _target.add(item.end!.difference(item.start)),
    ),
    TimelineGrip.start => (_target, item.end),
    TimelineGrip.end => (item.start, _target),
  };

  /// Takes [item] by [grip], drawn at [itemX], with the finger at [fingerX].
  /// With [grabsOffset] it keeps its distance to the finger, else it comes
  /// under it.
  void pickUp(
    TimelineHeld item,
    LogicalDay logicalDay,
    double itemX,
    double fingerX, {
    TimelineGrip grip = TimelineGrip.whole,
    bool grabsOffset = true,
  }) {
    _item = item;
    _grip = grip;
    _snap = DragSnap(logicalDay);
    _origin = grip == TimelineGrip.end ? item.end! : item.start;
    _target = _origin;
    _isHeld = true;
    _fingerX = fingerX;
    _pickedX = fingerX;
    _mayPull = false;
    _grabOffset = grabsOffset ? itemX - fingerX : 0;
    // The mark of an overdue task is at now, not at its date.
    _slide.jumpTo(itemX - camera.viewport.xOf(_msOfTarget));
    _slide.animateTo(0, policy: policy);
    _lift.animateTo(1, policy: policy);
    feedback.play(FeedbackToken.dragStart);
    _lastEdge = Duration.zero;
    if (!_edge.isActive) _edge.start();
    if (!grabsOffset || (camera.viewport.xOf(_msOfTarget) - itemX).abs() > 1) _retarget();
  }

  /// The finger moves to [x].
  void moveTo(double x) {
    if (!_isHeld) return;
    _fingerX = x;
    // An item picked up near an edge must not run off with the view: the
    // finger has to head for the edge, or come from elsewhere.
    final width = camera.viewport.width;
    final pull = DragSnap.edgeSpeed(x, width);
    if (pull == 0 || (x - _pickedX) * pull.sign > 8) _mayPull = true;
    _retarget();
  }

  /// Lets go. Returns the item with its new start and end, or null when it is
  /// where it was.
  ({TimelineHeld item, TimelineGrip grip, DateTime start, DateTime? end})? drop() {
    final item = _item;
    if (!_isHeld || item == null) return null;
    _putDown();
    feedback.play(FeedbackToken.dragDrop);
    if (_target == _origin) return null;
    final (start, end) = _range(item);
    return (item: item, grip: _grip, start: start, end: end);
  }

  /// Lets go without moving anything.
  void cancel() {
    if (!_isHeld) return;
    _target = _origin;
    _putDown();
  }

  void _putDown() {
    _isHeld = false;
    _edge.stop();
    _lift.animateTo(0, spring: AppSprings.snappy, velocity: 0, policy: policy);
  }

  bool get _isDateOnly => _item!.allDay || DragSnap.stepMinutes(camera.viewport.pxPerDay) == null;

  double get _msOfTarget {
    final item = _item!;
    return item.allDay && item.point != null
        ? TimelineIndex.anchorOf(item.point!, _snap.logicalDay, at: _target)
        : msOf(_target);
  }

  DateTime _within(DateTime wanted) {
    final item = _item!;
    final length = item.end?.difference(item.start) ?? Duration.zero;
    var first = item.bounds?.$1;
    var last = item.bounds?.$2;
    switch (_grip) {
      case TimelineGrip.whole:
        last = last?.subtract(length);
      case TimelineGrip.start:
        last = item.end!.subtract(_least);
      case TimelineGrip.end:
        first = item.start.add(_least);
    }
    if (first != null && wanted.isBefore(first)) return first;
    if (last != null && wanted.isAfter(last)) return last;
    return wanted;
  }

  void _retarget() {
    final viewport = camera.viewport;
    final next = _within(
      _snap.snap(
        viewport.msAt(_fingerX + _grabOffset),
        original: _origin,
        pxPerDay: viewport.pxPerDay,
        wholeDays: _item!.allDay,
      ),
    );
    if (next == _target) return notifyListeners();
    final before = viewport.xOf(_msOfTarget) + _slide.value;
    _target = next;
    _slide.jumpTo(before - viewport.xOf(_msOfTarget));
    _slide.animateTo(0, policy: policy);
    feedback.play(FeedbackToken.dragSnap);
  }

  void _onEdge(Duration elapsed) {
    final seconds = (elapsed - _lastEdge).inMicroseconds / 1e6;
    _lastEdge = elapsed;
    final speed = DragSnap.edgeSpeed(_fingerX, camera.viewport.width);
    if (speed == 0 || !_mayPull) return;
    camera.panBy(-speed * seconds);
    _retarget();
  }

  void _onLift() {
    // Back on the thread: hand over to the item itself.
    if (!_isHeld && _lift.value < 0.02) _item = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _edge.dispose();
    _lift.dispose();
    _slide.dispose();
    super.dispose();
  }
}
