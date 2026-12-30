import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/insights/insights.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/screen_time/screen_time.dart';
import 'package:disciline/features/analytics/analytics_screen.dart';
import 'package:disciline/features/analytics/logic/analytics_period.dart';
import 'package:disciline/features/analytics/logic/analytics_report.dart';
import 'package:disciline/features/screen_time/screen_time_controller.dart';
import 'package:disciline/features/screen_time/screen_time_screen.dart';
import 'package:disciline/features/screen_time/screen_time_section.dart';
import 'package:disciline/features/screen_time/screen_time_tile.dart';
import 'package:disciline/features/settings/settings_screen.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/today/widgets/today_hero.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/fake_screen_time.dart';
import '../../support/test_app.dart';

// The harness of the data tests stands at noon on 10 December 2026.
DateTime at(int date, int hour, [int minute = 0]) => DateTime(2026, 12, date, hour, minute);
LogicalDate day(int date) => LogicalDate(2026, 12, date);

const AppSettings limited = AppSettings(screenTimeEnabled: true, screenTimeLimitMinutes: 60);

/// Two hours of video on the 9th and half an hour of chat on the 10th, with a
/// first use on the 8th so that the history reaches back.
FakeScreenTime filled() => FakeScreenTime()
  ..use('video', at(7, 6), at(7, 7))
  ..use('video', at(8, 6), at(8, 7))
  ..use('video', at(9, 10), at(9, 12))
  ..use('chat', at(10, 9), at(10, 9, 30));

void main() {
  test('off by default, kept, and the switch is not taken from a file', () {
    expect(const AppSettings().screenTimeEnabled, isFalse);
    expect(const AppSettings().screenTimeLimitMinutes, isNull);
    expect(AppSettings.fromMap(limited.toMap()), limited);
    expect(limited.takenOverFrom(const AppSettings()).screenTimeEnabled, isFalse);
    expect(limited.copyWith(noScreenTimeLimit: true).screenTimeLimitMinutes, isNull);
  });

  group('the records', () {
    test('nothing is read while off or without access', () async {
      final source = filled();
      final off = await DataHarness.open(screenTime: source);
      await off.services.screenTime.start();
      expect(source.reads, 0);
      expect(await off.services.screenTime.days(), isEmpty);

      source.access = false;
      final refused = await DataHarness.open(settings: limited, screenTime: source);
      await refused.services.screenTime.start();
      expect(refused.services.screenTime.status, ScreenTimeStatus.needsPermission);
      expect(source.reads, 0);
      expect(await refused.services.screenTime.days(), isEmpty);
    });

    test('a limit set today leaves the past alone', () async {
      final harness = await DataHarness.open(settings: limited, screenTime: filled());
      await harness.services.screenTime.start();
      final days = await harness.services.screenTime.days();
      expect(days.map((d) => (d.day.day, d.total.inMinutes, d.limit?.inMinutes)), [
        (8, 60, null),
        (9, 120, null),
        (10, 30, 60),
      ]);
    });

    test('a past day keeps its total and limit when the history is gone', () async {
      final source = filled();
      final harness = await DataHarness.open(settings: limited, screenTime: source);
      final screen = harness.services.screenTime;
      await screen.start();
      // Away until the 12th: the 10th and 11th are read with the limit in force.
      source
        ..use('video', at(10, 20), at(10, 21))
        ..use('video', at(11, 8), at(11, 11));
      harness.goTo(12);
      await screen.refresh();
      final days = await screen.days();
      expect(days.map((d) => (d.day.day, d.total.inMinutes, d.limit?.inMinutes, d.isFinal)), [
        (8, 60, null, true),
        (9, 120, null, true),
        (10, 90, 60, true),
        (11, 180, 60, true),
      ]);

      source.history.clear();
      await harness.services.settings.update((s) => s.copyWith(screenTimeLimitMinutes: 600));
      await screen.refresh();
      expect(await screen.days(), days);
    });

    test('a change of the limit holds from today, and off takes it from today', () async {
      final harness = await DataHarness.open(settings: limited, screenTime: filled());
      final screen = harness.services.screenTime;
      await screen.start();
      await harness.services.settings.update((s) => s.copyWith(screenTimeLimitMinutes: 15));
      await screen.refresh();
      expect(screen.today!.isOver, isTrue);
      await harness.services.settings.update((s) => s.copyWith(screenTimeEnabled: false));
      await screen.refresh();
      expect(screen.status, ScreenTimeStatus.off);
      expect((await screen.days()).last.limit, isNull);
    });

    test('a day the history does not reach the start of is not kept', () async {
      final source = FakeScreenTime()..use('video', at(9, 10), at(9, 12));
      final harness = await DataHarness.open(settings: limited, screenTime: source);
      await harness.services.screenTime.start();
      expect(await harness.services.screenTime.days(), isEmpty);
    });

    test('apps without a visible name are taken together, and errors are survived', () async {
      final source = filled()..use('hidden', at(10, 10), at(10, 10, 5));
      final harness = await DataHarness.open(settings: limited, screenTime: source);
      final screen = harness.services.screenTime;
      await screen.start();
      expect(screen.apps.map((a) => (a.name, a.time.inMinutes)), [('Chat', 30), (null, 5)]);
      source.failure = StateError('no');
      await screen.refresh();
      expect(screen.status, ScreenTimeStatus.failed);
      expect(screen.apps, isEmpty);
      expect((await screen.days()).last.day, day(10));
    });
  });

  test('analytics and comparisons count the limit like a goal', () {
    final days = <ScreenDay>[
      ScreenDay(day: day(8), total: const Duration(hours: 9)),
      ScreenDay(day: day(9), total: const Duration(hours: 2), limit: const Duration(hours: 1)),
    ];
    final report = AnalyticsReport.build(
      period: AnalyticsPeriod.containing(PeriodKind.week, day(9)),
      today: day(10),
      trackers: const <Tracker>[],
      categories: const <Category>[],
      entries: const <Entry>[],
      screenDays: days,
    );
    expect(report.adherence, 0.5);
    expect(report.hasGoals, isTrue);
    expect(report.categories, isEmpty);
    final summary = SpanSummary.of(
      const <TrackerHistory>[],
      DateSpan.weekOf(day(9)),
      day(10),
      also: screenScorer(days),
    )!;
    expect((summary.adherence, summary.scoredDays), (0.5, 1));
  });

  group('screens', () {
    Future<AppServices> pump(
      WidgetTester tester,
      Widget child,
      FakeScreenTime source, {
      String language = 'en',
      AppSettings settings = limited,
    }) async {
      final services = await pumpApp(
        tester,
        child,
        services: testServices(
          settings: settings.copyWith(languageCode: language),
          screenTime: source,
        ),
      );
      await tester.pumpAndSettle();
      return services;
    }

    // The clock of the widget tests stands at 19:00 on 28 December 2026.
    FakeScreenTime week() => FakeScreenTime()
      ..use('video', at(26, 6), at(26, 7))
      ..use('video', at(27, 10), at(27, 12))
      ..use('chat', at(28, 9), at(28, 10, 30));

    Widget scrolled(Widget child) => SingleChildScrollView(child: child);

    for (final language in <String>['en', 'ar']) {
      final over = language == 'en' ? 'Over the' : 'تجاوزت الحد';
      for (final size in <Size>[const Size(360, 800), const Size(1280, 800)]) {
        testWidgets('the week in $language at ${size.width.round()}', (tester) async {
          tester.view
            ..physicalSize = size
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await pump(tester, const ScreenTimeScreen(), week(), language: language);
          expect(tester.takeException(), isNull);
          expect(find.textContaining(over), findsWidgets);
          expect(find.text('Chat'), findsOneWidget);
        });
      }

      testWidgets('Today shows the line and counts the limit ($language)', (tester) async {
        await pump(tester, const TodayScreen(), week(), language: language);
        expect(find.byType(ScreenTimeTile), findsOneWidget);
        expect(find.textContaining(over), findsOneWidget);
        // 90 minutes against 60, and nothing else to do that day.
        final hero = tester.widget<TodayHero>(find.byType(TodayHero));
        expect(hero.week.last.value, closeTo(2 / 3, 1e-9));
      });

      testWidgets('Analytics shows the tile without any tracker ($language)', (tester) async {
        await pump(tester, const AnalyticsScreen(), week(), language: language);
        expect(find.byType(ScreenTimeTile), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a refusal explains restricted settings ($language)', (tester) async {
        final source = week()..access = false;
        await pump(tester, scrolled(const ScreenTimeSection()), source, language: language);
        await tester.tap(find.text(language == 'en' ? 'Open usage access' : 'فتح إذن الاستخدام'));
        await tester.tap(find.text(language == 'en' ? 'App info' : 'معلومات التطبيق'));
        await tester.pumpAndSettle();
        expect((source.accessPages, source.infoPages, source.reads), (1, 1, 0));
      });
    }

    testWidgets('switching on and setting the limit', (tester) async {
      final source = week();
      final services = await pump(
        tester,
        scrolled(const ScreenTimeSection()),
        source,
        settings: const AppSettings(),
      );
      expect(source.reads, 0);
      await tester.tap(find.byType(AppToggle));
      await tester.pumpAndSettle();
      expect(services.settings.value.screenTimeEnabled, isTrue);
      expect(services.settings.value.screenTimeLimitMinutes, isNull);
      await tester.tap(find.byType(AppToggle).last);
      await tester.pumpAndSettle();
      expect(services.settings.value.screenTimeLimitMinutes, ScreenTimeSection.defaultLimit);
      expect(find.byType(ValueStepper), findsOneWidget);
    });

    testWidgets('return to the app reads again', (tester) async {
      final source = week();
      await pump(tester, scrolled(const ScreenTimeTile()), source);
      final before = source.reads;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(source.reads, greaterThan(before));
    });

    testWidgets('nothing of it in Settings where there is no history', (tester) async {
      await pump(tester, const SettingsScreen(), week()..isSupported = false);
      expect(find.byType(ScreenTimeSection), findsNothing);
    });

    testWidgets('nothing of it on Today where there is no history', (tester) async {
      await pump(tester, const TodayScreen(), week()..isSupported = false);
      expect(find.byType(ScreenTimeTile), findsNothing);
    });
  });
}
