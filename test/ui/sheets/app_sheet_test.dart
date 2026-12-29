import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:disciline/ui/sheets/app_sheet.dart';
import 'package:disciline/ui/sheets/sheet_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/back_gesture.dart';
import '../../support/test_app.dart';
import '../controls/harness.dart';

/// The screen of these tests: 400 by 800, so a sheet has 792 to fill.
const double _available = 792;
const double _half = _available * 0.56;

Widget _content(BuildContext context, [double height = 200, String name = 'content']) =>
    SizedBox(key: ValueKey<String>(name), height: height, child: Text(name));

Finder _named(String name) => find.byKey(ValueKey<String>(name));

/// Marks the surface so that a test can measure it.
Widget _surface(BuildContext context, FloatingSurface surface, Widget child) =>
    KeyedSubtree(key: const ValueKey<String>('surface'), child: child);

Rect _sheet(WidgetTester tester) => tester.getRect(_named('surface'));

/// How much of the sheet shows above the bottom of the screen.
double _shown(WidgetTester tester) => 800 - _sheet(tester).top;

void main() {
  Future<(BuildContext, RecordingFeedback)> host(
    WidgetTester tester, {
    String language = 'en',
    bool reducedMotion = false,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final feedback = await pumpControl(
      tester,
      const SizedBox(key: ValueKey<String>('home'), width: 10, height: 10),
      language: language,
      reducedMotion: reducedMotion,
    );
    return (tester.element(_named('home')), feedback);
  }

  Future<Object?> open(
    BuildContext context, {
    WidgetBuilder builder = _content,
    Set<SheetDetent> detents = const <SheetDetent>{SheetDetent.compact},
    SheetDetent? initial,
    String? title,
    WidgetBuilder? footer,
    bool dismissible = true,
  }) => showAppSheet<Object>(
    context,
    builder: builder,
    barrierLabel: 'Close',
    detents: detents,
    initialDetent: initial,
    title: title,
    footer: footer,
    dismissible: dismissible,
    surfaceBuilder: _surface,
  );

  for (final language in languages) {
    group('[$language]', () {
      testWidgets('springs up to the height of its content', (tester) async {
        final (context, _) = await host(tester, language: language);
        open(
          context,
          title: 'Log',
          footer: (_) => PrimaryButton(label: 'Save', onPressed: () {}),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final early = _shown(tester);
        expect(early, greaterThan(0));
        await tester.pumpAndSettle();
        expect(_shown(tester), greaterThan(early));
        // Grabber, title, body and footer, with nothing cut or left over.
        expect(_shown(tester), closeTo(26 + 37.2 + 204 + 76, 2));
        expect(_named('content').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a pull down closes it with null', (tester) async {
        final (context, _) = await host(tester, language: language);
        final results = <Object?>[];
        open(context).then(results.add);
        await tester.pumpAndSettle();
        await tester.drag(_named('surface'), const Offset(0, 190));
        await tester.pumpAndSettle();
        expect(results, <Object?>[null]);
        expect(find.byType(SheetView), findsNothing);
      });

      testWidgets('a short pull springs back', (tester) async {
        final (context, feedback) = await host(tester, language: language);
        open(context);
        await tester.pumpAndSettle();
        final rest = _shown(tester);
        final gesture = await tester.startGesture(tester.getCenter(_named('surface')));
        await gesture.moveBy(const Offset(0, 30));
        await gesture.moveBy(const Offset(0, 30));
        await tester.pump(const Duration(milliseconds: 300));
        expect(_shown(tester), lessThan(rest - 20));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(_shown(tester), closeTo(rest, 0.5));
        expect(feedback.played, isEmpty);
      });
    });
  }

  testWidgets('drags between detents and snaps once on landing', (tester) async {
    final (context, feedback) = await host(tester);
    open(context, detents: SheetDetent.values.toSet());
    await tester.pumpAndSettle();
    expect(feedback.played, isEmpty, reason: 'opening by a tap is silent');

    await tester.timedDrag(_named('surface'), const Offset(0, -200), const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(_half, 1));
    expect(feedback.played, <FeedbackToken>[FeedbackToken.dragSnap]);

    await tester.fling(_named('surface'), const Offset(0, -60), 1200);
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(_available, 1));
    expect(feedback.count(FeedbackToken.dragSnap), 2);

    // A hard throw down from the top closes it.
    await tester.flingFrom(const Offset(200, 20), const Offset(0, 100), 3000);
    await tester.pumpAndSettle();
    expect(find.byType(SheetView), findsNothing);
  });

  testWidgets('pulling past the top meets resistance', (tester) async {
    final (context, _) = await host(tester);
    open(context);
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    final gesture = await tester.startGesture(tester.getCenter(_named('surface')));
    await gesture.moveBy(const Offset(0, -20));
    await gesture.moveBy(const Offset(0, -100));
    await tester.pump();
    expect(_shown(tester) - rest, inExclusiveRange(20, 65));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(rest, 0.5));
  });

  testWidgets('long content scrolls, and one pull goes from scrolling to closing', (tester) async {
    final (context, _) = await host(tester);
    open(context, builder: (c) => _content(c, 2000));
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(_available, 1));
    await tester.drag(_named('surface'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(_available, 1));
    final scrolled = tester.getTopLeft(_named('content')).dy;
    expect(scrolled, lessThan(-200));

    final gesture = await tester.startGesture(const Offset(200, 200));
    for (var i = 0; i < 40; i++) {
      await gesture.moveBy(const Offset(0, 14));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_shown(tester), lessThan(_available - 150), reason: 'the rest of the pull moves it');
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();
    // Held still before the release, so it goes to whichever was nearer.
    expect(find.byType(SheetView), findsOneWidget);
    expect(_shown(tester), closeTo(_available, 1));
  });

  testWidgets('a second request replaces the content of the open sheet', (tester) async {
    final (context, _) = await host(tester);
    final results = <String>[];
    open(context).then((v) => results.add('first $v'));
    await tester.pumpAndSettle();
    final before = _shown(tester);
    open(context, builder: (c) => _content(c, 320, 'second')).then((v) => results.add('second $v'));
    await tester.pump();
    expect(results, <String>['first null']);
    expect(find.byType(SheetView), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_named('content'), findsNothing);
    expect(_shown(tester), closeTo(before + 120, 1));

    AppSheetController.of(tester.element(find.text('second'))).close('saved');
    await tester.pumpAndSettle();
    expect(results, <String>['first null', 'second saved']);

    // Once closed, the next request opens a new sheet.
    open(context);
    await tester.pumpAndSettle();
    expect(_named('content'), findsOneWidget);
  });

  testWidgets('the replacement springs to its own detent even at equal height', (tester) async {
    final (context, _) = await host(tester);
    const detents = <SheetDetent>{SheetDetent.compact, SheetDetent.full};
    open(context, detents: detents, initial: SheetDetent.full);
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(_available, 1));
    open(context, detents: detents);
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(26 + 216, 1));
  });

  testWidgets('back button, Escape and a tap outside close it', (tester) async {
    final (context, _) = await host(tester);
    for (final close in <Future<void> Function()>[
      () async => tester.binding.handlePopRoute(),
      () async => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      () async => tester.tapAt(const Offset(200, 40)),
    ]) {
      open(context);
      await tester.pumpAndSettle();
      expect(find.byType(SheetView), findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(SheetView), findsNothing);
    }
  });

  testWidgets('a tap on the sheet itself does not close it', (tester) async {
    final (context, _) = await host(tester);
    open(context);
    await tester.pumpAndSettle();
    await tester.tapAt(_sheet(tester).topCenter + const Offset(0, 12));
    await tester.pumpAndSettle();
    expect(find.byType(SheetView), findsOneWidget);
  });

  testWidgets('the back gesture draws the sheet down and closes it from there', (tester) async {
    final (context, _) = await host(tester);
    open(context);
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    await startBack(tester);
    await moveBack(tester, 0.5);
    final pulled = _shown(tester);
    expect(pulled, inExclusiveRange(rest * 0.6, rest - 10));
    await cancelBack(tester);
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(rest, 0.5));

    await startBack(tester);
    await moveBack(tester, 0.5);
    await commitBack(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(_shown(tester), lessThanOrEqualTo(pulled + 0.5));
    await tester.pumpAndSettle();
    expect(find.byType(SheetView), findsNothing);
  });

  testWidgets('the back gesture leaves a sheet alone that refuses to close', (tester) async {
    final (context, _) = await host(tester);
    open(context, builder: (c) => PopScope(canPop: false, child: _content(c)));
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    await startBack(tester);
    await moveBack(tester, 0.6);
    expect(_shown(tester), closeTo(rest, 0.5));
    await commitBack(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SheetView), findsOneWidget);
  });

  testWidgets('content can refuse to close', (tester) async {
    final (context, _) = await host(tester);
    open(context, builder: (c) => PopScope(canPop: false, child: _content(c)));
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    await tester.drag(_named('surface'), const Offset(0, 190));
    await tester.pumpAndSettle();
    expect(find.byType(SheetView), findsOneWidget);
    expect(_shown(tester), closeTo(rest, 0.5));
  });

  testWidgets('a sheet that is not dismissible resists and stays', (tester) async {
    final (context, _) = await host(tester);
    open(context, dismissible: false);
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    await tester.fling(_named('surface'), const Offset(0, 200), 3000);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(rest, 0.5));
  });

  testWidgets('stays above the keyboard', (tester) async {
    final (context, _) = await host(tester);
    open(context, footer: (_) => const SizedBox(key: ValueKey<String>('footer'), height: 50));
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(_shown(tester), closeTo(rest + 300, 1));
    expect(tester.getRect(_named('footer')).bottom, lessThanOrEqualTo(500));
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(rest, 1));
  });

  testWidgets('follows content that grows', (tester) async {
    final (context, _) = await host(tester);
    open(
      context,
      builder: (_) => Holder<double>(initial: 100, builder: (h, _) => SizedBox(height: h)),
    );
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    tester.state<HolderState<double>>(find.byType(Holder<double>)).set(260);
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(rest + 160, 1));
  });

  testWidgets('content moves its sheet between detents', (tester) async {
    final (context, feedback) = await host(tester);
    open(context, detents: <SheetDetent>{SheetDetent.compact, SheetDetent.full});
    await tester.pumpAndSettle();
    final controller = AppSheetController.of(tester.element(find.text('content')));
    controller.animateTo(SheetDetent.full);
    await tester.pumpAndSettle();
    expect(controller.detent, SheetDetent.full);
    expect(_shown(tester), closeTo(_available, 1));
    expect(feedback.played, isEmpty);
  });

  testWidgets('reduced motion: fades in place, a few pixels of rise', (tester) async {
    final (context, _) = await host(tester, reducedMotion: true);
    open(context);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final early = _shown(tester);
    await tester.pumpAndSettle();
    final rest = _shown(tester);
    expect(rest - early, inInclusiveRange(0, 14));
    await tester.tapAt(const Offset(200, 40));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(rest - _shown(tester), inInclusiveRange(0, 14));
    await tester.pumpAndSettle();
    expect(find.byType(SheetView), findsNothing);
  });

  testWidgets('no animation: it is there and gone at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (context, _) = await host(tester);
    open(context);
    await tester.pump();
    await tester.pump();
    expect(_shown(tester), closeTo(26 + 216, 1));
  });

  testWidgets('is as wide as a phone on a wide screen', (tester) async {
    final (context, _) = await host(tester);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    open(context);
    await tester.pumpAndSettle();
    expect(_sheet(tester).width, 600);
    expect(_sheet(tester).center.dx, 600);
  });
}
