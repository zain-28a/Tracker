import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import 'ink_viewport.dart';

/// Moves the page after the hand lets go: momentum along the page, a spring
/// back from beyond its edges or zoom limits.
class InkViewMotion {
  /// Creates the motion of [viewport].
  InkViewMotion({required TickerProvider vsync, required this.viewport}) {
    _ticker = vsync.createTicker(_tick);
  }

  /// The viewport being moved.
  final InkViewport viewport;

  late final Ticker _ticker;

  // Momentum, one simulation per axis, in negated offsets as scrolling has it.
  Simulation? _across, _down;

  // Or a spring from one view to another, from 0 to 1.
  Simulation? _progress;
  late double _fromScale, _toScale;
  late Offset _from, _to;

  static const Tolerance _pixels = Tolerance(distance: 0.2, velocity: 4);

  /// Whether a motion is in flight.
  bool get isActive => _ticker.isActive;

  /// Ends a gesture that left the page moving at [velocity] pixels a second.
  void release(Offset velocity, MotionPolicy policy) {
    stop();
    final target = viewport.settled;
    if (target.zoom != viewport.zoom) {
      animateTo(target.zoom, target.offset, policy);
      return;
    }
    final spring = policy.spring(AppSprings.smooth);
    if (spring == null) {
      viewport
        ..moveTo(target.zoom, target.offset)
        ..isMoving = false;
      return;
    }
    if (target.offset == viewport.offset && velocity.distance < kMinFlingVelocity) {
      viewport.isMoving = false;
      return;
    }
    final (:minimum, :maximum) = viewport.offsetRange(viewport.scale);
    Simulation axis(double offset, double speed, double least, double most) =>
        BouncingScrollSimulation(
          position: -offset,
          velocity: -speed,
          leadingExtent: -most,
          trailingExtent: -least,
          spring: spring,
          tolerance: _pixels,
        );
    // An axis with nothing to scroll must not wander off and back.
    final speedAcross = minimum.dx == maximum.dx ? 0.0 : velocity.dx;
    final speedDown = minimum.dy == maximum.dy ? 0.0 : velocity.dy;
    _across = axis(viewport.offset.dx, speedAcross, minimum.dx, maximum.dx);
    _down = axis(viewport.offset.dy, speedDown, minimum.dy, maximum.dy);
    _start();
  }

  /// Springs to [zoom] and [offset]. Position and scale move in step, which
  /// keeps the point common to both views still.
  void animateTo(double zoom, Offset offset, MotionPolicy policy) {
    stop();
    final spring = policy.spring(AppSprings.smooth);
    if (spring == null) {
      viewport
        ..moveTo(zoom, offset)
        ..isMoving = false;
      return;
    }
    _fromScale = viewport.zoom;
    _toScale = zoom;
    _from = viewport.offset;
    _to = offset;
    _progress = SpringSimulation(
      spring,
      0,
      1,
      0,
      tolerance: const Tolerance(distance: 0.0005, velocity: 0.01),
    );
    _start();
  }

  /// Stops where it is, for a finger that catches the page.
  void stop() {
    if (_ticker.isActive) _ticker.stop();
    _across = _down = _progress = null;
  }

  void _start() {
    viewport.isMoving = true;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final time = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final progress = _progress;
    final across = _across, down = _down;
    if (progress != null) {
      if (progress.isDone(time)) {
        viewport.moveTo(_toScale, _to);
        _finish();
        return;
      }
      final t = progress.x(time);
      viewport.moveTo(_fromScale + (_toScale - _fromScale) * t, Offset.lerp(_from, _to, t)!);
    } else if (across != null && down != null) {
      if (across.isDone(time) && down.isDone(time)) {
        viewport.moveTo(viewport.zoom, viewport.settled.offset);
        _finish();
        return;
      }
      viewport.moveTo(viewport.zoom, Offset(-across.x(time), -down.x(time)));
    }
  }

  void _finish() {
    stop();
    viewport.isMoving = false;
  }

  /// Releases the ticker.
  void dispose() => _ticker.dispose();
}
