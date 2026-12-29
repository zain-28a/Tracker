import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/ui/navigation/app_page_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/back_gesture.dart';
import '../../support/test_app.dart';

const Key _first = Key('first');
const Key _second = Key('second');

class _Page extends StatelessWidget {
  const _Page(this.id);

  final Key id;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SizedBox.expand(key: id),
  );
}

void main() {
  late NavigatorState navigator;

  double left(WidgetTester tester, Key key) =>
      tester.getTopLeft(find.byKey(key, skipOffstage: false)).dx;

  /// Every strength at which something between the page and the screen is
  /// drawn.
  Iterable<double> opacities(WidgetTester tester) => tester
      .widgetList<Opacity>(find.ancestor(of: find.byKey(_second), matching: find.byType(Opacity)))
      .map((o) => o.opacity);

  Future<void> open(
    WidgetTester tester, {
    String language = 'en',
    MotionPreference motion = MotionPreference.system,
    Widget page = const _Page(_second),
    bool settled = true,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      const _Page(_first),
      services: testServices(
        settings: AppSettings(languageCode: language, motion: motion),
      ),
    );
    navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(AppPageRoute<void>(builder: (_) => page));
    await tester.pump();
    if (settled) await tester.pumpAndSettle();
  }

  for (final language in AppSettings.supportedLanguageCodes) {
    testWidgets('[$language] a page comes from the right and leaves to the right', (tester) async {
      await open(tester, language: language, settled: false);
      // The first frame only measures the page and does not paint it.
      expect(find.byKey(_second), findsNothing);
      await tester.pump();
      expect(left(tester, _second), closeTo(400, 1));
      await tester.pump(const Duration(milliseconds: 120));
      expect(left(tester, _second), inExclusiveRange(20, 380));
      // The page below gives way to the left and stays in sight.
      expect(left(tester, _first), inExclusiveRange(-400 * 0.22, 0));
      expect(opacities(tester), everyElement(1));
      await tester.pumpAndSettle();
      expect(left(tester, _second), 0);

      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final going = left(tester, _second);
      expect(going, inExclusiveRange(20, 380));
      await tester.pump(const Duration(milliseconds: 50));
      expect(left(tester, _second), greaterThan(going));
      expect(opacities(tester), everyElement(1));
      await tester.pumpAndSettle();
      expect(find.byKey(_second), findsNothing);
      expect(left(tester, _first), 0);
    });

    for (final edge in SwipeEdge.values) {
      testWidgets('[$language] from the ${edge.name} the page follows the finger and goes', (
        tester,
      ) async {
        await open(tester, language: language);
        await startBack(tester, edge: edge);
        expect(left(tester, _second), 0);
        await moveBack(tester, 0.3, edge: edge);
        expect(left(tester, _second), closeTo(120, 0.5));
        await moveBack(tester, 0.5, edge: edge);
        expect(left(tester, _second), closeTo(200, 0.5));
        expect(find.byKey(_first), findsOneWidget);

        await commitBack(tester);
        await tester.pump();
        // It carries on from the finger: no jump back.
        var last = left(tester, _second);
        expect(last, closeTo(200, 1));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final now = left(tester, _second);
          expect(now, greaterThanOrEqualTo(last));
          last = now;
        }
        await tester.pumpAndSettle();
        expect(find.byKey(_second), findsNothing);
        expect(navigator.canPop(), isFalse);
        expect(navigator.userGestureInProgress, isFalse);
      });
    }
  }

  testWidgets('a cancelled gesture springs back into place', (tester) async {
    await open(tester);
    await startBack(tester);
    await moveBack(tester, 0.4);
    await cancelBack(tester);
    await tester.pump();
    expect(left(tester, _second), closeTo(160, 1));
    await tester.pump(const Duration(milliseconds: 80));
    expect(left(tester, _second), inExclusiveRange(0, 160));
    await tester.pumpAndSettle();
    expect(left(tester, _second), 0);
    expect(navigator.userGestureInProgress, isFalse);

    // And it can be taken again.
    await startBack(tester);
    await moveBack(tester, 0.2);
    expect(left(tester, _second), closeTo(80, 0.5));
    await commitBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(_second), findsNothing);
  });

  testWidgets('a page that may not be left keeps still and is asked instead', (tester) async {
    var asked = 0;
    await open(
      tester,
      page: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) => asked++,
        child: const _Page(_second),
      ),
    );
    await startBack(tester);
    await moveBack(tester, 0.5);
    expect(left(tester, _second), 0);
    await commitBack(tester);
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.byKey(_second), findsOneWidget);
  });

  testWidgets('only the page on top moves', (tester) async {
    await open(tester);
    const third = Key('third');
    navigator.push(AppPageRoute<void>(builder: (_) => const _Page(third)));
    await tester.pumpAndSettle();
    await startBack(tester);
    await moveBack(tester, 0.5);
    expect(left(tester, third), closeTo(200, 0.5));
    expect(left(tester, _second), closeTo(-400 * 0.22 * 0.5, 0.5));
    await commitBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(third), findsNothing);
    expect(left(tester, _second), 0);
  });

  testWidgets('a page removed under the finger leaves no gesture behind', (tester) async {
    await open(tester);
    await startBack(tester);
    await moveBack(tester, 0.3);
    navigator.popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    await moveBack(tester, 0.6);
    await commitBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(_first), findsOneWidget);
    expect(navigator.userGestureInProgress, isFalse);
  });

  testWidgets('reduced motion fades in place', (tester) async {
    await open(tester, motion: MotionPreference.reduced, settled: false);
    await tester.pump(const Duration(milliseconds: 60));
    expect(left(tester, _second), 0);
    expect(opacities(tester), contains(inExclusiveRange(0, 1)));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_second), findsNothing);
  });

  testWidgets('on iOS a swipe from the edge takes the page back', (tester) async {
    await open(tester);
    final short = await tester.startGesture(const Offset(5, 400));
    await short.moveBy(const Offset(30, 0));
    await short.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(left(tester, _second), greaterThan(40));
    await tester.pump(const Duration(milliseconds: 300));
    await short.up();
    await tester.pumpAndSettle();
    expect(left(tester, _second), 0);

    final long = await tester.startGesture(const Offset(5, 400));
    await long.moveBy(const Offset(30, 0));
    await long.moveBy(const Offset(280, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await long.up();
    await tester.pumpAndSettle();
    expect(find.byKey(_second), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
