import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/analytics/analytics_screen.dart';
import 'package:disciline/features/library/library_screen.dart';
import 'package:disciline/features/shell/widgets/shell_pager.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/trackers/trackers_screen.dart';
import 'package:disciline/ui/charts/charts.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../today/today_harness.dart';
import 'shell_harness.dart';

const double _step = 390 + ShellPager.gap;

double _left(WidgetTester tester, Type page) =>
    tester.getTopLeft(find.byType(page, skipOffstage: false)).dx;

ShellPagerController _pager(WidgetTester tester) =>
    tester.widget<ShellPager>(find.byType(ShellPager).first).controller;

/// A spot on Today with nothing on it.
const Offset _empty = Offset(250, 620);

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    testWidgets('[$language] pages follow the finger side by side, at full strength', (
      tester,
    ) async {
      final harness = await openHarness(tester, language);
      await addNamed(tester, harness, 'Read', const FieldDefinition.yesNo(id: 'f', name: 'n'));
      await pumpScreen(tester, harness, shell);
      final top = tester.getRect(find.byType(GlassTopBar));

      final finger = await tester.startGesture(_empty);
      await finger.moveBy(const Offset(-40, 0));
      await tester.pump();
      final before = _left(tester, TodayScreen);
      await finger.moveBy(const Offset(-120, 0));
      await tester.pump();
      expect(_left(tester, TodayScreen), closeTo(before - 120, 0.5));
      // The timeline is to the right in both languages, a thin gap away.
      expect(_left(tester, FakeTimeline), closeTo(_left(tester, TodayScreen) + _step, 0.5));
      for (final page in <Type>[TodayScreen, FakeTimeline]) {
        final fades = tester.widgetList<Opacity>(
          find.ancestor(of: find.byType(page), matching: find.byType(Opacity)),
        );
        expect(fades.where((o) => o.opacity < 1), isEmpty, reason: '$page');
      }
      // The bars stand still, and the bar below reads the finger.
      expect(tester.getRect(find.byType(GlassTopBar)), top);
      expect(_pager(tester).position, closeTo(-_left(tester, TodayScreen) / _step, 0.01));

      // Back the other way without letting go.
      await finger.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(_left(tester, TodayScreen), closeTo(before - 20, 0.5));
      await finger.moveBy(const Offset(-260, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await finger.up();
      await settle(tester);
      expect(_left(tester, FakeTimeline), 0);
      expect(find.byType(TodayScreen), findsNothing);
      expect(playedBy(harness), <FeedbackToken>[FeedbackToken.selection]);
    });

    testWidgets('[$language] a far tab slides straight in', (tester) async {
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, shell);
      await tester.tap(tabNamed(l10n.shellTabLibrary));
      await tester.pump();
      var last = -0.1;
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        // Only these two, neighbours for the length of the slide.
        expect(find.byType(FakeTimeline, skipOffstage: false), findsNothing);
        expect(find.byType(AnalyticsScreen, skipOffstage: false), findsNothing);
        if (find.byType(LibraryScreen).evaluate().isNotEmpty) {
          expect(_left(tester, LibraryScreen) - _left(tester, TodayScreen), closeTo(_step, 0.5));
        }
        // The mark on the bar still runs the whole way.
        expect(_pager(tester).position, greaterThan(last));
        last = _pager(tester).position;
      }
      expect(last, inExclusiveRange(0.3, 3.1));
      await settle(tester);
      expect(_left(tester, LibraryScreen), 0);
      expect(_pager(tester).position, 3);

      // And back, by the back button.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(AnalyticsScreen, skipOffstage: false), findsNothing);
      await settle(tester);
      expect(_left(tester, TodayScreen), 0);
    });
  }

  testWidgets('a flick turns the page, a short slow drag does not', (tester) async {
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, shell);
    await tester.flingFrom(_empty, const Offset(-90, 0), 1200);
    await settle(tester);
    expect(_left(tester, FakeTimeline), 0);

    await tester.timedDragFrom(_empty, const Offset(90, 0), const Duration(seconds: 1));
    await settle(tester);
    expect(_left(tester, FakeTimeline), 0);
  });

  testWidgets('the row gives way a little at its ends and comes back', (tester) async {
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, shell);
    final finger = await tester.startGesture(_empty);
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(200, 0));
    await tester.pump();
    expect(_left(tester, TodayScreen), inExclusiveRange(20, 110));
    await finger.up();
    await settle(tester);
    expect(_left(tester, TodayScreen), 0);
    expect(playedBy(harness), isEmpty);
  });

  testWidgets('a finger catches a slide half way, and a tap turns it round', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, shell);
    await tester.tap(tabNamed(l10n.shellTabLibrary));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final caught = _pager(tester).position;
    await tester.tap(tabNamed(l10n.tabToday));
    await tester.pump();
    expect(_pager(tester).position, closeTo(caught, 0.35), reason: 'no jump');
    await settle(tester);
    expect(_left(tester, TodayScreen), 0);
    expect(_pager(tester).position, 0);

    await tester.tap(tabNamed(l10n.shellTabTimeline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    // The page that is coming in is the one that takes the finger.
    final finger = await tester.startGesture(const Offset(380, 620));
    await finger.moveBy(const Offset(40, 0));
    await tester.pump();
    final held = _pager(tester).position;
    await tester.pump(const Duration(milliseconds: 100));
    expect(_pager(tester).position, held);
    await finger.up();
    await settle(tester);
    expect(_pager(tester).position, _pager(tester).page.value);
  });

  testWidgets('scrolling down does not turn the page, even at a slant', (tester) async {
    final harness = await openHarness(tester, 'en');
    for (var i = 0; i < 12; i++) {
      await addNamed(tester, harness, 'T$i', const FieldDefinition.yesNo(id: 'f', name: 'n'));
    }
    await pumpScreen(tester, harness, shell);
    final finger = await tester.startGesture(const Offset(200, 600));
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(-4, -10));
    }
    await tester.pump();
    expect(_left(tester, TodayScreen), 0);
    await finger.up();
    await settle(tester);
    expect(_left(tester, TodayScreen), 0);
  });

  testWidgets('the edges belong to the system back gesture', (tester) async {
    final harness = await openHarness(tester, 'en');
    tester.view.systemGestureInsets = const FakeViewPadding(left: 24, right: 24);
    await pumpScreen(tester, harness, shell);
    await tester.dragFrom(const Offset(380, 620), const Offset(-250, 0));
    await settle(tester);
    expect(_left(tester, TodayScreen), 0);
    await tester.dragFrom(const Offset(350, 620), const Offset(-250, 0));
    await settle(tester);
    expect(_left(tester, FakeTimeline), 0);
  });

  group('horizontal controls keep their touches:', () {
    Future<DataHarness> ready(WidgetTester tester) async {
      final harness = await openHarness(tester, 'en');
      final tracker = await addNamed(
        tester,
        harness,
        'Water',
        const FieldDefinition.number(id: 'f', name: 'n'),
        goal: const Goal.atLeast(8),
      );
      // Five days, so that Today and Analytics draw their line.
      await tester.runAsync(() async {
        for (final day in <int>[11, 12, 13, 14]) {
          harness.goTo(day);
          await harness.services.entryService.log(
            trackerId: tracker.id,
            values: const <String, FieldValue>{'f': NumberValue(3)},
          );
        }
      });
      await pumpScreen(tester, harness, shell);
      return harness;
    }

    Future<void> dragOn(WidgetTester tester, Finder control, Type page) async {
      await tester.drag(control, const Offset(-150, 0), warnIfMissed: false);
      await settle(tester);
      expect(_left(tester, page), 0, reason: '$control');
    }

    testWidgets('a chart', (tester) async {
      await ready(tester);
      await dragOn(tester, find.byType(AreaLineChart), TodayScreen);
    });

    testWidgets('a heat map, but not what stands beside it', (tester) async {
      final read = <LogicalDate>[];
      final pager = ShellPagerController(vsync: tester, count: 2);
      addTearDown(pager.dispose);
      final heatmap = CalendarHeatmap(
        first: LogicalDate(2026, 9, 6),
        last: LogicalDate(2026, 12, 10),
        today: LogicalDate(2026, 12, 10),
        days: const <LogicalDate, HeatmapDay>{},
        color: const Color(0xFF62D2A2),
        semanticLabel: 'year',
        dayLabel: (date) => '$date',
        valueLabel: (_) => 'nothing',
        monthLabel: (date) => '${date.month}',
        onSelected: (date) => read.addAll(<LogicalDate>[?date]),
      );
      final harness = await openHarness(tester, 'en');
      await pumpScreen(
        tester,
        harness,
        ShellPager(
          controller: pager,
          builder: (_, page) => page == 0
              ? ColoredBox(
                  color: AppColors.black,
                  child: Column(children: <Widget>[heatmap]),
                )
              : const SizedBox.expand(),
        ),
      );
      await tester.drag(find.byType(CalendarHeatmap), const Offset(-120, 0));
      await settle(tester);
      expect(pager.position, 0);
      expect(read.toSet().length, greaterThan(1), reason: 'the finger ran over days');
      await tester.dragFrom(const Offset(300, 700), const Offset(-250, 0));
      await settle(tester);
      expect(pager.position, 1);
    });

    testWidgets('the day strip has none, so a swipe on it turns the page', (tester) async {
      await ready(tester);
      await tester.drag(find.byType(DayStrip), const Offset(-250, 0));
      await settle(tester);
      expect(_left(tester, FakeTimeline), 0);
    });

    testWidgets('a swipe row and a segmented control', (tester) async {
      await ready(tester);
      await tester.tap(tabNamed(stringsOf('en').shellTabLibrary));
      await settle(tester);
      await dragOn(tester, find.byWidgetPredicate((w) => w is SegmentedControl), TrackersScreen);
      await tester.tap(find.text(stringsOf('en').trackersFilterActive).first);
      await settle(tester);
      await dragOn(tester, find.byType(SwipeActionRow), TrackersScreen);
    });

    testWidgets('a row lifted to be moved', (tester) async {
      final harness = await ready(tester);
      await addNamed(tester, harness, 'Read', const FieldDefinition.yesNo(id: 'f', name: 'n'));
      await tester.tap(tabNamed(stringsOf('en').shellTabLibrary));
      await settle(tester);
      final finger = await tester.startGesture(tester.getCenter(find.text('Water')));
      await tester.pump(const Duration(milliseconds: 500));
      await finger.moveBy(const Offset(-150, 20));
      await tester.pump();
      expect(_left(tester, TrackersScreen), 0);
      await finger.up();
      await settle(tester);
      expect(_left(tester, TrackersScreen), 0);
    });
  });

  testWidgets('reduced motion: the finger still leads, a tap switches at once', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await tester.runAsync(
      () => harness.services.settings.update((s) => s.copyWith(motion: MotionPreference.reduced)),
    );
    await pumpScreen(tester, harness, shell);
    await tester.tap(tabNamed(l10n.tabAnalytics));
    await tester.pump();
    expect(_pager(tester).position, 2);
    expect(_left(tester, AnalyticsScreen), 0);
    await settle(tester);
    await tester.tap(tabNamed(l10n.tabToday));
    await settle(tester);

    final finger = await tester.startGesture(_empty);
    await finger.moveBy(const Offset(-40, 0));
    await finger.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(_left(tester, TodayScreen), lessThan(-90));
    await finger.up();
    await settle(tester);
    expect(_left(tester, TodayScreen), 0);
  });

  testWidgets('pages off the screen neither tick nor speak, and keep their scroll', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    for (var i = 0; i < 14; i++) {
      await addNamed(tester, harness, 'T$i', const FieldDefinition.yesNo(id: 'f', name: 'n'));
    }
    await pumpScreen(tester, harness, shell);
    await tester.drag(find.byType(TodayScreen), const Offset(0, -200));
    await settle(tester);
    double scrolled() => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(TodayScreen, skipOffstage: false),
                matching: find.byType(Scrollable, skipOffstage: false),
                skipOffstage: false,
              )
              .first,
        )
        .position
        .pixels;
    final at = scrolled();
    expect(at, greaterThan(100));
    await tester.tap(tabNamed(l10n.shellTabTimeline));
    await settle(tester);
    final today = tester.element(find.byType(TodayScreen, skipOffstage: false));
    expect(TickerMode.valuesOf(today).enabled, isFalse);
    expect(find.bySemanticsLabel(RegExp('T0')), findsNothing);
    await tester.tap(tabNamed(l10n.tabToday));
    await settle(tester);
    expect(scrolled(), at);
  });
}
