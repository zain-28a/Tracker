import 'package:disciline/core/motion/app_springs.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolve', () {
    MotionLevel resolve({
      bool disable = false,
      bool reduce = false,
      MotionPreference preference = MotionPreference.system,
    }) => MotionPolicy.resolve(
      disableAnimations: disable,
      platformReduceMotion: reduce,
      preference: preference,
    );

    test('is full when nothing asks for less', () {
      expect(resolve(), MotionLevel.full);
    });

    test('is reduced for the platform flag or the user setting', () {
      expect(resolve(reduce: true), MotionLevel.reduced);
      expect(resolve(preference: MotionPreference.reduced), MotionLevel.reduced);
    });

    test('removed animations win over everything', () {
      expect(resolve(disable: true), MotionLevel.minimal);
      expect(
        resolve(disable: true, reduce: true, preference: MotionPreference.reduced),
        MotionLevel.minimal,
      );
    });
  });

  group('what each level allows', () {
    test('full', () {
      const policy = MotionPolicy.full;
      expect(policy.animates, isTrue);
      expect(policy.allowsSpatial, isTrue);
      expect(policy.allowsLoops, isTrue);
      expect(policy.allowsParallax, isTrue);
      expect(policy.spring(AppSprings.gesture), same(AppSprings.gesture));
      expect(policy.duration(AppDurations.page), AppDurations.page);
    });

    test('reduced fades instead of moving and stills loops', () {
      const policy = MotionPolicy.reduced;
      expect(policy.animates, isTrue);
      expect(policy.allowsSpatial, isFalse);
      expect(policy.allowsLoops, isFalse);
      expect(policy.allowsParallax, isFalse);
      expect(policy.showsStaticLoopFrame, isTrue);
      final spring = policy.spring(AppSprings.gesture)!;
      expect(spring.bounce, lessThanOrEqualTo(0));
      expect(spring.stiffness, AppSprings.gesture.stiffness);
      expect(
        policy.duration(AppDurations.roll, reduced: AppDurations.reducedFade),
        AppDurations.reducedFade,
      );
      expect(policy.duration(AppDurations.base), AppDurations.base);
    });

    test('minimal jumps', () {
      const policy = MotionPolicy.minimal;
      expect(policy.animates, isFalse);
      expect(policy.allowsLoops, isFalse);
      expect(policy.showsStaticLoopFrame, isFalse);
      expect(policy.spring(AppSprings.smooth), isNull);
      expect(policy.duration(AppDurations.page, reduced: AppDurations.fast), Duration.zero);
    });
  });

  group('MotionPolicy.of', () {
    Future<MotionPolicy> policyUnder(
      WidgetTester tester,
      Widget Function(Widget child) wrap,
    ) async {
      late MotionPolicy policy;
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) {
              policy = MotionPolicy.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return policy;
    }

    testWidgets('falls back to the device when there is no scope', (tester) async {
      expect(await policyUnder(tester, (child) => child), MotionPolicy.full);
      expect(
        await policyUnder(
          tester,
          (child) => MediaQuery(data: const MediaQueryData(disableAnimations: true), child: child),
        ),
        MotionPolicy.minimal,
      );
    });

    testWidgets('the resolver combines the device and the user setting', (tester) async {
      expect(
        await policyUnder(
          tester,
          (child) => MotionPolicyResolver(preference: MotionPreference.reduced, child: child),
        ),
        MotionPolicy.reduced,
      );
      expect(
        await policyUnder(
          tester,
          (child) => MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MotionPolicyResolver(preference: MotionPreference.reduced, child: child),
          ),
        ),
        MotionPolicy.minimal,
      );
    });

    testWidgets('dependants rebuild when the policy changes', (tester) async {
      final seen = <MotionLevel>[];
      Widget tree(MotionPreference preference) => MotionPolicyResolver(
        preference: preference,
        child: Builder(
          builder: (context) {
            seen.add(MotionPolicy.of(context).level);
            return const SizedBox();
          },
        ),
      );
      await tester.pumpWidget(tree(MotionPreference.system));
      await tester.pumpWidget(tree(MotionPreference.reduced));
      expect(seen, <MotionLevel>[MotionLevel.full, MotionLevel.reduced]);
    });
  });
}
