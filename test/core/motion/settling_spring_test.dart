import 'package:disciline/core/motion/app_springs.dart';
import 'package:disciline/core/motion/settling_spring.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

/// When [motion], from 0 to [way], stays past [share] of the way, in ms.
int _reaches(Simulation motion, double way, double share) {
  var last = 0;
  for (var ms = 0; ms < 2000; ms++) {
    if ((motion.x(ms / 1000) - way).abs() > way * (1 - share)) last = ms;
  }
  return last + 1;
}

int _rests(Simulation motion) {
  var ms = 0;
  while (!motion.isDone(ms / 1000)) {
    ms++;
  }
  return ms;
}

void main() {
  // Before owner decision 59, on a screen of 390 px.
  final page = SpringSimulation(
    AppSprings.smooth,
    0,
    390,
    0,
    tolerance: const Tolerance(distance: 0.001 * 390, velocity: 0.01 * 390),
  );
  final pager = SpringSimulation(
    AppSprings.gesture,
    0,
    390,
    0,
    tolerance: const Tolerance(distance: 0.0004 * 390, velocity: 0.01 * 390),
  );
  final travel = SettlingSpring(AppSprings.travel, 0, 390, 0, restWithin: 0.5);

  test('a page is there sooner and does not creep', () {
    for (final (name, motion) in <(String, Simulation)>[
      ('page before', page),
      ('pager and sheet release before', pager),
      ('now', travel),
      (
        'now, let go at 1500 px/s',
        SettlingSpring(AppSprings.travel, 100, 390, 1500, restWithin: 0.5),
      ),
    ]) {
      // ignore: avoid_print
      print(
        '$name: 90% ${_reaches(motion, 390, 0.9)}, 99% ${_reaches(motion, 390, 0.99)}, '
        'rest ${_rests(motion)} ms',
      );
    }
    expect(_reaches(travel, 390, 0.9), lessThan(230));
    expect(_reaches(travel, 390, 0.99), lessThan(360));
    expect(_rests(travel), lessThan(450));
    expect(_rests(travel), lessThan(_rests(page) - 200));
    // From the last 1% to rest is a few frames.
    expect(_rests(travel) - _reaches(travel, 390, 0.99), lessThan(130));
  });

  test('the last bit has neither a jump in place nor in speed', () {
    for (final velocity in <double>[-4000, 0, 900, 5000]) {
      final motion = SettlingSpring(AppSprings.travel, 60, 390, velocity, restWithin: 0.5);
      for (var t = 0.0; t < motion.duration; t += 0.001) {
        final moved = (motion.x(t + 0.001) - motion.x(t)).abs();
        final speed = (motion.dx(t).abs() + motion.dx(t + 0.001).abs()) / 2;
        expect(moved, closeTo(speed * 0.001, 0.02), reason: '$velocity at $t');
      }
      expect(motion.x(motion.duration), 390);
      expect(motion.dx(motion.duration), 0);
    }
  });

  test('it takes over the speed of the finger and swings past by less than half a pixel', () {
    final released = SettlingSpring(AppSprings.travel, 100, 390, 1500, restWithin: 0.5);
    expect(released.dx(0), closeTo(1500, 0.001));
    for (var t = 0.0; t < 1; t += 0.002) {
      expect(travel.x(t), lessThan(390.5));
    }
  });
}
