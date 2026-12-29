import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/tasks/editor/task_editor_page.dart';
import 'package:disciline/features/tasks/tasks_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] a new task needs a title, and its undo takes it away', (tester) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const TasksScreen());
      await tapLabel(tester, l10n.tasksNew);
      await tapText(tester, l10n.actionSave);
      expect(find.text(l10n.tasksTitleMissing), findsOneWidget);

      await tester.enterText(find.byType(EditableText).first, 'Essay');
      await tapText(tester, l10n.tasksWorkDate);
      await tapText(tester, l10n.planningTomorrow);
      await tapText(tester, l10n.actionDone);
      await tapText(tester, l10n.tasksPriorityHigh);
      await tapText(tester, l10n.tasksStepAdd);
      await tester.enterText(find.byType(EditableText).at(2), 'Outline');
      await tapText(tester, l10n.tasksStepAdd);
      await tapText(tester, l10n.actionSave);
      expect(find.byType(TaskEditorPage), findsNothing);

      final saved = await readTask(tester, harness, 'Essay');
      expect(saved.workDate, TaskDate(dec(11)));
      expect(saved.priority, TaskPriority.high);
      expect(saved.subtasks.single.title, 'Outline', reason: 'the empty step is dropped');
      final toast = l10n.tasksAddedOnToast(l10n.planningTomorrowIn, '').trim();
      expect(find.textContaining(toast), findsOneWidget);
      await undo(tester, language);
      expect((await readTask(tester, harness, 'Essay')).deletedAt, isNotNull);
    });

    testWidgets('[$language] an edit is undone, and leaving brings the form back', (tester) async {
      final harness = await openHarness(tester, language);
      await addTask(tester, harness, 'Essay', day: 10);
      await pumpScreen(tester, harness, const TasksScreen());
      await tapText(tester, 'Essay');
      await tester.enterText(find.byType(EditableText).first, 'Long essay');
      await tapText(tester, l10n.actionSave);
      expect((await readTask(tester, harness, 'Long essay')).workDate, TaskDate(dec(10)));
      await undo(tester, language);
      expect(find.text('Essay'), findsOneWidget);

      await tapText(tester, 'Essay');
      await tester.enterText(find.byType(EditableText).first, 'Lost');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await settle(tester);
      expect(find.byType(TaskEditorPage), findsNothing);
      expect(find.text(l10n.editorDiscarded), findsOneWidget);
      await undo(tester, language);
      expect(find.text('Lost'), findsOneWidget);
      await tapText(tester, l10n.actionSave);
      expect(find.text('Lost'), findsOneWidget);
    });
  }

  final l10n = stringsOf('en');

  testWidgets('leaving an untouched form says nothing', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'Essay', day: 10);
    await pumpScreen(tester, harness, const TasksScreen());
    await tapText(tester, 'Essay');
    await tapLabel(tester, l10n.actionClose);
    expect(find.byType(TaskEditorPage), findsNothing);
    expect(find.text(l10n.actionUndo), findsNothing);
  });

  testWidgets('a repeating task asks whether the later ones move too', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(
      tester,
      harness,
      'Plants',
      day: 10,
      edit: (task) => task.copyWith(
        recurrence: const Recurrence(unit: RecurrenceUnit.week, weekdays: <int>{DateTime.thursday}),
      ),
    );
    await pumpScreen(tester, harness, const TasksScreen());
    await tapText(tester, 'Plants');
    await tapText(tester, l10n.tasksWorkDate);
    await tapText(tester, l10n.planningTomorrow);
    await tapText(tester, l10n.actionDone);
    await tapText(tester, l10n.actionSave);
    expect(find.text(l10n.tasksMoveRepeating), findsOneWidget);
    await tapText(tester, l10n.planningScopeOne);
    expect(find.byType(TaskEditorPage), findsNothing);
    final moved = await readTask(tester, harness, 'Plants');
    expect(moved.workDate, TaskDate(dec(11)));
    expect(moved.occurrence!.date, dec(10), reason: 'the series stays on its Thursdays');
  });

  testWidgets('a repetition without a day takes today, in plain sight', (tester) async {
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, const TasksScreen());
    await tapLabel(tester, l10n.tasksNew);
    await tester.enterText(find.byType(EditableText).first, 'Plants');
    await tapText(tester, l10n.planningRepeat);
    await tapText(tester, l10n.planningUnitWeek);
    await tapText(tester, l10n.actionDone);
    expect(find.text(l10n.planningToday), findsOneWidget);
    await tapText(tester, l10n.actionSave);
    final saved = await readTask(tester, harness, 'Plants');
    expect(saved.workDate, TaskDate(dec(10)));
    expect(saved.recurrence!.weekdays, <int>{DateTime.thursday});
  });

  testWidgets('a finished task is rated in place', (tester) async {
    final harness = await openHarness(tester, 'en');
    final task = await addTask(tester, harness, 'Essay', day: 10);
    await db(tester, () => harness.services.tasks.tasks.complete(<String>[task.id]));
    await pumpScreen(tester, harness, const TasksScreen());
    await tapText(tester, l10n.tasksViewDone);
    await tapText(tester, 'Essay');
    await tapLabel(tester, l10n.entryRatingOf(4, 5));
    expect((await readTask(tester, harness, 'Essay')).completion!.quality, 4);
  });
}
