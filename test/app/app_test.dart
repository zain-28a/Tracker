import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/l10n/l10n.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/motion/pressable.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/core/theme/app_metrics.dart';
import 'package:disciline/core/theme/app_typography.dart';
import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/ui/controls/undo_toast.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:disciline/ui/sheets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// Shows a few values read from the scope, so the tests can watch them.
class _Probe extends StatelessWidget {
  const _Probe();

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.settingsOf(context);
    return Column(
      children: <Widget>[
        Text(context.l10n.tabToday, key: const Key('today')),
        Text('${settings.dayStartHour}', key: const Key('hour')),
        Text(MotionPolicy.of(context).level.name, key: const Key('motion')),
        Pressable(
          onPressed: () {},
          child: const SizedBox(key: Key('button'), width: 80, height: 44),
        ),
      ],
    );
  }
}

String _text(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  testWidgets('boots to the shell on a pure black screen', (tester) async {
    await tester.pumpWidget(DiscilineApp(services: testServices()));
    await tester.pump();
    expect(find.byType(AppShell), findsOneWidget);
    expect(tester.takeException(), isNull);

    final theme = Theme.of(tester.element(find.byType(AppShell)));
    expect(theme.scaffoldBackgroundColor, AppColors.black);
    expect(theme.colorScheme.surface, AppColors.black);
    expect(theme.splashFactory, NoSplash.splashFactory);
    expect(theme.colorScheme.surfaceTint.a, 0);
  });

  testWidgets('Arabic: strings are Arabic and the app reads right to left', (tester) async {
    await pumpApp(tester, const _Probe(), languageCode: 'ar');
    expect(_text(tester, 'today'), 'اليوم');
    expect(Directionality.of(tester.element(find.byType(_Probe))), TextDirection.rtl);
  });

  testWidgets('English: strings are English and the app reads left to right', (tester) async {
    await pumpApp(tester, const _Probe());
    expect(_text(tester, 'today'), 'Today');
    expect(Directionality.of(tester.element(find.byType(_Probe))), TextDirection.ltr);
  });

  testWidgets('with no language chosen the app follows the device', (tester) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ar', 'SY')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester, const _Probe(), services: testServices());
    expect(_text(tester, 'today'), 'اليوم');
  });

  testWidgets('an unsupported device language falls back to English', (tester) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ja', 'JP')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester, const _Probe(), services: testServices());
    expect(_text(tester, 'today'), 'Today');
  });

  testWidgets('changing a setting rebuilds what reads it, live', (tester) async {
    final services = await pumpApp(tester, const _Probe());
    expect(_text(tester, 'hour'), '5');
    expect(_text(tester, 'motion'), 'full');

    services.settings.update(
      (s) => s.copyWith(languageCode: 'ar', dayStartHour: 4, motion: MotionPreference.reduced),
    );
    await tester.pumpAndSettle();

    expect(_text(tester, 'today'), 'اليوم');
    expect(_text(tester, 'hour'), '4');
    expect(_text(tester, 'motion'), 'reduced');
    expect(services.logicalDay, const LogicalDay(startHour: 4));
  });

  for (final language in AppSettings.supportedLanguageCodes) {
    testWidgets('[$language] sheets and toasts are glass, above every route', (tester) async {
      await pumpApp(tester, const _Probe(), languageCode: language);
      final context = tester.element(find.byType(_Probe));
      showAppSheet<void>(
        context,
        barrierLabel: 'Close',
        builder: (_) => const SizedBox(height: 120, child: Text('sheet')),
      );
      await tester.pumpAndSettle();
      expect(
        find.ancestor(of: find.text('sheet'), matching: find.byType(GlassSheetSurface)),
        findsOneWidget,
      );

      UndoToastHost.of(context)
          .show(UndoToastData(message: 'gone', undoLabel: 'back', onUndo: () {}));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final toast = find.ancestor(of: find.text('gone'), matching: find.byType(GlassToastSurface));
      expect(toast, findsOneWidget);

      // Clear of the bottom bar and the button that rises above it.
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      final barTop = screen.height - AppSizes.bottomBarFloat - GlassBottomBarShape.height;
      expect(tester.getRect(toast).bottom, lessThan(barTop));
      UndoToastHost.of(context).dismiss();
      await tester.pumpAndSettle();
    });
  }

  testWidgets('interface text has no tracking, under a Scaffold too', (tester) async {
    await pumpApp(
      tester,
      Scaffold(body: Text('انضباط', style: AppText.body)),
      languageCode: 'ar',
    );
    final text = tester.widget<RichText>(
      find.descendant(of: find.text('انضباط'), matching: find.byType(RichText)),
    );
    expect(text.text.style!.letterSpacing, 0);
  });

  testWidgets('the scope hands out the services and the feedback service', (tester) async {
    final services = await pumpApp(tester, const _Probe());
    final context = tester.element(find.byType(_Probe));
    expect(AppScope.of(context), same(services));
    expect(FeedbackScope.of(context), same(services.feedback));

    await tester.tap(find.byKey(const Key('button')));
    await tester.pumpAndSettle();
    expect((services.feedback as RecordingFeedback).played, <FeedbackToken>[
      FeedbackToken.selection,
    ]);
  });

  testWidgets('today is the logical date of the injected clock', (tester) async {
    final services = testServices(settings: const AppSettings(languageCode: 'en'));
    // The test clock reads 19:00 on 28 December 2026.
    expect(services.today, LogicalDate(2026, 12, 28));
    final early = testServices(settings: const AppSettings(dayStartHour: 20));
    expect(early.today, LogicalDate(2026, 12, 27));
  });

  testWidgets('the system setting that removes animations gives minimal motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester, const _Probe());
    expect(_text(tester, 'motion'), 'minimal');
  });

  testWidgets('Reduce Motion on the platform gives reduced motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      reduceMotion: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester, const _Probe());
    expect(_text(tester, 'motion'), 'reduced');
  });
}
