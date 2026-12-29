import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/today/widgets/timer_tile.dart';
import 'package:disciline/features/today/widgets/today_hero.dart';
import 'package:disciline/features/today/widgets/today_row.dart';
import 'package:disciline/features/trackers/tracker_editor_screen.dart';
import 'package:disciline/ui/charts/charts.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import 'today_harness.dart';

const FieldDefinition _count = FieldDefinition.number(id: 'f', name: 'n', unit: 'cups');
const FieldDefinition _done = FieldDefinition.yesNo(id: 'f', name: 'n');
const FieldDefinition _time = FieldDefinition.duration(id: 'f', name: 'n');

num _hero(WidgetTester tester) => tester
    .widget<RollingNumber>(
      find.descendant(of: find.byType(TodayHero), matching: find.byType(RollingNumber)),
    )
    .value;

Finder _figure(String text) => find.descendant(
  of: find.byType(TodayRow),
  matching: find.byWidgetPredicate((w) => w is RollingNumber && w.format(w.value) == text),
);

Future<List<Entry>> _entries(WidgetTester tester, DataHarness harness) async =>
    (await tester.runAsync(
      () => harness.repositories.entries.inRange(harness.services.today, harness.services.today),
    ))!;

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] no trackers: one line and the way to the first tracker', (
      tester,
    ) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const TodayScreen());
      expect(find.text(l10n.todayEmptyMessage), findsOneWidget);
      expect(find.byType(TodayHero), findsNothing);
      await tester.tap(find.text(l10n.todayCreateFirst));
      await settle(tester);
      expect(find.byType(TrackerEditorScreen), findsOneWidget);
    });

    testWidgets('[$language] nothing scheduled today', (tester) async {
      final harness = await openHarness(tester, language);
      // 10 December 2026 is a Thursday.
      await addNamed(
        tester,
        harness,
        'Gym',
        _done,
        schedule: const Schedule.weekdays(<int>{DateTime.monday}),
      );
      await pumpScreen(tester, harness, const TodayScreen());
      expect(find.text(l10n.todayNothingScheduled), findsOneWidget);
      expect(find.text(l10n.todayLogEntry), findsOneWidget);
      expect(find.text('Gym'), findsNothing);
    });

    testWidgets('[$language] an entry updates the row and the overall figure', (tester) async {
      final harness = await openHarness(tester, language);
      final tracker = await addNamed(tester, harness, 'Water', _count, goal: const Goal.atLeast(8));
      await addNamed(tester, harness, 'Read', _done);
      await pumpScreen(tester, harness, const TodayScreen());
      expect(_hero(tester), 0);
      expect(_figure('0 / 8'), findsOneWidget);

      await tester.runAsync(
        () => harness.services.entryService.log(
          trackerId: tracker.id,
          values: const <String, FieldValue>{'f': NumberValue(4)},
        ),
      );
      await settle(tester);
      expect(_hero(tester), 25);
      expect(_figure('4 / 8'), findsOneWidget);
      expect(tester.widget<ProgressTrack>(find.byType(ProgressTrack)).value, 0.5);

      await tester.tap(find.byType(AppToggle));
      await settle(tester);
      expect(_hero(tester), 75);
      await tester.tap(find.byType(AppToggle));
      await settle(tester);
      expect(_hero(tester), 25);
      expect(await _entries(tester, harness), hasLength(1));
    });

    testWidgets('[$language] the day rolls over at 05:00 while the app is open', (tester) async {
      final harness = await openHarness(tester, language);
      await addNamed(tester, harness, 'Water', _count, goal: const Goal.atLeast(8));
      harness.goTo(11, 4, 58);
      await pumpScreen(tester, harness, const TodayScreen());
      await tester.tap(find.bySemanticsLabel(l10n.todayAddOne('Water')));
      await settle(tester);
      expect(_figure('1 / 8'), findsOneWidget);
      expect(tester.widget<DayStrip>(find.byType(DayStrip)).date, LogicalDate(2026, 12, 10));

      harness.goTo(11, 5, 0);
      await tester.pump(const Duration(minutes: 1));
      await settle(tester);
      expect(tester.widget<DayStrip>(find.byType(DayStrip)).date, LogicalDate(2026, 12, 11));
      expect(_figure('0 / 8'), findsOneWidget);
      expect(_hero(tester), 0);
      expect(find.text(l10n.todayDelta('\u2066\u200E−13\u200E\u2069')), findsOneWidget);
    });

    testWidgets('[$language] start, pause and finish a timer, then undo', (tester) async {
      final harness = await openHarness(tester, language);
      await addNamed(tester, harness, 'Study', _time, goal: const Goal.atLeast(3600));
      await pumpScreen(tester, harness, const TodayScreen());
      expect(find.byType(TimerTile), findsNothing);

      await tester.tap(find.bySemanticsLabel(l10n.todayStartTimer('Study')));
      await settle(tester);
      expect(find.byType(TimerTile), findsOneWidget);
      expect(find.text(l10n.todayTimerRunning), findsOneWidget);
      expect(playedBy(harness), <FeedbackToken>[FeedbackToken.timerStart]);

      harness.clock.advance(const Duration(minutes: 30));
      await tester.tap(find.bySemanticsLabel(l10n.todayPause));
      await settle(tester);
      harness.clock.advance(const Duration(minutes: 10));
      expect(find.bySemanticsLabel(RegExp('00:30:00')), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.todayResume), findsOneWidget);

      await tester.tap(find.text(l10n.todayFinish));
      await settle(tester);
      expect(find.byType(TimerTile), findsNothing);
      expect(_figure('0:30 / 1:00'), findsOneWidget);
      expect(_hero(tester), 50);

      await tester.tap(find.text(l10n.actionUndo));
      await settle(tester);
      expect(_figure('0:00 / 1:00'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('00:30:00')), findsOneWidget);
    });
  }

  testWidgets('two fast taps both count in a once-a-day tracker; undo takes one back', (
    tester,
  ) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await addNamed(
      tester,
      harness,
      'Water',
      _count,
      goal: const Goal.atLeast(8),
      mode: EntryMode.once,
    );
    await pumpScreen(tester, harness, const TodayScreen());
    final add = find.bySemanticsLabel(l10n.todayAddOne('Water'));
    await tester.tap(add);
    await tester.tap(add);
    await settle(tester);
    expect(_figure('2 / 8'), findsOneWidget);
    expect(await _entries(tester, harness), hasLength(1));
    await tester.tap(find.text(l10n.actionUndo));
    await settle(tester);
    expect(_figure('1 / 8'), findsOneWidget);
  });

  testWidgets('opening a sheet takes the undo toast away', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await addNamed(tester, harness, 'Water', _count, goal: const Goal.atLeast(8));
    await pumpScreen(tester, harness, const TodayScreen());
    await tester.tap(find.bySemanticsLabel(l10n.todayAddOne('Water')));
    await settle(tester);
    expect(find.text(l10n.todayOneAdded('Water')), findsOneWidget);
    await tester.tap(find.text('Water'));
    await settle(tester);
    expect(find.text(l10n.todayOneAdded('Water')), findsNothing);
  });

  testWidgets('timers run side by side as a stack that a swipe turns', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    for (final name in <String>['Study', 'Run', 'Walk']) {
      await addNamed(tester, harness, name, _time, goal: const Goal.atLeast(3600));
    }
    await pumpScreen(tester, harness, const TodayScreen());
    String front() => tester.widget<TimerTile>(find.byType(TimerTile)).timer.name;
    for (final name in <String>['Study', 'Run', 'Walk']) {
      await tester.tap(find.bySemanticsLabel(l10n.todayStartTimer(name)));
      await settle(tester);
      expect(front(), name, reason: 'the newest comes in front, with no question');
      harness.clock.advance(const Duration(minutes: 5));
    }

    await tester.fling(find.byType(TimerTile), const Offset(0, -60), 800);
    await settle(tester);
    expect(front(), 'Run');
    await tester.fling(find.byType(TimerTile), const Offset(0, 60), 800);
    await settle(tester);
    expect(front(), 'Walk');

    // Finishing the front one logs it and brings the next one forward.
    await tester.tap(find.text(l10n.todayFinish));
    await settle(tester);
    expect(front(), 'Run');
    expect(await _entries(tester, harness), hasLength(1));
    expect(await tester.runAsync(harness.repositories.timers.all), hasLength(2));
    await tester.tap(find.text(l10n.actionUndo));
    await settle(tester);
    expect(front(), 'Walk');
  });

  testWidgets('tapping the running clock opens the timer view, with its discard', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await addNamed(tester, harness, 'Study', _time, goal: const Goal.atLeast(3600));
    await pumpScreen(tester, harness, const TodayScreen());
    await tester.tap(find.bySemanticsLabel(l10n.todayStartTimer('Study')));
    await settle(tester);
    await tester.tap(
      find.descendant(of: find.byType(TimerTile), matching: find.byType(RollingClock)),
    );
    await settle(tester);
    await tester.tap(find.text(l10n.entryTimerDiscard));
    await settle(tester);
    expect(find.byType(TimerTile), findsNothing);
    expect(await _entries(tester, harness), isEmpty);
  });

  testWidgets('meeting the last tracker plays the milestone cue once', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNamed(tester, harness, 'Read', _done);
    await pumpScreen(tester, harness, const TodayScreen());
    await tester.tap(find.byType(AppToggle));
    await settle(tester);
    expect(_hero(tester), 100);
    expect(playedBy(harness), <FeedbackToken>[FeedbackToken.toggleOn, FeedbackToken.milestone]);
  });

  testWidgets('a laptop puts the figures beside the list; large text does not overflow', (
    tester,
  ) async {
    final harness = await openHarness(tester, 'ar');
    await addNamed(tester, harness, 'ماء', _count, goal: const Goal.atLeast(8));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester, harness, const TodayScreen(), size: const Size(1280, 800));
    final hero = tester.getRect(find.byType(TodayHero));
    final row = tester.getRect(find.byType(TodayRow));
    expect(hero.top, lessThan(row.bottom));
    expect(row.right, lessThan(hero.left));
    expect(hero.right, lessThanOrEqualTo(1180));

    tester.view.physicalSize = const Size(320, 640);
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a session under a minute shows its seconds', (tester) async {
    for (final language in <String>['en', 'ar']) {
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      await addNamed(tester, harness, 'Study', _time, goal: const Goal.atLeast(3600));
      await pumpScreen(tester, harness, const TodayScreen());
      await tester.tap(find.bySemanticsLabel(l10n.todayStartTimer('Study')));
      await settle(tester);
      harness.clock.advance(const Duration(seconds: 10));
      await tester.tap(find.text(l10n.todayFinish));
      await settle(tester);
      expect(_figure('10'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(TodayRow), matching: find.text(l10n.unitSecondShort)),
        findsOneWidget,
      );
      expect(find.textContaining(l10n.todayAtLeast('\u20661:00\u2069')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a toast in the old language goes when the language changes', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await addNamed(tester, harness, 'Water', _count, goal: const Goal.atLeast(8));
    await pumpScreen(tester, harness, const TodayScreen());
    await tester.tap(find.bySemanticsLabel(l10n.todayAddOne('Water')));
    await settle(tester);
    expect(find.text(l10n.todayOneAdded('Water')), findsOneWidget);
    await tester.runAsync(
      () => harness.services.settings.update((s) => s.copyWith(languageCode: 'ar')),
    );
    await settle(tester);
    expect(find.text(l10n.todayOneAdded('Water')), findsNothing);
  });

  testWidgets('a week with few days stands as rings, a fuller one as a line', (tester) async {
    final harness = await openHarness(tester, 'en');
    await tester.runAsync(() => harness.addTracker());
    await tester.runAsync(() => harness.logHours(6));
    harness.goTo(11);
    await pumpScreen(tester, harness, const TodayScreen());
    expect(find.byType(WeekRings), findsOneWidget);
    expect(find.byType(AreaLineChart), findsNothing);

    await tester.pumpWidget(const SizedBox());
    harness.goTo(14);
    await pumpScreen(tester, harness, const TodayScreen());
    expect(find.byType(WeekRings), findsNothing);
    expect(find.byType(AreaLineChart), findsOneWidget);
  });
}
