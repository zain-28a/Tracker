import 'package:disciline/core/error_detail.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/health/health_data.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:disciline/domain/screen_time/screen_time.dart';
import 'package:disciline/features/auto_fill/auto_filler.dart';
import 'package:disciline/features/analytics/tracker_detail_screen.dart';
import 'package:disciline/features/entry/entry_form.dart';
import 'package:disciline/features/entry/time_range_draft.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/trackers/editor/editor_draft.dart';
import 'package:disciline/features/trackers/editor/editor_templates.dart';
import 'package:disciline/features/trackers/tracker_editor_screen.dart';
import 'package:disciline/l10n/app_localizations_en.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../../support/fake_health.dart';
import '../../support/fake_screen_time.dart';
import '../today/today_harness.dart' show pumpScreen, settle, stringsOf;

// The harness stands at noon on 10 December 2026.
DateTime at(int day, int hour, [int minute = 0]) => DateTime(2026, 12, day, hour, minute);

FakeScreenTime usage() => FakeScreenTime()
  ..use('video', at(8, 6), at(8, 7))
  ..use('video', at(9, 10), at(9, 12))
  ..use('chat', at(10, 9), at(10, 9, 30));

FakeHealth nights() => FakeHealth()
  ..grant = (sleep: true, heart: true)
  ..recordedSleep = SleepData(sessions: <HealthSpan>[HealthSpan(at(9, 23), at(10, 7))]);

/// The tracker the editor makes of an example.
Future<Tracker> addTemplate(DataHarness h, EditorTemplate template) {
  final blank = EditorDraft.of(h.services.trackerService.draft(), today: h.services.today);
  return h.services.trackerService.save(
    template.fill(blank, AppLocalizationsEn(), h.services.ids).build(),
  );
}

/// Lets the streams deliver and the filler write.
Future<void> rest(DataHarness h) async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await h.services.autoFill.settled();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Map<int, FieldValue?>> valuesOf(DataHarness h, Tracker tracker) async => {
    for (final entry in await h.repositories.entries.forTracker(tracker.id))
      entry.day.day: entry.values[tracker.primaryFieldId],
  };

  test('the two examples count by themselves', () async {
    final h = await DataHarness.open(
      settings: const AppSettings(screenTimeEnabled: true, healthEnabled: true),
      screenTime: usage(),
      health: nights(),
    );
    final phone = await addTemplate(h, EditorTemplate.phone);
    final sleep = await addTemplate(h, EditorTemplate.sleep);
    h.services.autoFill.start();
    await h.services.screenTime.start();
    await rest(h);

    expect(await valuesOf(h, phone), {
      9: const DurationValue(Duration(hours: 2)),
      10: const DurationValue(Duration(minutes: 30)),
    });
    expect(await valuesOf(h, sleep), {9: TimeRangeValue(start: at(9, 23), end: at(10, 7))});

    // The night is scored by the goal of 7 to 9 hours.
    final entries = await h.repositories.entries.forTracker(sleep.id);
    final day = TrackerScorer(tracker: sleep, entries: entries).on(dec(9));
    expect(day.score, 1);

    // Back in the app later: the same entries, brought up to date.
    (h.services.screenTimeSource as FakeScreenTime).use('chat', at(10, 13), at(10, 14));
    h.goTo(10, 15);
    await h.services.screenTime.refresh();
    await rest(h);
    expect((await valuesOf(h, phone))[10], const DurationValue(Duration(minutes: 90)));
    expect(await h.repositories.entries.forTracker(phone.id), hasLength(2));
  });

  test('without a linked tracker no sleep is read for it', () async {
    final health = nights();
    final h = await DataHarness.open(
      settings: const AppSettings(healthEnabled: true),
      health: health,
    );
    await h.addTracker();
    h.services.autoFill.start();
    await rest(h);
    expect(health.reads, 0);
  });

  test('linking switches reading on, asks, and fills', () async {
    final health = nights()..grant = (sleep: false, heart: false);
    final screen = usage()..access = false;
    final h = await DataHarness.open(health: health, screenTime: screen);
    final filler = h.services.autoFill..start();
    final phone = await h.services.trackerService.save(
      trackerWith(id: 'p').copyWith(icon: 'phone'),
    );
    final sleep = await h.services.trackerService.save(
      trackerWith(id: 's', type: FieldType.timeRange).copyWith(name: 'النوم'),
    );
    final study = await h.services.trackerService.save(trackerWith(id: 'x'));
    await rest(h);
    expect(filler.suggestionFor(phone), AutoFillSource.screenTime);
    expect(filler.suggestionFor(sleep), AutoFillSource.sleep);
    expect(filler.suggestionFor(study), isNull);

    await filler.link(sleep, AutoFillSource.sleep);
    await rest(h);
    expect(health.requests, 1);
    expect((await valuesOf(h, sleep)).keys, [9]);

    await filler.link(phone, AutoFillSource.screenTime);
    await rest(h);
    expect(screen.accessPages, 1);
    expect(filler.statusOf(AutoFillSource.screenTime), AutoFillStatus.blocked);
    expect(await valuesOf(h, phone), isEmpty);

    // Allowed on the page of the system, and back.
    screen.access = true;
    await h.services.screenTime.refresh();
    await rest(h);
    expect((await valuesOf(h, phone)).keys.toSet(), {9, 10});
  });

  test('a watch that sent nothing is told from a broken reading', () async {
    final health = nights()..recordedSleep = const SleepData();
    final h = await DataHarness.open(
      settings: const AppSettings(healthEnabled: true),
      health: health,
    );
    final sleep = await addTemplate(h, EditorTemplate.sleep);
    final filler = h.services.autoFill..start();
    await rest(h);
    expect(filler.statusOf(AutoFillSource.sleep), AutoFillStatus.empty);
    expect(await valuesOf(h, sleep), isEmpty);

    health.failure = PlatformException(
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'text that could hold anything',
      details: <String, Object?>{'exception': 'a.b.Oops', 'healthConnectErrorCode': 7},
    );
    await filler.sleep!.refresh();
    expect(filler.statusOf(AutoFillSource.sleep), AutoFillStatus.blocked);
    expect(filler.sleep!.errorDetails, 'sleep: RATE_LIMIT_EXCEEDED · a.b.Oops · 7');
  });

  test('error details hold codes and class names, never a message', () {
    expect(
      errorDetail(PlatformException(code: 'failed', message: 'SecurityException')),
      'failed · SecurityException',
    );
    expect(errorDetail(PlatformException(code: 'x', message: 'slept 7 hours')), 'x');
    expect(errorDetail(StateError('secret')), 'StateError');
  });

  test('the daily limit steps back on a day the linked tracker was scored', () {
    final tracker = trackerWith(goal: const Goal.atMost(3600))
        .copyWith(autoFill: AutoFillSource.screenTime);
    final scorer = TrackerScorer(
      tracker: tracker,
      entries: <Entry>[minutesOn(tracker, dec(9), 120)],
    );
    final days = <ScreenDay>[
      for (final day in <int>[8, 9])
        ScreenDay(day: dec(day), total: const Duration(hours: 2), limit: const Duration(hours: 1)),
    ];
    final limit = screenScorer(days, beside: <TrackerScorer>[scorer])!;
    expect(limit.on(dec(8)).score, 0.5);
    expect(limit.on(dec(9)).hasData, isFalse);
    expect(screenScorer(days.skip(1), beside: <TrackerScorer>[scorer]), isNull);
    // A tracker that only looks the same does not push it aside.
    final own = TrackerScorer(
      tracker: trackerWith(goal: const Goal.atMost(3600)),
      entries: <Entry>[minutesOn(tracker, dec(9), 120)],
    );
    expect(screenScorer(days, beside: <TrackerScorer>[own])!.on(dec(9)).hasData, isTrue);
  });

  test('the sleep example by hand: a night over midnight, saved and scored', () async {
    final h = await DataHarness.open();
    final tracker = await addTemplate(h, EditorTemplate.sleep);
    final form = (await EntryForm.open(h.services, trackerId: tracker.id))!;
    addTearDown(form.dispose);
    form.inputs.setRange(
      tracker.primaryField!,
      const TimeRangeDraft(startMinutes: 23 * 60, endMinutes: 7 * 60),
    );
    expect(await form.save(), isTrue);
    expect(form.result.total, 8 * 3600);
    expect(form.result.score, 1);
  });

  for (final language in <String>['en', 'ar']) {
    testWidgets('Today offers it to an existing tracker, and says what is missing ($language)', (
      tester,
    ) async {
      final screen = usage()..access = false;
      final h = (await tester.runAsync(() async {
        final h = await DataHarness.open(
          settings: AppSettings(languageCode: language),
          screenTime: screen,
        );
        await h.services.trackerService.save(
          trackerWith(goal: const Goal.atMost(7200)).copyWith(name: 'Phone', icon: 'phone'),
        );
        return h;
      }))!;
      final l10n = stringsOf(language);
      await pumpScreen(tester, h, const TodayScreen(), size: const Size(360, 2000));
      expect(find.text(l10n.autoFillOfferScreenTime('Phone')), findsOneWidget);
      expect(find.text(l10n.autoFillPrivacyScreenTime), findsOneWidget);

      await tester.tap(find.text(l10n.autoFillTurnOn));
      await settle(tester);
      expect(screen.accessPages, 1);
      expect(find.text(l10n.autoFillStopped('Phone')), findsOneWidget);
      expect(find.text(l10n.screenTimeNeedsPermission), findsOneWidget);
      expect(find.text(l10n.screenTimeRestricted), findsOneWidget);

      screen.access = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text(l10n.autoFillStopped('Phone')), findsNothing);
      final entries = (await tester.runAsync(() => h.repositories.entries.forTracker('t')))!;
      expect(entries.map((e) => e.day.day).toSet(), {9, 10});

      // Its page says that it works, and marks the entries.
      await pumpScreen(tester, h, const TrackerDetailScreen(trackerId: 't'));
      expect(find.text(l10n.autoFillReadyScreenTime), findsOneWidget);
      expect(find.textContaining(l10n.autoFillEntry), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an example in the editor says what its link still needs', (tester) async {
    final h = (await tester.runAsync(
      () => DataHarness.open(
        settings: const AppSettings(screenTimeEnabled: true),
        screenTime: usage()..access = false,
      ),
    ))!;
    await pumpScreen(
      tester,
      h,
      const TrackerEditorScreen(template: EditorTemplate.phone),
      size: const Size(390, 2600),
    );
    expect(find.text('Usage access is not allowed yet.'), findsOneWidget);
    expect(find.textContaining('synced with your account'), findsOneWidget);
  });

  testWidgets('the offer can be sent away for good', (tester) async {
    final h = (await tester.runAsync(() async {
      final h = await DataHarness.open(screenTime: usage());
      await h.services.trackerService.save(trackerWith().copyWith(icon: 'phone.line'));
      return h;
    }))!;
    await pumpScreen(tester, h, const TodayScreen(), size: const Size(390, 2000));
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect(find.text('Not now'), findsNothing);
    expect(h.services.settings.value.autoFillDeclined, ['t']);
    expect(AppSettings.fromMap(h.services.settings.value.toMap()).autoFillDeclined, ['t']);
  });

  testWidgets('the editor links an existing tracker, and a second refusal leads to the settings', (
    tester,
  ) async {
    final health = nights()
      ..grant = (sleep: false, heart: false)
      ..onRequest = (sleep: false, heart: false);
    final h = (await tester.runAsync(() async {
      final h = await DataHarness.open(health: health);
      await h.services.trackerService.save(trackerWith(type: FieldType.timeRange));
      return h;
    }))!;
    await pumpScreen(
      tester,
      h,
      const TrackerEditorScreen(trackerId: 't'),
      size: const Size(390, 2600),
    );
    await tester.tap(
      find.byWidgetPredicate((w) => w is AppToggle && w.semanticLabel == 'From your watch’s sleep'),
    );
    await settle(tester);
    expect(health.requests, 1);
    expect(find.textContaining('Reading is still not allowed'), findsOneWidget);
    await tester.tap(find.text('Open Health Connect'));
    await settle(tester);
    expect((health.requests, health.settingsPages), (1, 1));

    await tester.tap(find.text('Save'));
    await settle(tester);
    final saved = await tester.runAsync(() => h.repositories.trackers.get('t'));
    expect(saved!.autoFill, AutoFillSource.sleep);
    expect(tester.takeException(), isNull);
  });
}
