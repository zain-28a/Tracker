import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kMinFlingVelocity;
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import 'engine/camera_flight.dart';
import 'engine/detail_bands.dart';
import 'engine/timeline_viewport.dart';

/// Moves the view: follows the fingers, coasts, springs back from the limits
/// and flies to places.
///
/// Any motion can be caught at any moment. The camera belongs to one
/// `TimelineView`; screens steer it through a `TimelineController`.
class TimelineCamera extends ChangeNotifier {
  /// Creates a camera at [viewport] inside [limits].
  TimelineCamera({
    required TickerProvider vsync,
    required TimelineViewport viewport,
    required this.limits,
    this.policy = MotionPolicy.full,
    this.feedback = const NoopFeedbackService(),
  }) : _viewport = viewport,
       _band = DetailBands.resolve(viewport.pxPerDay),
       _motion = AnimationController.unbounded(vsync: vsync),
       _fade = AnimationController(vsync: vsync, value: 1) {
    _motion.addListener(_onMotion);
    _fade.addListener(notifyListeners);
  }

  /// How far the view goes.
  TimelineLimits limits;

  /// The motion level in force.
  MotionPolicy policy;

  /// Plays ticks when the detail changes and resistance at a limit.
  FeedbackService feedback;

  final AnimationController _motion;
  final AnimationController _fade;

  TimelineViewport _viewport;
  TimelineBand _band;
  CameraFlight? _flight;
  double _flingOrigin = 0;
  TimelineViewport? _fadingFrom;

  // The gesture under way: the instant and zoom the fingers took hold of.
  double _heldMs = 0;
  double _heldLog = 0;
  double _lastFocalX = 0;
  bool _didZoom = false;
  bool _isHeld = false;
  bool _isPastLimit = false;

  /// What is on screen.
  TimelineViewport get viewport => _viewport;

  /// Where the view is heading, or resting.
  TimelineViewport get destination =>
      _motion.isAnimating && _flight != null ? _flight!.to : _viewport;

  /// The band of detail, with hysteresis.
  TimelineBand get band => _band;

  /// Whether the view is moving by itself.
  bool get isMoving => _motion.isAnimating || _fade.isAnimating;

  /// The view to paint and its opacity. Under reduced motion a journey is a
  /// cross-fade: the old view leaves, then the new one arrives.
  (TimelineViewport, double) get shown {
    final from = _fadingFrom;
    if (from == null || !_fade.isAnimating) return (_viewport, 1);
    final t = _fade.value;
    final out = AppCurves.swapOut.transform(t);
    if (out < 1) return (from, 1 - out);
    return (_viewport, AppCurves.swapIn.transform(t));
  }

  /// Adapts to a new width without changing the zoom.
  void resize(double width) {
    if (width == _viewport.width || width <= 0) return;
    _stop();
    _viewport = _viewport.withWidth(width);
  }

  // Fingers

  /// Fingers take hold at [focalX].
  void hold(double focalX) {
    _stop();
    _isHeld = true;
    _didZoom = false;
    _lastFocalX = focalX;
    // Undo the stretch, so that content caught past a limit does not jump.
    final free = limits.unbandCenter(_viewport);
    _heldLog = limits.unbandLog(free.logScale);
    _heldMs = free.msAt(focalX);
  }

  /// Fingers move to [focalX], spread by [scale] since [hold].
  void follow(double focalX, double scale) {
    if (!_isHeld) return;
    _lastFocalX = focalX;
    if ((scale - 1).abs() > 0.02) _didZoom = true;
    final wanted = _heldLog + _logOf(scale);
    final raw = _viewport.placingAtScale(_heldMs, focalX, limits.bandLog(wanted));
    final isPast =
        wanted > limits.maxLog ||
        wanted < limits.minLog ||
        raw.centerMs < limits.firstMs ||
        raw.centerMs > limits.lastMs;
    if (isPast && !_isPastLimit) feedback.play(FeedbackToken.resist);
    _isPastLimit = isPast;
    _moveTo(limits.bandCenter(raw), byHand: true);
  }

  /// Fingers let go with [velocityX] pixels per second.
  void release(double velocityX) {
    if (!_isHeld) return;
    _isHeld = false;
    _isPastLimit = false;
    final log = _viewport.logScale;
    if (log > limits.maxLog || log < limits.minLog) {
      flyTo(limits.clamp(_viewport, focalX: _lastFocalX), spring: AppSprings.gesture);
      return;
    }
    if (_didZoom) {
      final level = TimelineLevel.snapFor(_viewport);
      if (level != null) {
        final to = _viewport.placingAtScale(
          _viewport.msAt(_lastFocalX),
          _lastFocalX,
          level.logScaleFor(_viewport.width),
        );
        flyTo(limits.clamp(to), spring: AppSprings.snappy);
        return;
      }
    }
    _coast(velocityX);
  }

  void _coast(double velocityX) {
    final perMs = _viewport.pxPerMs;
    final isOutside = _viewport.centerMs < limits.firstMs || _viewport.centerMs > limits.lastMs;
    if (velocityX.abs() < kMinFlingVelocity && !isOutside) return;
    if (!policy.animates) {
      _moveTo(limits.clamp(_viewport));
      return;
    }
    // Distances from where it was let go keep the numbers small.
    _flight = null;
    _flingOrigin = _viewport.centerMs;
    _motion.animateWith(
      BouncingScrollSimulation(
        position: 0,
        velocity: -velocityX,
        leadingExtent: (limits.firstMs - _flingOrigin) * perMs,
        trailingExtent: (limits.lastMs - _flingOrigin) * perMs,
        spring: AppSprings.withoutBounce(AppSprings.gesture),
        tolerance: const Tolerance(distance: 0.2, velocity: 4),
      ),
    );
  }

  // Wheel and direct moves

  /// Moves at once by [dx] pixels, inside the limits.
  void panBy(double dx) {
    _stop();
    _moveTo(limits.clamp(_viewport.panBy(dx)), byHand: true);
  }

  /// Zooms at once by exp([logDelta]) about [focalX], inside the limits.
  void zoomAbout(double focalX, double logDelta) {
    _stop();
    final log = (_viewport.logScale + logDelta).clamp(limits.minLog, limits.maxLog);
    _moveTo(
      limits.clamp(_viewport.placingAtScale(_viewport.msAt(focalX), focalX, log), focalX: focalX),
      byHand: true,
    );
  }

  // Journeys

  /// Flies to [target]. Without a [spring], a change of zoom takes the slow
  /// camera spring and a plain move the default one.
  void flyTo(TimelineViewport target, {SpringDescription? spring}) {
    final to = limits.clamp(target);
    _isHeld = false;
    if (policy.isReduced && spring == null) {
      _stop();
      _fadingFrom = _viewport;
      _moveTo(to);
      _fade.duration = AppDurations.base;
      _fade.forward(from: 0);
      return;
    }
    final flight = CameraFlight(_viewport, to);
    if (flight.length < 1e-4 || !policy.animates) {
      _stop();
      _moveTo(to);
      return;
    }
    // A journey that is redirected keeps the pace it had.
    final before = _flight;
    var pace = 0.0;
    if (before != null && _motion.isAnimating) {
      final isOnward =
          (before.to.centerMs - _viewport.centerMs) * (to.centerMs - _viewport.centerMs) >= 0;
      if (isOnward) pace = _motion.velocity * before.length / flight.length;
    }
    final wanted = spring ?? (flight.length > 1.2 ? AppSprings.slow : AppSprings.smooth);
    _motion.value = 0;
    _flight = flight;
    _motion.animateWith(
      SpringSimulation(
        policy.spring(wanted)!,
        0,
        1,
        pace.clamp(0.0, 12.0),
        tolerance: const Tolerance(distance: 0.0004, velocity: 0.004),
      ),
    );
  }

  void _onMotion() {
    final flight = _flight;
    if (flight != null) {
      _moveTo(flight.at(_motion.value));
    } else if (_motion.isAnimating || _motion.value != 0) {
      _moveTo(
        TimelineViewport(
          centerMs: _flingOrigin + _motion.value / _viewport.pxPerMs,
          logScale: _viewport.logScale,
          width: _viewport.width,
        ),
      );
    }
  }

  void _stop() {
    _motion.stop();
    _flight = null;
    _fade.stop();
    _fadingFrom = null;
  }

  void _moveTo(TimelineViewport next, {bool byHand = false}) {
    _viewport = next;
    final band = DetailBands.resolve(next.pxPerDay, _band);
    if (band != _band) {
      _band = band;
      if (byHand) feedback.play(FeedbackToken.scrubTick);
    }
    notifyListeners();
  }

  static double _logOf(double scale) => math.log(scale.clamp(1e-3, 1e3));

  @override
  void dispose() {
    _motion.dispose();
    _fade.dispose();
    super.dispose();
  }
}
