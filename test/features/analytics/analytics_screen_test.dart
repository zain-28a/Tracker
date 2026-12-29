import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:disciline/features/analytics/analytics_screen.dart';
import 'package:disciline/features/analytics/tracker_detail_screen.dart';
import 'package:disciline/features/analytics/widgets/day_curve_chart.dart';
import 'package:disciline/features/analytics/widgets/period_bar.dart';
import 'package:disciline/ui/charts/charts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../../support/test_app.dart';

/// Two trackers in one category, one without a goal, over two weeks. Today is
/// Thursday 17 December.
Future<(DataHarness, List<TrackerScorer>)> _data(WidgetTester tester, String language) async {
  tester.view
    ..physicalSize = const Size(390, 2400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return (await tester.runAsync(() async {
    final data = await DataHarness.open(settings: AppSettings(languageCode: language));
    data.goTo(17);
    final a = trackerWith(id: 'a', categoryId: 'c');
    final b = trackerWith(id: 'b', categoryId: 'c', goal: const Goal.atMost(3600));
    final free = trackerWith(id: 'free', goal: const Goal.none());
    await data.repositories.categories.save(
      Category(id: 'c', name: 'Learning', createdAt: fixtureInstant, updatedAt: fixtureInstant),
    );
    await data.repositories.trackers.saveAll(<Tracker>[a, b, free]);
    final entries = <Entry>[
      minutesOn(a, dec(8), 30),
      minutesOn(b, dec(9), 60),
      minutesOn(a, dec(14), 60),
      minutesOn(a, dec(15), 45),
      minutesOn(b, dec(15), 120),
      minutesOn(a, dec(17), 20),
    ];
    await data.repositories.entries.saveAll(entries);
    return (
      data,
      <TrackerScorer>[
        for (final t in <Tracker>[a, b]) TrackerScorer(tracker: t, entries: entries),
      ],
    );
  }))!;
}

/// Lets the database answer and the motion finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

String _percent(double? value) => '${(value! * 100).round()}%';

void main() {
  const words = <String, Map<String, String>>{
    'en': <String, String>{
      'week': 'This week',
      'previous': 'Previous week',
      'next': 'Next week',
      'back': 'Back to this week',
      'range': '6–12 December',
      'day': 'Day',
      'today': 'Today',
      'month': 'Month',
      'december': 'December 2026',
      'showAll': 'Show all',
      'gone': 'This tracker no longer exists.',
      'empty': 'Create a tracker',
    },
    'ar': <String, String>{
      'week': 'هذا الأسبوع',
      'previous': 'الأسبوع السابق',
      'next': 'الأسبوع التالي',
      'back': 'العودة إلى هذا الأسبوع',
      'range': '6–12 ديسمبر',
      'day': 'يوم',
      'today': 'اليوم',
      'month': 'شهر',
      'december': 'ديسمبر 2026',
      'showAll': 'عرض الكل',
      'gone': 'لم يعد هذا المتتبع موجودًا.',
      'empty': 'إنشاء متتبع',
    },
  };

  for (final MapEntry(key: language, value: w) in words.entries) {
    group(language, () {
      testWidgets('moves between periods and lengths with the right numbers', (tester) async {
        final handle = tester.ensureSemantics();
        final (data, scorers) = await _data(tester, language);
        await pumpApp(tester, const AnalyticsScreen(), services: data.services);
        await _settle(tester);

        expect(find.text(w['week']!), findsOneWidget);
        final week = _percent(Adherence.ofPeriod(scorers, dec(13), dec(17)));
        expect(find.bySemanticsLabel(week), findsWidgets);

        await tester.tap(find.bySemanticsLabel(w['next']!));
        await _settle(tester);
        expect(find.text(w['week']!), findsOneWidget, reason: 'the future is not open');

        await tester.tap(find.bySemanticsLabel(w['previous']!));
        await _settle(tester);
        // The reports tile further down names the same week.
        expect(
          find.descendant(of: find.byType(PeriodBar), matching: find.text(w['range']!)),
          findsOneWidget,
        );
        final before = _percent(Adherence.ofPeriod(scorers, dec(6), dec(12)));
        expect(find.bySemanticsLabel(before), findsWidgets);

        await tester.tap(find.text(w['back']!));
        await _settle(tester);
        expect(find.text(w['week']!), findsOneWidget);

        await tester.tap(find.bySemanticsLabel(w['day']!));
        await _settle(tester);
        expect(find.text(w['today']!), findsOneWidget);
        expect(find.bySemanticsLabel(_percent(Adherence.ofDay(scorers, dec(17)))), findsWidgets);
        // A day is told by the line of its hours, not by rings.
        expect(find.byType(DayCurveChart), findsOneWidget);
        expect(find.byType(WeekRings), findsNothing);

        await tester.tap(find.bySemanticsLabel(w['month']!));
        await _settle(tester);
        expect(find.text(w['december']!), findsOneWidget);
        expect(
          find.bySemanticsLabel(_percent(Adherence.ofPeriod(scorers, dec(1), dec(17)))),
          findsWidgets,
        );
        handle.dispose();
      });

      testWidgets('a category opens in place and leads to a tracker', (tester) async {
        final (data, scorers) = await _data(tester, language);
        await pumpApp(tester, const AnalyticsScreen(), services: data.services);
        await _settle(tester);

        expect(find.text('Tracker a'), findsNothing);
        await tester.tap(find.text('Learning'));
        await _settle(tester);
        expect(find.text('Tracker a'), findsOneWidget);
        final own = _percent(scorers.first.adherence(dec(13), dec(17)));
        expect(find.textContaining(own), findsWidgets);

        await tester.tap(find.text('Tracker a'));
        await _settle(tester);
        expect(find.byType(TrackerDetailScreen), findsOneWidget);

        await tester.leavePage();
        await _settle(tester);
        await tester.tap(find.text('Learning'));
        await _settle(tester);
        expect(find.text('Tracker a'), findsNothing);
      });

      testWidgets('choosing a bar shows the entries behind it', (tester) async {
        final (data, _) = await _data(tester, language);
        await pumpApp(tester, const TrackerDetailScreen(trackerId: 'a'), services: data.services);
        await _settle(tester);
        expect(find.textContaining('17 '), findsWidgets);

        // Tuesday is the third of seven bars.
        final chart = tester.getRect(find.byType(BarChart));
        await tester.tapAt(Offset(chart.left + 30 + (chart.width - 30) * 2.5 / 7, chart.center.dy));
        await _settle(tester);
        expect(find.text(w['showAll']!), findsOneWidget);
        final rows = find.textContaining(language == 'ar' ? 'ديسمبر' : 'December');
        // The chart's caption clears after a while; the choice stays.
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text(w['showAll']!), findsOneWidget);
        expect(tester.widgetList(rows).length, 3, reason: 'period, list header and one entry');

        await tester.tap(find.text(w['showAll']!));
        await _settle(tester);
        expect(find.text(w['showAll']!), findsNothing);
      });

      testWidgets('without trackers there is one thing to do', (tester) async {
        final data = await tester.runAsync(
          () => DataHarness.open(settings: AppSettings(languageCode: language)),
        );
        await pumpApp(tester, const AnalyticsScreen(), services: data!.services);
        await _settle(tester);
        expect(find.text(w['empty']!), findsOneWidget);
      });

      testWidgets('a deleted tracker says so', (tester) async {
        final (data, _) = await _data(tester, language);
        await tester.runAsync(() => data.services.trackerService.delete('a'));
        await pumpApp(tester, const TrackerDetailScreen(trackerId: 'a'), services: data.services);
        await _settle(tester);
        expect(find.text(w['gone']!), findsOneWidget);
      });
    });
  }
}

extension on WidgetTester {
  /// Leaves the page on top, whatever its back button looks like.
  Future<void> leavePage() async => state<NavigatorState>(find.byType(Navigator).first).pop();
}
