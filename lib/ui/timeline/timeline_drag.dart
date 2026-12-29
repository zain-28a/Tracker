import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import 'engine/drag_snap.dart';
import 'engine/timeline_index.dart';
import 'scene/frame_context.dart';
import 'timeline_camera.dart';
import 'timeline_items.dart';

/// A task picked up from the thread with a long press.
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

  TimelinePoint? _point;
  late DragSnap _snap;
  late DateTime _origin;
  late DateTime _target;
  double _fingerX = 0;
  double _grabOffset = 0;
  double _pickedX = 0;
  bool _mayPull = false;
  Duration _lastEdge = Duration.zero;
  bool _isHeld = false;

  /// Whether a task is in the hand.
  bool get isHeld => _isHeld;

  /// What the frame needs to draw the drag, or null when idle.
  TimelineDrag? get value {
    final point = _point;
    if (point == null) return null;
    return TimelineDrag(
      id: point.id,
      target: _target,
      x: camera.viewport.xOf(_msOfTarget) + _slide.value,
      dateOnly: _isDateOnly,
      lift: _lift.value.clamp(0.0, 1.2),
    );
  }

  /// Picks up [point], drawn at [itemX], with the finger at [fingerX]. With
  /// [grabsOffset] it keeps its distance to the finger, else it comes under it.
  void pickUp(
    TimelinePoint point,
    TimelineIndex index,
    double itemX,
    double fingerX, {
    bool grabsOffset = true,
  }) {
    _point = point;
    _snap = DragSnap(index.logicalDay);
    _origin = point.start;
    _target = point.start;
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
    _edge.start();
    if (!grabsOffset || (camera.viewport.xOf(_msOfTarget) - itemX).abs() > 1) _retarget();
  }

  /// The finger moves to [x].
  void moveTo(double x) {
    if (!_isHeld) return;
    _fingerX = x;
    // A task picked up near an edge must not run off with the view: the finger
    // has to head for the edge, or come from elsewhere.
    final width = camera.viewport.width;
    final pull = DragSnap.edgeSpeed(x, width);
    if (pull == 0 || (x - _pickedX) * pull.sign > 8) _mayPull = true;
    _retarget();
  }

  /// Lets go. Returns the new start, or null when it is where it was.
  DateTime? drop() {
    if (!_isHeld) return null;
    _putDown();
    feedback.play(FeedbackToken.dragDrop);
    return _target == _origin ? null : _target;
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

  bool get _isDateOnly => _point!.allDay || DragSnap.stepMinutes(camera.viewport.pxPerDay) == null;

  double get _msOfTarget {
    final point = _point!;
    return point.allDay
        ? TimelineIndex.anchorOf(point, _snap.logicalDay, at: _target)
        : msOf(_target);
  }

  void _retarget() {
    final viewport = camera.viewport;
    final next = _snap.snap(
      viewport.msAt(_fingerX + _grabOffset),
      original: _origin,
      pxPerDay: viewport.pxPerDay,
      wholeDays: _point!.allDay,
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
    // Back on the thread: hand over to the task itself.
    if (!_isHeld && _lift.value < 0.02) _point = null;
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
