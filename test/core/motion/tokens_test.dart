import 'dart:math' as math;

import 'package:disciline/core/motion/app_curves.dart';
import 'package:disciline/core/motion/app_springs.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppSprings matches table 1 of the report', () {
    // name: (spring, stiffness, damping)
    final table = <String, (SpringDescription, double, double)>{
      'press': (AppSprings.press, 987.0, 62.83),
      'release': (AppSprings.release, 438.6, 35.60),
      'snappy': (AppSprings.snappy, 322.3, 35.90),
      'smooth': (AppSprings.smooth, 157.9, 25.13),
      'gesture': (AppSprings.gesture, 157.9, 21.36),
      'playful': (AppSprings.playful, 195.0, 20.94),
      'interactive': (AppSprings.interactive, 1754.6, 72.05),
      'effects': (AppSprings.effects, 1600, 80.00),
      'slow': (AppSprings.slow, 80.6, 17.95),
      'tilt': (AppSprings.tilt, 120, 22),
    };
    for (final entry in table.entries) {
      test(entry.key, () {
        final (spring, stiffness, damping) = entry.value;
        expect(spring.mass, 1);
        expect(spring.stiffness, closeTo(stiffness, 0.06));
        expect(spring.damping, closeTo(damping, 0.006));
      });
    }

    test('no spring bounces above 0.4, and value springs do not bounce', () {
      for (final entry in table.entries) {
        expect(entry.value.$1.bounce, lessThanOrEqualTo(0.4), reason: entry.key);
      }
      for (final spring in <SpringDescription>[
        AppSprings.press,
        AppSprings.snappy,
        AppSprings.smooth,
        AppSprings.effects,
        AppSprings.slow,
      ]) {
        final critical = 2 * 1.0 * math.sqrt(spring.stiffness);
        expect(spring.damping, greaterThanOrEqualTo(critical - 0.05));
      }
    });

    test('withoutBounce keeps the pace and removes the overshoot', () {
      final calm = AppSprings.withoutBounce(AppSprings.playful);
      expect(calm.stiffness, AppSprings.playful.stiffness);
      expect(calm.damping, greaterThan(AppSprings.playful.damping));
      final simulation = SpringSimulation(calm, 0, 1, 0);
      for (var t = 0.0; t < 2; t += 0.004) {
        expect(simulation.x(t), lessThanOrEqualTo(1.0000001));
      }
      final bouncy = SpringSimulation(AppSprings.playful, 0, 1, 0);
      var peak = 0.0;
      for (var t = 0.0; t < 2; t += 0.004) {
        if (bouncy.x(t) > peak) peak = bouncy.x(t);
      }
      expect(peak, greaterThan(1.001));
      expect(AppSprings.withoutBounce(AppSprings.smooth), same(AppSprings.smooth));
    });
  });

  test('AppDurations matches the report', () {
    expect(AppDurations.instant.inMilliseconds, 100);
    expect(AppDurations.fast.inMilliseconds, 150);
    expect(AppDurations.exit.inMilliseconds, 75);
    expect(AppDurations.base.inMilliseconds, 200);
    expect(AppDurations.medium.inMilliseconds, 300);
    expect(AppDurations.page.inMilliseconds, 500);
  });

  test('AppCurves are the three documented cubics and run from 0 to 1', () {
    expect(AppCurves.standard.toString(), contains('0.20, 0.00, 0.00, 1.00'));
    expect(AppCurves.enter.toString(), contains('0.05, 0.70, 0.10, 1.00'));
    expect(AppCurves.exit.toString(), contains('0.30, 0.00, 0.80, 0.15'));
    expect(AppCurves.swapOut.end, AppCurves.swapIn.begin);
  });

  group('AppStagger', () {
    test('items step by 40 ms and stop growing after the eighth', () {
      expect(AppStagger.itemDelay(0), Duration.zero);
      expect(AppStagger.itemDelay(1), const Duration(milliseconds: 40));
      expect(AppStagger.itemDelay(7), const Duration(milliseconds: 280));
      expect(AppStagger.itemDelay(8), AppStagger.itemDelay(7));
      expect(AppStagger.itemDelay(200), lessThanOrEqualTo(AppStagger.maxItemDelay));
    });

    test('bar intervals stay inside the controller and start in order', () {
      for (final count in <int>[1, 2, 7, 30, 365]) {
        var lastBegin = -1.0;
        for (var i = 0; i < count; i++) {
          final interval = AppStagger.barInterval(i, count);
          expect(interval.begin, greaterThanOrEqualTo(0));
          expect(interval.end, lessThanOrEqualTo(1.0000001));
          expect(interval.begin, greaterThanOrEqualTo(lastBegin));
          lastBegin = interval.begin;
        }
        expect(AppStagger.barInterval(0, count).begin, 0);
        expect(AppStagger.barInterval(count - 1, count).end, closeTo(1, 1e-9));
      }
    });

    test('a bar entrance never exceeds 600 ms', () {
      expect(AppStagger.barEntrance(1), const Duration(milliseconds: 300));
      expect(AppStagger.barEntrance(7), const Duration(milliseconds: 420));
      expect(AppStagger.barEntrance(365), AppStagger.maxBarEntrance);
    });
  });
}
