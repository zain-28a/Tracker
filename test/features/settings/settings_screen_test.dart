import 'dart:io';

import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/feedback/haptic_capability.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/features/settings/app_version.dart';
import 'package:disciline/features/settings/settings_screen.dart';
import 'package:disciline/features/settings/widgets/glass_swatch.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/feedback/support/fake_feedback_service.dart';
import '../../support/test_app.dart';
import 'support.dart';

void main() {
  test('the version shown is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.substring('version:'.length).trim().split('+').first, kAppVersion);
  });

  testWidgets('switching the language changes the screen at once and is kept', (tester) async {
    final services = testServices(settings: const AppSettings(languageCode: 'en'));
    final en = await pumpSettings(tester, services);
    expect(find.text(en.settingsLanguage), findsOneWidget);

    await tapText(tester, en.settingsLanguageArabic);
    final ar = stringsOf(tester);
    expect(ar.localeName, 'ar');
    expect(find.text(ar.settingsLanguage), findsOneWidget);
    expect(find.text(en.settingsLanguage), findsNothing);
    expect(Directionality.of(tester.element(find.byType(SettingsScreen))), TextDirection.rtl);
    expect(services.settings.value.languageCode, 'ar');

    await tapText(tester, ar.settingsFollowDevice);
    expect(services.settings.value.languageCode, isNull);
  });

  for (final language in languages) {
    testWidgets('every choice is saved ($language)', (tester) async {
      final harness = await openHarness(tester, language: language);
      // The real store this time: what a restart would load.
      final settings = SettingsController(
        harness.repositories.settings,
        initial: harness.services.settings.value,
      );
      final feedback = FakeFeedbackService();
      final base = harness.services;
      final services = AppServices(
        clock: base.clock,
        feedback: feedback,
        settings: settings,
        glassQuality: base.glassQuality,
        repositories: base.repositories,
        ids: base.ids,
      );
      final l10n = await pumpSettings(tester, services);

      await tapText(tester, l10n.settingsHapticsLight);
      expect(feedback.played.last, FeedbackToken.success, reason: 'a sample of the new level');
      await tapText(tester, l10n.settingsGlassSolid);
      await tapText(tester, l10n.settingsMotionReduced);
      expect(MotionPolicy.of(tester.element(find.byType(SettingsScreen))).isReduced, isTrue);
      expect(find.text(l10n.settingsMotionReducedHint), findsOneWidget);

      final stored = await db(tester, () => SettingsController.load(harness.repositories.settings));
      expect(
        stored.value,
        AppSettings(
          languageCode: language,
          haptics: HapticsLevel.light,
          glassChoice: GlassChoice.solid,
          motion: MotionPreference.reduced,
        ),
      );
    });

    testWidgets('the day start hour decides the day of an entry ($language)', (tester) async {
      final harness = await openHarness(tester, language: language);
      final services = harness.services;
      await db(tester, harness.addTracker);
      harness.goTo(11, 4, 30);
      final before = await db(tester, () => harness.logHours(1));
      expect(before.day, LogicalDate(2026, 12, 10));

      final l10n = await pumpSettings(tester, services);
      await tapText(tester, l10n.settingsDayStart);
      expect(find.text(l10n.settingsDayStartExample('4:00 ${l10n.timeAm}')), findsOneWidget);
      // One row up: from 5 to 4.
      await tester.tap(find.text('4:00 ${l10n.timeAm}'));
      await settle(tester);
      expect(services.settings.value.dayStartHour, 5, reason: 'nothing changes before Save');
      await tester.tap(find.text(l10n.actionSave));
      await settle(tester);

      expect(services.settings.value.dayStartHour, 4);
      expect(find.text('4:00 ${l10n.timeAm}'), findsOneWidget);
      expect(services.today, LogicalDate(2026, 12, 11));
      final after = await db(tester, () => harness.logHours(1));
      expect(after.day, LogicalDate(2026, 12, 11));
      final kept = await db(tester, () => harness.repositories.entries.get(before.id));
      expect(kept!.day, LogicalDate(2026, 12, 10), reason: 'an entry keeps its day');
    });

    testWidgets('fits a small phone with large text ($language)', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpSettings(
        tester,
        testServices(
          settings: AppSettings(languageCode: language),
          feedback: FakeFeedbackService(),
        ),
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('says plainly what the device can play', (tester) async {
    final feedback = FakeFeedbackService();
    final l10n = await pumpSettings(tester, testServices(feedback: feedback));
    Finder text(String part) => find.textContaining(part);
    expect(text(l10n.settingsHapticsRich), findsOneWidget);

    feedback.capability.value = const HapticCapability(tier: HapticTier.reduced);
    await tester.pumpAndSettle();
    expect(text(l10n.settingsHapticsReduced), findsOneWidget);

    feedback.capability.value = const HapticCapability(tier: HapticTier.rich, systemEnabled: false);
    await tester.pumpAndSettle();
    expect(text(l10n.settingsHapticsBlocked), findsOneWidget);

    feedback.capability.value = HapticCapability.none;
    await tester.pumpAndSettle();
    expect(find.text(l10n.settingsHapticsNone), findsOneWidget);
    expect(find.byType(SegmentedControl<HapticsLevel>), findsNothing);
  });

  for (final language in languages) {
    testWidgets('the glass row tells what is drawn and why ($language)', (tester) async {
      final services = testServices(settings: AppSettings(languageCode: language));
      final l10n = await pumpSettings(tester, services, size: const Size(360, 780));
      GlassQuality shown() => tester.widget<GlassSwatch>(find.byType(GlassSwatch)).quality;

      // Tests have no shader filter, and the setting says so plainly.
      expect(shown(), GlassQuality.frosted);
      expect(find.text(l10n.settingsGlassUnsupported), findsOneWidget);
      expect(find.text(l10n.settingsGlassReturn), findsNothing);

      await tapText(tester, l10n.settingsGlassSolid);
      expect(services.settings.value.glassChoice, GlassChoice.solid);
      expect(shown(), GlassQuality.solid);
      expect(find.text(l10n.settingsGlassUnsupported), findsNothing);
    });

    testWidgets('a step down shows at once, with a way back ($language)', (tester) async {
      final services = testServices(settings: AppSettings(languageCode: language));
      final l10n = await pumpSettings(tester, services);
      final glass = services.glassQuality as GlassQualityController;
      for (var i = 0; i < 3000 && glass.value != GlassQuality.solid; i++) {
        glass.reportFrame(
          raster: const Duration(milliseconds: 60),
          interval: const Duration(milliseconds: 60),
          budget: const Duration(microseconds: 16667),
        );
      }
      // The screen was open all along.
      await settle(tester);
      expect(tester.widget<GlassSwatch>(find.byType(GlassSwatch)).quality, GlassQuality.solid);
      expect(services.settings.value.glassChoice, GlassChoice.automatic);
      expect(find.text(l10n.settingsGlassSlow), findsOneWidget);

      await tapText(tester, l10n.settingsGlassReturn);
      expect(services.settings.value.glassChoice, GlassChoice.refractive);
      expect(find.text(l10n.settingsGlassSlow), findsNothing);
      expect(glass.governed, GlassQuality.refractive);
    });
  }

  testWidgets('stands in two columns on a laptop', (tester) async {
    final l10n = await pumpSettings(tester, testServices(), size: const Size(1280, 800));
    final general = tester.getRect(find.text(l10n.settingsSectionGeneral));
    final data = tester.getRect(find.text(l10n.settingsSectionData));
    expect(data.top, general.top);
    expect(data.left, greaterThan(general.right));
  });

  testWidgets('works with all animations off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final services = testServices(settings: const AppSettings(languageCode: 'en'));
    final l10n = await pumpSettings(tester, services);
    expect(find.text(l10n.settingsMotionSystemReducedHint), findsOneWidget);
    await tapText(tester, l10n.settingsMotionReduced);
    expect(find.text(l10n.settingsMotionReducedHint), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('has no row for sounds yet', (tester) async {
    await pumpSettings(tester, testServices());
    expect(find.byType(AppToggle), findsNothing);
  });
}
