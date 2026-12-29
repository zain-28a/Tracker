import 'package:flutter/physics.dart';

/// A spring that comes to rest instead of creeping there.
///
/// A plain spring spends a good part of its time on its last pixel. This one
/// runs exactly as the spring does until the rest of the way is within
/// [restWithin] and slow; from there it closes that last bit in [restTime] on
/// a cubic that takes over the position **and** the speed, so there is neither
/// a tail nor a jump. It ends exactly on its target.
///
/// ```dart
/// SettlingSpring(AppSprings.travel, from, to, velocity, restWithin: 0.5 / width)
/// ```
class SettlingSpring extends Simulation {
  /// Runs [spring] from [start] to [end], beginning at [velocity] units per
  /// second. [restWithin] is in the same units: half a pixel, by rule.
  SettlingSpring(
    SpringDescription spring,
    double start,
    this.end,
    double velocity, {
    required this.restWithin,
  }) : assert(restWithin > 0),
       _spring = SpringSimulation(spring, start, end, velocity) {
    _takeover = _findTakeover();
    _offset = _spring.x(_takeover) - end;
    _speed = _spring.dx(_takeover);
  }

  /// Where it rests.
  final double end;

  /// How near the target the spring hands over.
  final double restWithin;

  /// How long the last bit takes, in seconds: three frames at 60 Hz.
  static const double restTime = 0.05;

  final SpringSimulation _spring;
  late final double _takeover;
  late final double _offset;
  late final double _speed;

  /// When it is at rest, in seconds.
  double get duration => _takeover + restTime;

  double _findTakeover() {
    const step = 1 / 240;
    // Passing the target at speed is not arriving: it must also be slow enough
    // for the cubic to stop it without leaving that last bit.
    final slow = 3 * restWithin / restTime;
    var time = 0.0;
    while (time < 5 &&
        ((_spring.x(time) - end).abs() > restWithin || _spring.dx(time).abs() > slow)) {
      time += step;
    }
    return time;
  }

  @override
  double x(double time) {
    if (time <= _takeover) return _spring.x(time);
    if (time >= duration) return end;
    final t = (time - _takeover) / restTime;
    final left = 1 - t;
    // Hermite, from (offset, speed) to (0, 0).
    return end + left * left * ((1 + 2 * t) * _offset + t * restTime * _speed);
  }

  @override
  double dx(double time) {
    if (time <= _takeover) return _spring.dx(time);
    if (time >= duration) return 0;
    final t = (time - _takeover) / restTime;
    return (6 * t * (t - 1) * _offset + (1 - t) * (1 - 3 * t) * restTime * _speed) / restTime;
  }

  @override
  bool isDone(double time) => time >= duration;
}
