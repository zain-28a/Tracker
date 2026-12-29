import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/analytics/analytics_screen.dart';
import 'package:disciline/features/settings/settings_screen.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/shell/shell_metrics.dart';
import 'package:disciline/features/shell/widgets/add_button.dart';
import 'package:disciline/features/shell/widgets/wordmark.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/trackers/trackers_screen.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../today/today_harness.dart';

Finder _tab(String label) =>
    find.descendant(of: find.byType(GlassBottomBar), matching: find.bySemanticsLabel(label));

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] tabs are built on the first visit and kept', (tester) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const AppShell());
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byType(TrackersScreen, skipOffstage: false), findsNothing);
      final today = tester.state(find.byType(TodayScreen));

      await tester.tap(_tab(l10n.tabTrackers));
      await settle(tester);
      expect(find.byType(TrackersScreen), findsOneWidget);
      expect(find.byType(TodayScreen), findsNothing);
      expect(tester.state(find.byType(TodayScreen, skipOffstage: false)), same(today));
      expect(find.byType(AnalyticsScreen, skipOffstage: false), findsNothing);
      expect(playedBy(harness), <FeedbackToken>[FeedbackToken.selection]);

      await tester.tap(_tab(l10n.tabSettings));
      await settle(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('[$language] the bars run left to right', (tester) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const AppShell());
      final xs = <double>[
        tester.getCenter(_tab(l10n.tabToday)).dx,
        tester.getCenter(_tab(l10n.tabTrackers)).dx,
        tester.getCenter(find.byType(AddButton)).dx,
        tester.getCenter(_tab(l10n.tabAnalytics)).dx,
        tester.getCenter(_tab(l10n.tabSettings)).dx,
      ];
      expect(xs, <double>[...xs]..sort());
      expect(xs[2], 195);
      // The wordmark stands alone at the left; the settings are a tab.
      expect(tester.getTopLeft(find.byType(Wordmark)).dx, lessThan(40));
      expect(tester.widget<GlassTopBar>(find.byType(GlassTopBar)).trailing, isNull);
    });
  }

  testWidgets('a change of mind half way ends on the last tab chosen', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, const AppShell());
    await tester.tap(_tab(l10n.tabTrackers));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(_tab(l10n.tabToday));
    await settle(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.byType(TrackersScreen), findsNothing);
    expect(tester.getTopLeft(find.byType(TodayScreen)).dx, 0);
  });

  testWidgets('back returns to Today before it leaves the app', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, const AppShell());
    await tester.tap(_tab(l10n.tabTrackers));
    await settle(tester);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await settle(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('the bars learn what lies under them, and the tab returns to the top', (
    tester,
  ) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    // One row, which ends well above the bottom bar.
    await addNamed(tester, harness, 'First', const FieldDefinition.yesNo(id: 'f', name: 'n'));
    await pumpScreen(tester, harness, const AppShell());
    bool top() => tester.widget<GlassTopBar>(find.byType(GlassTopBar)).contentUnderneath;
    bool bottom() => tester.widget<GlassBottomBar>(find.byType(GlassBottomBar)).contentUnderneath;
    expect((top(), bottom()), (false, false));

    for (var i = 0; i < 12; i++) {
      await addNamed(
        tester,
        harness,
        'Tracker $i',
        const FieldDefinition.yesNo(id: 'f', name: 'n'),
      );
    }
    await settle(tester);
    expect((top(), bottom()), (false, true));

    await tester.drag(find.byType(TodayScreen), const Offset(0, -200));
    await settle(tester);
    expect((top(), bottom()), (true, true));

    await tester.tap(_tab(l10n.tabToday));
    await settle(tester);
    expect(top(), isFalse);
  });

  testWidgets('on a laptop the bars stay centred and narrow', (tester) async {
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, const AppShell(), size: const Size(1440, 900));
    final top = tester.getRect(find.byType(GlassTopBar));
    final bottom = tester.getRect(find.byType(GlassBottomBar));
    expect(top.width, ShellMetrics.contentMaxWidth);
    expect(bottom.width, ShellMetrics.bottomBarMaxWidth);
    expect(top.center.dx, 720);
    expect(bottom.center.dx, 720);
  });
}
