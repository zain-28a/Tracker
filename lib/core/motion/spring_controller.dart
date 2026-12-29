import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'app_springs.dart';
import 'motion_policy.dart';
import 'settling_spring.dart';

/// A value driven by springs that can be retargeted at any moment.
///
/// Calling [animateTo] while a motion is in flight starts the new spring from
/// the current value **and velocity**, so an interrupted motion bends toward
/// its new target instead of restarting. The value is unbounded: a bouncy
/// spring may pass its target.
///
/// ```dart
/// late final SpringController _lift = SpringController(vsync: this);
/// _lift.animateTo(1, spring: AppSprings.smooth, policy: MotionPolicy.of(context));
/// // in build: AnimatedBuilder(animation: _lift, builder: ...)
/// ```
///
/// It is a [ValueListenable], so it can be given to `AnimatedBuilder`,
/// `ListenableBuilder` or a painter's `repaint:` directly.
class SpringController extends ChangeNotifier implements ValueListenable<double> {
  /// Creates a controller resting at [value].
  ///
  /// [spring] is the default for [animateTo]; it falls back to
  /// [AppSprings.smooth].
  SpringController({
    required TickerProvider vsync,
    double value = 0,
    SpringDescription? spring,
    this.tolerance = const Tolerance(distance: 0.0005, velocity: 0.005),
  }) : _spring = spring ?? AppSprings.smooth,
       _target = value,
       _controller = AnimationController.unbounded(vsync: vsync, value: value) {
    _controller.addListener(notifyListeners);
  }

  final AnimationController _controller;
  final SpringDescription _spring;
  double _target;

  /// When a spring counts as settled. The default suits values of order 1
  /// (progress, scale); pass a looser one for values in pixels.
  final Tolerance tolerance;

  @override
  double get value => _controller.value;

  /// The current rate of change, in units per second.
  double get velocity => _controller.isAnimating ? _controller.velocity : 0;

  /// Where the value is heading, or resting.
  double get target => _target;

  /// Whether a spring is in flight.
  bool get isAnimating => _controller.isAnimating;

  /// The value as an [Animation], for widgets that need one.
  Animation<double> get animation => _controller.view;

  /// The value kept within 0 to 1, for fades: an opacity must not see the
  /// overshoot of a spring.
  late final Animation<double> opacity = _controller.view.drive(const _UnitRange());

  /// Springs toward [target] from the current value and velocity.
  ///
  /// [velocity] overrides the starting velocity, for a release that hands
  /// over the finger's speed (in units per second). [policy] applies the
  /// motion level: reduced removes the overshoot, minimal jumps. Pass
  /// `MotionPolicy.of(context)`.
  ///
  /// With [restWithin], in units of the value, the last bit of that size is
  /// closed at once instead of crept over; see [SettlingSpring].
  ///
  /// The future completes when the spring settles or is interrupted; do not
  /// hang logic on it settling.
  TickerFuture animateTo(
    double target, {
    SpringDescription? spring,
    double? velocity,
    double? restWithin,
    MotionPolicy policy = MotionPolicy.full,
  }) {
    _target = target;
    final resolved = policy.spring(spring ?? _spring);
    if (resolved == null) {
      jumpTo(target);
      return TickerFuture.complete();
    }
    final speed = velocity ?? this.velocity;
    final simulation = restWithin != null
        ? SettlingSpring(resolved, value, target, speed, restWithin: restWithin)
        : SpringSimulation(resolved, value, target, speed, tolerance: tolerance);
    return _controller.animateWith(simulation);
  }

  /// Stops any motion and sets the value to [value] at once.
  void jumpTo(double value) {
    _target = value;
    _controller.stop();
    if (_controller.value != value) {
      _controller.value = value;
    } else {
      notifyListeners();
    }
  }

  /// Stops where it is, for a finger that catches the value mid-flight.
  void stop() {
    _controller.stop();
    _target = value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _UnitRange extends Animatable<double> {
  const _UnitRange();

  @override
  double transform(double t) => t.clamp(0.0, 1.0);
}
