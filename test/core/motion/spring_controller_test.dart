import 'package:disciline/core/motion/app_springs.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/motion/spring_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('animates to the target and settles there', (tester) async {
    final spring = SpringController(vsync: tester);
    addTearDown(spring.dispose);
    var notified = 0;
    spring.addListener(() => notified++);

    spring.animateTo(1, spring: AppSprings.smooth);
    expect(spring.target, 1);
    expect(spring.isAnimating, isTrue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(spring.value, inExclusiveRange(0, 1));
    expect(spring.velocity, greaterThan(0));
    await tester.pumpAndSettle();
    expect(spring.value, closeTo(1, 0.001));
    expect(spring.isAnimating, isFalse);
    expect(notified, greaterThan(2));
  });

  testWidgets('retargeting keeps the current value and velocity', (tester) async {
    final spring = SpringController(vsync: tester);
    addTearDown(spring.dispose);

    spring.animateTo(1, spring: AppSprings.smooth);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final valueAtTurn = spring.value;
    final velocityAtTurn = spring.velocity;
    expect(velocityAtTurn, greaterThan(0));

    spring.animateTo(0, spring: AppSprings.smooth);
    expect(spring.value, valueAtTurn, reason: 'no jump at the moment of retargeting');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    // Still carried forward by the old velocity before the new spring turns it.
    expect(spring.value, greaterThan(valueAtTurn));
    await tester.pumpAndSettle();
    expect(spring.value, closeTo(0, 0.001));
  });

  testWidgets('a bouncy spring passes its target; reduced motion does not', (tester) async {
    Future<double> peakWith(MotionPolicy policy) async {
      final spring = SpringController(vsync: tester);
      var peak = 0.0;
      spring.addListener(() {
        if (spring.value > peak) peak = spring.value;
      });
      spring.animateTo(1, spring: AppSprings.playful, policy: policy);
      await tester.pumpAndSettle(const Duration(milliseconds: 4));
      spring.dispose();
      return peak;
    }

    expect(await peakWith(MotionPolicy.full), greaterThan(1.001));
    expect(await peakWith(MotionPolicy.reduced), lessThanOrEqualTo(1.0000001));
  });

  testWidgets('minimal motion jumps without a ticker', (tester) async {
    final spring = SpringController(vsync: tester);
    addTearDown(spring.dispose);
    var notified = 0;
    spring.addListener(() => notified++);

    spring.animateTo(1, policy: MotionPolicy.minimal);
    expect(spring.value, 1);
    expect(spring.isAnimating, isFalse);
    expect(notified, 1);
  });

  testWidgets('a handed-over velocity starts the motion', (tester) async {
    final spring = SpringController(vsync: tester);
    addTearDown(spring.dispose);

    spring.animateTo(0, spring: AppSprings.release, velocity: 10);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(spring.value, greaterThan(0.05));
    await tester.pumpAndSettle();
    expect(spring.value, closeTo(0, 0.001));
  });

  testWidgets('stop holds the value, jumpTo sets it', (tester) async {
    final spring = SpringController(vsync: tester);
    addTearDown(spring.dispose);

    spring.animateTo(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    spring.stop();
    final held = spring.value;
    expect(spring.target, held);
    expect(spring.velocity, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(spring.value, held);

    spring.jumpTo(0.25);
    expect(spring.value, 0.25);
    expect(spring.target, 0.25);
  });
}
