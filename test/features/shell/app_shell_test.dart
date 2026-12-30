import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/analytics/analytics_screen.dart';
import 'package:disciline/features/library/library_screen.dart';
import 'package:disciline/features/settings/settings_screen.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/shell/shell_metrics.dart';
import 'package:disciline/features/shell/widgets/add_button.dart';
import 'package:disciline/features/shell/widgets/live_timer_pill.dart';
import 'package:disciline/features/shell/widgets/shell_sidebar.dart';
import 'package:disciline/features/shell/widgets/wordmark.dart';
import 'package:disciline/features/slots/timeline_slot.dart';
import 'package:disciline/features/tasks/tasks_screen.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/trackers/trackers_screen.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tasks/support.dart';
import 'shell_harness.dart';

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] tabs are built on the first visit and kept', (tester) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, shell);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byType(TrackersScreen, skipOffstage: false), findsNothing);
      final today = tester.state(find.byType(TodayScreen));

      await tester.tap(tabNamed(l10n.shellTabLibrary));
      await settle(tester);
      expect(find.byType(TrackersScreen), findsOneWidget);
      expect(find.byType(TodayScreen), findsNothing);
      expect(tester.state(find.byType(TodayScreen, skipOffstage: false)), same(today));
      expect(find.byType(AnalyticsScreen, skipOffstage: false), findsNothing);
      expect(playedBy(harness), <FeedbackToken>[FeedbackToken.selection]);

      // The settings are a page over the Library, and back leads there.
      await tester.tap(find.bySemanticsLabel(l10n.shellOpenSettings));
      await settle(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(l10n.actionBack));
      await settle(tester);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byType(TrackersScreen), findsOneWidget);
    });

    testWidgets('[$language] the bars run left to right', (tester) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, shell);
      final xs = <double>[
        tester.getCenter(tabNamed(l10n.tabToday)).dx,
        tester.getCenter(tabNamed(l10n.shellTabTimeline)).dx,
        tester.getCenter(find.byType(AddButton)).dx,
        tester.getCenter(tabNamed(l10n.tabAnalytics)).dx,
        tester.getCenter(tabNamed(l10n.shellTabLibrary)).dx,
      ];
      expect(xs, <double>[...xs]..sort());
      expect(xs[2], 195);
      // The name of the app at the left, the settings in the right corner.
      expect(tester.getTopLeft(find.byType(Wordmark)).dx, lessThan(40));
      final settings = find.descendant(
        of: find.byType(GlassTopBar),
        matching: find.bySemanticsLabel(l10n.shellOpenSettings),
      );
      expect(tester.getTopRight(settings).dx, greaterThan(390 - 30));
    });
  }

  testWidgets('a change of mind half way ends on the last tab chosen', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, shell);
    await tester.tap(tabNamed(l10n.shellTabLibrary));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(tabNamed(l10n.tabToday));
    await settle(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.byType(TrackersScreen), findsNothing);
    expect(tester.getTopLeft(find.byType(TodayScreen)).dx, 0);
  });

  testWidgets('back returns to Today before it leaves the app', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, shell);
    await tester.tap(tabNamed(l10n.shellTabLibrary));
    await settle(tester);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await settle(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('back ends a selection and stays; one out of sight does not hold it', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'One', day: 10);
    await pumpScreen(tester, harness, shell);
    await tester.tap(tabNamed(l10n.shellTabLibrary));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(l10n.libraryTasks).first);
    await settle(tester);
    Finder inTasks(String text) =>
        find.descendant(of: find.byType(TasksScreen), matching: find.text(text));
    await tester.longPress(inTasks('One'));
    await settle(tester);
    expect(inTasks(l10n.tasksSelected(1)), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await settle(tester);
    expect(inTasks(l10n.tasksSelected(1)), findsNothing);
    expect(inTasks('One').hitTestable(), findsOneWidget, reason: 'still in the Library');

    // A selection left behind in another tab does not keep the app open.
    await tester.longPress(inTasks('One'));
    await settle(tester);
    await tester.tap(tabNamed(l10n.tabToday));
    await settle(tester);
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('the bars learn what lies under them, and the tab returns to the top', (
    tester,
  ) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    // One row, which ends well above the bottom bar.
    await addNamed(tester, harness, 'First', const FieldDefinition.yesNo(id: 'f', name: 'n'));
    await pumpScreen(tester, harness, shell);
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

    await tester.tap(tabNamed(l10n.tabToday));
    await settle(tester);
    expect(top(), isFalse);
  });

  testWidgets('a tab without a screen is not shown', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, const AppShell(timeline: TimelineSlot()));
    expect(tabNamed(l10n.shellTabTimeline), findsNothing);
    expect(tabNamed(l10n.tabAnalytics), findsOneWidget);
  });

  testWidgets('a wide window keeps the bars centred, up to the sidebar', (tester) async {
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, shell, size: const Size(990, 900));
    final bottom = tester.getRect(find.byType(GlassBottomBar));
    expect(bottom.width, ShellMetrics.bottomBarMaxWidth);
    expect(bottom.center.dx, 495);
  });

  for (final language in AppSettings.supportedLanguageCodes) {
    testWidgets('[$language] on a laptop a sidebar at the left leads everywhere', (tester) async {
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, shell, size: const Size(1280, 800));
      expect(find.byType(GlassBottomBar), findsNothing);
      expect(find.byType(GlassTopBar), findsNothing);
      expect(tester.getTopLeft(find.byType(ShellSidebar)), Offset.zero);
      expect(tester.getTopLeft(find.byType(TodayScreen)).dx, ShellMetrics.sidebarWidth);

      Finder item(String label) =>
          find.descendant(of: find.byType(ShellSidebar), matching: find.bySemanticsLabel(label));
      await tester.tap(item(l10n.libraryTasks));
      await settle(tester);
      expect(find.byType(LibraryScreen), findsOneWidget);
      expect(find.byType(TasksScreen), findsOneWidget);
      await tester.tap(item(l10n.tabTrackers));
      await settle(tester);
      expect(find.byType(TrackersScreen), findsOneWidget);
      await tester.tap(item(l10n.tabSettings));
      await settle(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  }

  testWidgets('the live timers show on every tab but Today, and turn with a swipe', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await tester.runAsync(() async {
      final service = harness.services.tasks;
      for (final title in <String>['Essay', 'Reading']) {
        final task = await service.tasks.save(service.tasks.draft(title: title));
        await service.timers.start(task.id);
        harness.clock.advance(const Duration(minutes: 1));
        await service.timers.pause(task.id);
      }
    });
    await pumpScreen(tester, harness, shell);
    expect(find.byType(LiveTimerPill), findsNothing);
    await tester.tap(tabNamed(l10n.shellTabLibrary));
    await settle(tester);
    expect(find.bySemanticsLabel(l10n.shellOpenTimer('Reading')), findsOneWidget);
    expect(
      find.descendant(of: find.byType(LiveTimerPill), matching: find.text('2')),
      findsOneWidget,
    );

    await tester.fling(find.byType(LiveTimerPill), const Offset(0, -70), 800);
    await settle(tester);
    expect(find.bySemanticsLabel(l10n.shellOpenTimer('Essay')), findsOneWidget);
    expect(find.bySemanticsLabel(l10n.shellOpenTimer('Reading')), findsNothing);
  });

  testWidgets('the pill keeps its width when an hour takes over from minutes', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await tester.runAsync(() async {
      final service = harness.services.tasks;
      for (final title in <String>['Long', 'Short']) {
        final task = await service.tasks.save(service.tasks.draft(title: title));
        await service.timers.start(task.id);
        harness.clock.advance(const Duration(minutes: 50));
      }
    });
    await pumpScreen(tester, harness, shell);
    await tester.tap(tabNamed(l10n.shellTabLibrary));
    await settle(tester);
    final deck = find.descendant(of: find.byType(LiveTimerPill), matching: find.byType(CardDeck));
    final rest = tester.getRect(deck);
    final finger = await tester.startGesture(rest.center);
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, -6));
      await tester.pump(const Duration(milliseconds: 8));
      expect(tester.getRect(deck), rest, reason: 'drag $i');
    }
    await finger.up();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 8));
      expect(tester.getRect(deck), rest, reason: 'spring $i');
    }
    expect(find.bySemanticsLabel(l10n.shellOpenTimer('Long')), findsOneWidget);
  });

  testWidgets('a running clock does not end a pull past the top of Today', (tester) async {
    final harness = await openHarness(tester, 'en');
    await tester.runAsync(() async {
      final service = harness.services.tasks;
      final task = await service.tasks.save(service.tasks.draft(title: 'Essay'));
      await service.timers.start(task.id);
    });
    await pumpScreen(tester, harness, shell);
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: find.byType(TodayScreen), matching: find.byType(Scrollable)).first,
        )
        .position;
    final finger = await tester.startGesture(const Offset(200, 130));
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, 12));
      await tester.pump(const Duration(milliseconds: 8));
    }
    final pulled = position.pixels;
    expect(pulled, lessThan(-30));
    for (var i = 0; i < 5; i++) {
      harness.clock.advance(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 50));
      expect(position.pixels, pulled, reason: 'second $i');
    }
    await finger.up();
    await settle(tester);
    expect(position.pixels, 0);
  });

  testWidgets('the top bar holds two timers and the settings on a narrow phone', (tester) async {
    final l10n = stringsOf('ar');
    final harness = await openHarness(tester, 'ar');
    await tester.runAsync(() async {
      final service = harness.services.tasks;
      for (final title in <String>['Essay', 'Reading']) {
        final task = await service.tasks.save(service.tasks.draft(title: title));
        await service.timers.start(task.id);
      }
      harness.clock.advance(const Duration(hours: 11, minutes: 22, seconds: 33));
      for (final timer in await harness.repositories.tasks.timers.all()) {
        await service.timers.pause(timer.taskId);
      }
    });
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester, harness, shell, size: const Size(320, 640));
    await tester.tap(tabNamed(l10n.shellTabLibrary));
    await settle(tester);
    expect(tester.takeException(), isNull);
    final name = tester.getRect(find.byType(Wordmark));
    final pill = tester.getRect(find.byType(LiveTimerPill));
    final settings = tester.getRect(find.bySemanticsLabel(l10n.shellOpenSettings));
    expect(name.width, greaterThan(100));
    expect(pill.left, greaterThanOrEqualTo(name.right));
    expect(settings.left, greaterThanOrEqualTo(pill.right));
    expect(settings.right, lessThanOrEqualTo(320));
  });
}
