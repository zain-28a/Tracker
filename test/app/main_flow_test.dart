import 'package:disciline/app/app.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/entry/entry_body.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/shell/widgets/add_button.dart';
import 'package:disciline/features/today/widgets/today_row.dart';
import 'package:disciline/features/today/widgets/timer_tile.dart';
import 'package:disciline/features/today/widgets/welcome_tile.dart';
import 'package:disciline/features/trackers/editor/editor_page.dart';
import 'package:disciline/features/trackers/editor/editor_templates.dart';
import 'package:disciline/ui/charts/charts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/today/today_harness.dart';
import '../support/data_harness.dart';

Finder _tab(String label) =>
    find.descendant(of: find.byType(AppShell), matching: find.bySemanticsLabel(label));

Finder _figure(String text) => find.descendant(
  of: find.byType(TodayRow),
  matching: find.byWidgetPredicate((w) => w is RollingNumber && w.format(w.value) == text),
);

/// The road a new user takes, through the real shell over real storage: the
/// first tracker from an example, quick entries and undo, a timer that
/// survives a restart, the analytics, and a backup that moves it all to
/// another device.
void main() {
  for (final language in <String>['en', 'ar']) {
    testWidgets('[$language] from the first launch to a second device', (tester) async {
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const AppShell());

      Future<void> tap(Finder finder) async {
        if (finder.hitTestable().evaluate().isEmpty) await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await settle(tester);
      }

      Future<List<Entry>> entries() async =>
          (await tester.runAsync(harness.repositories.entries.all))!;

      // First launch: an example opens the form, and nothing exists until it
      // is saved.
      expect(find.byType(WelcomeTile), findsOneWidget);
      await tap(find.text(EditorTemplate.water.name(l10n)));
      expect(find.byType(EditorPage), findsOneWidget);
      expect(await tester.runAsync(harness.repositories.trackers.all), isEmpty);
      await tap(find.text(l10n.actionSave));
      expect(find.byType(WelcomeTile), findsNothing);
      expect(_figure('0 / 8'), findsOneWidget);
      expect(find.byType(WeekRings), findsOneWidget);

      // Two cups, one taken back.
      final addOne = find.bySemanticsLabel(l10n.todayAddOne(l10n.editorTemplateWater));
      await tap(addOne);
      await tap(addOne);
      expect(_figure('2 / 8'), findsOneWidget);
      await tap(find.text(l10n.actionUndo));
      expect(_figure('1 / 8'), findsOneWidget);

      // A second tracker, from the add button.
      await tap(find.byType(AddButton));
      await tap(find.text(l10n.entryAddNewTracker));
      await tap(find.text(EditorTemplate.study.name(l10n)));
      await tap(find.text(l10n.actionSave));
      expect(_figure('0:00 / 2:00'), findsOneWidget);

      // A timer goes on across a restart of the app.
      await tap(find.bySemanticsLabel(l10n.todayStartTimer(l10n.editorTemplateStudy)));
      expect(find.byType(TimerTile), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      harness.clock.advance(const Duration(minutes: 45));
      await tester.pumpWidget(DiscilineApp(services: harness.services));
      await settle(tester);
      await tap(find.text(l10n.todayFinish));
      expect(find.byType(TimerTile), findsNothing);
      expect(_figure('0:45 / 2:00'), findsOneWidget);
      expect(await entries(), hasLength(2));

      // The row opens the day's entries.
      await tap(
        find.descendant(of: find.byType(TodayRow), matching: find.text(l10n.editorTemplateStudy)),
      );
      expect(find.byType(EntryBody), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);

      // (1/8 + 45/120) / 2
      await tap(_tab(l10n.tabAnalytics));
      expect(find.bySemanticsLabel(l10n.analyticsPercentValue('25')), findsOneWidget);
      expect(find.text(l10n.editorTemplateWater), findsWidgets);

      // The backup brings another device to the same state.
      await tester.runAsync(() async {
        final other = await DataHarness.open();
        other.clock.time = harness.clock.time;
        await other.services.backupService.importJson(
          await harness.services.backupService.exportJson(),
        );
        expect(
          await other.services.backupService.bundle(),
          await harness.services.backupService.bundle(),
        );
        await other.repositories.close();
      });
    });
  }
}
