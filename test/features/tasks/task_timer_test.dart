import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/entry/timer/hold_button.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/today/widgets/timer_tile.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const FieldDefinition _time = FieldDefinition.duration(id: 'f', name: 'n');

void main() {
  final l10n = stringsOf('en');

  Future<List<TaskSession>> sessions(WidgetTester tester, DataHarness harness) async =>
      (await db(tester, harness.repositories.tasks.sessions.all));
  Future<List<Entry>> entries(WidgetTester tester, DataHarness harness) async =>
      (await db(tester, harness.repositories.entries.all));

  testWidgets('time on a linked task reaches its tracker, and undo takes both back', (
    tester,
  ) async {
    final harness = await openHarness(tester, 'en');
    final study = await addNamed(tester, harness, 'Study', _time, mode: EntryMode.once);
    await db(
      tester,
      () => harness.services.entryService.log(
        trackerId: study.id,
        values: const <String, FieldValue>{'f': DurationValue(Duration(minutes: 10))},
      ),
    );
    await addTask(
      tester,
      harness,
      'Essay',
      day: 10,
      edit: (task) => task.copyWith(trackerId: study.id),
    );
    await pumpScreen(tester, harness, const TodayScreen());
    await tapLabel(tester, l10n.tasksStartTimer('Essay'));
    expect(tester.widget<TimerTile>(find.byType(TimerTile)).timer.name, 'Essay');

    harness.clock.advance(const Duration(minutes: 20));
    await tapText(tester, l10n.todayFinish);
    expect((await sessions(tester, harness)).single.elapsed.inMinutes, 20);
    expect(
      (await entries(tester, harness)).single.values['f'],
      const DurationValue(Duration(minutes: 30)),
    );

    await undo(tester, 'en');
    expect(await sessions(tester, harness), isEmpty);
    expect(
      (await entries(tester, harness)).single.values['f'],
      const DurationValue(Duration(minutes: 10)),
    );
    expect(find.byType(TimerTile), findsOneWidget, reason: 'the timer goes on');
  });

  testWidgets('a tracker and a task run together, each with its own view', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNamed(tester, harness, 'Run', _time, goal: const Goal.atLeast(3600));
    await addTask(tester, harness, 'Essay', day: 10);
    await pumpScreen(tester, harness, const TodayScreen());

    await tapLabel(tester, l10n.tasksStartTimer('Essay'));
    harness.clock.advance(const Duration(minutes: 5));
    await tapLabel(tester, l10n.todayStartTimer('Run'));
    expect(find.byType(HoldButton), findsNothing);
    expect(await db(tester, harness.repositories.timers.all), hasLength(1));
    expect(await db(tester, harness.repositories.tasks.timers.all), hasLength(1));

    harness.clock.advance(const Duration(minutes: 5));
    await tapText(tester, l10n.todayFinish);
    expect(
      (await entries(tester, harness)).single.values['f'],
      const DurationValue(Duration(minutes: 5)),
    );
    expect(await sessions(tester, harness), isEmpty);
    await tapText(tester, l10n.todayFinish);
    expect((await sessions(tester, harness)).single.elapsed.inMinutes, 10);
    expect(find.byType(TimerTile), findsNothing);
  });

  testWidgets('the timer view finishes the task with its time', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'Essay', day: 10);
    await pumpScreen(tester, harness, const TodayScreen());
    await tapLabel(tester, l10n.tasksStartTimer('Essay'));
    harness.clock.advance(const Duration(minutes: 12));
    await tester.tap(find.descendant(of: find.byType(TimerTile), matching: find.text('Essay')));
    await settle(tester);
    expect(find.byType(HoldButton), findsOneWidget);
    await tapText(tester, l10n.tasksTimerCompleteTask);
    expect((await readTask(tester, harness, 'Essay')).isDone, isTrue);
    expect((await sessions(tester, harness)).single.elapsed.inMinutes, 12);
    expect(find.byType(HoldButton), findsNothing);
  });
}
