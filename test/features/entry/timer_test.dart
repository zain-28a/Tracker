import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/entry/entry_sheet.dart';
import 'package:disciline/features/entry/timer/hold_button.dart';
import 'package:disciline/features/entry/timer/timer_controller.dart';
import 'package:disciline/features/entry/timer/timer_flow.dart';
import 'package:disciline/features/entry/timer/timer_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'support.dart';

const FieldDefinition _time = FieldDefinition.duration(id: 'f', name: 'Time');

void main() {
  for (final language in languages) {
    group('[$language]', () {
      Future<TimerState?> stored(EntryApp app) => app.run(app.data.repositories.timer.get);

      /// The start of the warning, up to and including the hours.
      String willReplace(EntryApp app, String hours) {
        // An Arabic duration opens its own right-to-left run.
        final mark = language == 'ar' && hours.isNotEmpty ? '\u2067\u200F' : '';
        final start = '\u2068$mark$hours';
        final text = app.l10n.entryTimerWillReplace(start);
        return text.substring(0, text.indexOf(start) + start.length);
      }

      Future<void> hold(EntryApp app, Duration time) async {
        final gesture = await app.tester.startGesture(
          app.tester.getCenter(find.byType(HoldButton)),
        );
        for (var spent = Duration.zero; spent < time; spent += const Duration(milliseconds: 20)) {
          await app.tester.pump(const Duration(milliseconds: 20));
        }
        await gesture.up();
        await app.settle();
      }

      testWidgets('start in the entry sheet, pause, resume, hold to finish, undo', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_time]);
        await app.open((context) => showEntrySheet(context, trackerId: 't'));
        await app.tapLabel(app.l10n.entryTimerStart);
        expect(app.played, contains(FeedbackToken.timerStart));
        expect(find.byType(HoldButton), findsOneWidget);
        expect(find.bySemanticsLabel('00:00:00'), findsOneWidget);

        app.data.clock.advance(const Duration(minutes: 20));
        await app.settle(const Duration(seconds: 1));
        expect(find.bySemanticsLabel('00:20:00'), findsOneWidget);
        await app.tapLabel(app.l10n.entryTimerPause);
        app.data.clock.advance(const Duration(minutes: 30));
        await app.settle(const Duration(seconds: 1));
        expect(find.bySemanticsLabel('00:20:00'), findsOneWidget);
        await app.tapLabel(app.l10n.entryTimerResume);
        app.data.clock.advance(const Duration(minutes: 5));

        // Letting go early finishes nothing and says what to do.
        await hold(app, const Duration(milliseconds: 240));
        expect(await stored(app), isNotNull);
        expect(find.text(app.l10n.entryTimerKeepHolding), findsOneWidget);

        await hold(app, const Duration(milliseconds: 620));
        expect(app.played, contains(FeedbackToken.resist));
        expect(app.played.last, FeedbackToken.timerStop);
        expect(await stored(app), isNull);
        expect(
          (await app.entries()).single.values['f'],
          const DurationValue(Duration(minutes: 25)),
        );
        expect(find.byType(HoldButton), findsNothing, reason: 'the sheet has closed');

        await app.tapLabel(app.l10n.actionUndo);
        expect(await app.entries(), isEmpty);
        expect((await stored(app))!.elapsedAt(app.data.clock), const Duration(minutes: 25));
      });

      testWidgets('a restart loses nothing', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_time]);
        await app.open((context) => startTrackerTimer(context, trackerId: 't'));
        expect(find.byType(HoldButton), findsNothing, reason: 'the quick action stays put');

        app.data.clock.advance(const Duration(hours: 1, minutes: 24, seconds: 10));
        await app.mount();
        await app.open(showTimerSheet);
        expect(find.bySemanticsLabel('01:24:10'), findsOneWidget);
      });

      testWidgets('discard and undo', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_time]);
        await app.open((context) => startTrackerTimer(context, trackerId: 't', openView: true));
        app.data.clock.advance(const Duration(minutes: 3));
        await app.tapLabel(app.l10n.entryTimerDiscard);
        expect(await stored(app), isNull);
        expect(await app.entries(), isEmpty);
        await app.tapLabel(app.l10n.actionUndo);
        expect((await stored(app))!.elapsedAt(app.data.clock), const Duration(minutes: 3));
      });

      testWidgets('starting another asks in the same sheet', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_time]);
        await app.addTracker(const <FieldDefinition>[_time], id: 'u', name: 'Run');
        await app.open((context) => startTrackerTimer(context, trackerId: 't'));
        app.data.clock.advance(const Duration(minutes: 10));
        await app.open((context) => showEntrySheet(context, trackerId: 'u'));
        await app.tapLabel(app.l10n.entryTimerStart);
        expect(find.text(app.l10n.entryTimerBusyTitle), findsOneWidget);
        expect((await stored(app))!.trackerId, 't');

        await app.tapLabel(app.l10n.entryTimerFinishAndStart);
        expect((await stored(app))!.trackerId, 'u');
        expect(
          (await app.entries()).single.values['f'],
          const DurationValue(Duration(minutes: 10)),
        );
        expect(find.byType(HoldButton), findsOneWidget);
      });

      testWidgets('a once-a-day value is not replaced without asking', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_time], entryMode: EntryMode.once);
        await app.run(() => app.data.logHours(1));
        await app.open((context) => startTrackerTimer(context, trackerId: 't'));
        expect(find.text(app.l10n.entryTimerReplaceTitle), findsOneWidget);
        expect(await stored(app), isNull);
        await app.tapLabel(app.l10n.entryTimerStartAnyway);
        expect(find.textContaining(willReplace(app, '1 ')), findsOneWidget);
        app.data.clock.advance(const Duration(minutes: 40));
        await hold(app, const Duration(milliseconds: 620));
        expect(
          (await app.entries()).single.values['f'],
          const DurationValue(Duration(minutes: 40)),
        );
        await app.tapLabel(app.l10n.actionUndo);
        expect((await app.entries()).single.values['f'], const DurationValue(Duration(hours: 1)));
      });

      testWidgets('a value logged while the timer runs is announced before it is replaced', (
        tester,
      ) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_time], entryMode: EntryMode.once);
        await app.addTracker(const <FieldDefinition>[_time], id: 'u', name: 'Run');
        await app.open((context) => startTrackerTimer(context, trackerId: 't', openView: true));
        expect(find.textContaining(willReplace(app, '')), findsNothing);

        // It appears in the open view, and goes with the entry.
        final entry = await app.run(() => app.data.logHours(2));
        await app.settle();
        expect(find.textContaining(willReplace(app, '2 ')), findsOneWidget);
        final undo = await app.run(() => app.data.services.entryService.delete(entry.id));
        await app.settle();
        expect(find.textContaining(willReplace(app, '')), findsNothing);
        await app.run(undo.undo);
        await app.mount();

        // Finishing from another screen stops at the warning.
        app.data.clock.advance(const Duration(minutes: 40));
        await app.open(finishLiveTimer);
        expect(app.played.last, FeedbackToken.warning);
        expect(await stored(app), isNotNull);
        expect(find.textContaining(willReplace(app, '2 ')), findsOneWidget);

        // So does the question about a second timer.
        await app.open((context) => startTrackerTimer(context, trackerId: 'u'));
        expect(find.textContaining('2 ${app.l10n.unitHourShort}'), findsOneWidget);
        expect((await app.entries()).single.values['f'], const DurationValue(Duration(hours: 2)));
        await app.tapLabel(app.l10n.entryTimerFinishAndStart);
        expect(
          (await app.entries()).single.values['f'],
          const DurationValue(Duration(minutes: 40)),
        );
        expect((await stored(app))!.trackerId, 'u');
      });

      testWidgets('a controller follows the stored timer', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_time]);
        final controller = TimerController(app.data.services);
        addTearDown(controller.dispose);
        await app.settle();
        expect((controller.isReady, controller.isLive), (true, false));

        await app.open((context) => startTrackerTimer(context, trackerId: 't'));
        expect(controller.isRunning, isTrue);
        expect(controller.tracker!.id, 't');

        // Back from the background: listeners are told, and the time is right.
        var told = 0;
        controller.addListener(() => told++);
        for (final state in <AppLifecycleState>[
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        app.data.clock.advance(const Duration(hours: 2));
        for (final state in <AppLifecycleState>[
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        expect(told, 1);
        expect(controller.elapsed(), const Duration(hours: 2));
      });

      testWidgets('a session begun at 04:50 belongs to the day before', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        app.data.goTo(10, 4, 50);
        await app.addTracker(const <FieldDefinition>[
          FieldDefinition.timeRange(id: 'f', name: 'Session'),
        ]);
        await app.open((context) => startTrackerTimer(context, trackerId: 't', openView: true));
        app.data.goTo(10, 6, 10);
        await hold(app, const Duration(milliseconds: 620));
        final entry = (await app.entries()).single;
        expect(entry.day, dec(9));
        expect(
          (entry.values['f']! as TimeRangeValue).duration,
          const Duration(hours: 1, minutes: 20),
        );
      });
    });
  }

  testWidgets('undoing a discard when another timer runs logs the session', (tester) async {
    final app = await EntryApp.start(tester);
    await app.addTracker(const <FieldDefinition>[_time]);
    await app.addTracker(const <FieldDefinition>[_time], id: 'u');
    await app.run(() async {
      final services = app.data.services;
      await services.timerService.start('t');
      app.data.clock.advance(const Duration(minutes: 7));
      final undo = await TimerActions(services).discard();
      await services.timerService.start('u');
      await undo!.undo();
      expect((await services.repositories.timer.get())!.trackerId, 'u');
    });
    expect((await app.entries()).single.values['f'], const DurationValue(Duration(minutes: 7)));
  });
}
