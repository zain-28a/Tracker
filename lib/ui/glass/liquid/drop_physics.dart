import 'dart:math' as math;

/// Where the drop is wanted now.
class DropTarget {
  /// Describes a target. Lengths in logical pixels, along the bar.
  const DropTarget({required this.center, required this.width, this.velocity = 0});

  /// The middle of the place it should cover.
  final double center;

  /// The width it should have there at rest.
  final double width;

  /// How fast the target moves, in pixels per second.
  final double velocity;
}

/// A damped spring stepped in time, whose target may change on every step.
class _Swing {
  _Swing({required this.pace, required this.damping});

  /// Its natural frequency, in radians per second.
  final double pace;

  /// 1 does not swing at all; less overshoots.
  final double damping;

  double value = 0;
  double velocity = 0;

  void step(double dt, double target, [double targetVelocity = 0]) {
    velocity +=
        (pace * pace * (target - value) + 2 * damping * pace * (targetVelocity - velocity)) * dt;
    value += velocity * dt;
  }

  void rest(double at) {
    value = at;
    velocity = 0;
  }

  bool isNear(double target, double distance) =>
      (value - target).abs() < distance && velocity.abs() < distance * pace;

  bool get isFinite => value.isFinite && velocity.isFinite;
}

/// The movement of a drop of liquid that is pulled along a track.
///
/// The drop is a mass on a spring: it keeps up with a steady target, lags
/// behind one that speeds up and runs past one that stops. Its form hangs on
/// springs of its own, softer and barely damped: speed draws it out,
/// acceleration makes it lean, and when it stops both swing back and settle.
///
/// Plain arithmetic, stepped by whoever draws it. It starts from any state, so
/// every movement can be interrupted.
class DropPhysics {
  final _Swing _place = _Swing(pace: 34, damping: 0.62);
  final _Swing _width = _Swing(pace: 26, damping: 0.8);
  final _Swing _stretch = _Swing(pace: 24, damping: 0.36);
  final _Swing _taper = _Swing(pace: 26, damping: 0.55);
  final _Swing _lean = _Swing(pace: 27, damping: 0.42);
  final _Swing _swell = _Swing(pace: 22, damping: 0.45);

  bool _placed = false;
  bool _resting = true;

  /// The longest step the springs take at once, in seconds.
  static const double _step = 1 / 240;

  /// The longest pause that is caught up with. A longer one was not motion.
  static const double _longest = 0.064;

  /// The middle of the drop.
  double get center => _place.value;

  /// Its speed, in pixels per second.
  double get velocity => _place.velocity;

  /// The width it would have if it were still.
  double get width => _width.value;

  /// How drawn out it is: 0 at rest, about 0.45 at full speed, negative while it
  /// is pushed together.
  double get stretch => _stretch.value.clamp(-0.3, 0.75);

  /// How much its back end is thinner than its front, -1 to 1; positive when
  /// it moves to the right.
  double get taper => _taper.value.clamp(-1.0, 1.0);

  /// How far its top is ahead of its bottom, in pixels per pixel of height;
  /// negative when the top trails to the left.
  double get lean => _lean.value.clamp(-0.4, 0.4);

  /// How swollen it is under a finger: 1 while held.
  double get swell => _swell.value.clamp(-0.4, 1.4);

  /// How stirred up the glass is, 0 to 1: it bends light harder in motion.
  double get energy => (stretch.abs() * 1.7 + lean.abs() * 0.8 + swell.abs() * 0.3).clamp(0.0, 1.0);

  /// Whether nothing would change on the next step.
  bool get isResting => _resting;

  /// Puts the drop at [target], still and in its resting form.
  void jumpTo(DropTarget target) {
    _place.rest(target.center);
    _width.rest(target.width);
    for (final swing in <_Swing>[_stretch, _taper, _lean, _swell]) {
      swing.rest(0);
    }
    _placed = _resting = true;
  }

  /// Moves on by [seconds] toward [target]. [held] while a finger is on it.
  void advance(double seconds, DropTarget target, {bool held = false}) {
    if (!target.center.isFinite || !target.width.isFinite || !target.velocity.isFinite) return;
    if (!_placed) jumpTo(target);
    var left = seconds.isFinite ? seconds.clamp(0.0, _longest) : 0.0;
    while (left > 0) {
      final dt = math.min(left, _step);
      left -= dt;
      final before = _place.velocity;
      _place.step(dt, target.center, target.velocity);
      _width.step(dt, target.width);
      final speed = _place.velocity;
      final push = (speed - before) / dt;
      _stretch.step(dt, 0.5 * (1 - math.exp(-speed.abs() / 620)));
      _taper.step(dt, _sigmoid(speed / 700));
      // What is above lags behind what is pulled along below.
      _lean.step(dt, -0.34 * _sigmoid(push / 7000));
      _swell.step(dt, held ? 1 : 0);
    }
    if (!_isFinite) return jumpTo(target);
    final still =
        target.velocity == 0 &&
        _place.isNear(target.center, 0.04) &&
        _width.isNear(target.width, 0.04) &&
        _stretch.isNear(0, 0.002) &&
        _taper.isNear(0, 0.004) &&
        _lean.isNear(0, 0.002) &&
        _swell.isNear(held ? 1 : 0, 0.004);
    if (still) {
      jumpTo(target);
      _swell.rest(held ? 1 : 0);
    } else {
      _resting = false;
    }
  }

  bool get _isFinite =>
      <_Swing>[_place, _width, _stretch, _taper, _lean, _swell].every((swing) => swing.isFinite);

  /// -1 to 1, steepest at 0.
  static double _sigmoid(double x) => x / math.sqrt(1 + x * x);
}
