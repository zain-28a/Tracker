import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/tasks/editor/task_editor_page.dart';
import 'package:disciline/features/tasks/logic/tasks_controller.dart';
import 'package:disciline/features/tasks/tasks_screen.dart';
import 'package:disciline/features/tasks/widgets/task_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] tasks stand in parts by day; none is moved by itself', (tester) async {
      final harness = await openHarness(tester, language);
      await addTask(tester, harness, 'Late', day: 8);
      await addTask(tester, harness, 'Now', day: 10);
      await addTask(tester, harness, 'Next', day: 11);
      await addTask(tester, harness, 'Someday');
      await pumpScreen(tester, harness, const TasksScreen());
      for (final header in <String>[
        l10n.tasksBucketLeftOver,
        l10n.planningToday,
        l10n.planningTomorrow,
        l10n.tasksBucketUnplanned,
      ]) {
        expect(find.text(header), findsOneWidget);
      }
      expect((await readTask(tester, harness, 'Late')).workDate, TaskDate(dec(8)));
    });

    testWidgets('[$language] finishing, undoing, and finding it again', (tester) async {
      final harness = await openHarness(tester, language);
      await addTask(tester, harness, 'Essay', day: 10);
      await pumpScreen(tester, harness, const TasksScreen());
      await tapLabel(tester, l10n.tasksMarkDone('Essay'));
      expect((await readTask(tester, harness, 'Essay')).isDone, isTrue);
      await undo(tester, language);
      expect((await readTask(tester, harness, 'Essay')).isDone, isFalse);

      await tapLabel(tester, l10n.tasksMarkDone('Essay'));
      await tester.pump(TasksController.linger);
      await settle(tester);
      expect(find.text(l10n.tasksEmptyOpen), findsOneWidget);
      await tapText(tester, l10n.tasksViewDone);
      expect(find.text('Essay'), findsOneWidget);
    });

    testWidgets('[$language] a deleted task is restored from its list', (tester) async {
      final harness = await openHarness(tester, language);
      await addTask(tester, harness, 'Essay', day: 10);
      await pumpScreen(tester, harness, const TasksScreen());
      await tester.drag(find.byType(TaskRow), Offset(language == 'ar' ? 220 : -220, 0));
      await settle(tester);
      // The row has closed its gap; now storage has its turn.
      await settle(tester);
      expect((await readTask(tester, harness, 'Essay')).deletedAt, isNotNull);
      await tapText(tester, l10n.tasksViewDeleted);
      await tapText(tester, l10n.settingsDeletedRestore);
      expect((await readTask(tester, harness, 'Essay')).deletedAt, isNull);
      expect(find.text(l10n.tasksEmptyDeleted), findsOneWidget);
    });
  }

  final l10n = stringsOf('en');

  testWidgets('a long press selects; one action, one undo for all', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'One', day: 10);
    await addTask(tester, harness, 'Two', day: 10);
    await pumpScreen(tester, harness, const TasksScreen());
    await tester.longPress(find.text('One'));
    await settle(tester);
    expect(find.text(l10n.tasksSelected(1)), findsOneWidget);
    await tapText(tester, 'Two');
    expect(find.text(l10n.tasksSelected(2)), findsOneWidget);
    expect(find.byType(TaskEditorPage), findsNothing);

    await tapText(tester, l10n.tasksActions);
    await tapText(tester, l10n.tasksPlanTomorrow);
    expect((await readTask(tester, harness, 'One')).workDate, TaskDate(dec(11)));
    expect((await readTask(tester, harness, 'Two')).postponementCount, 1);
    expect(find.text(l10n.tasksActions), findsNothing, reason: 'the selection is let go');
    await undo(tester, 'en');
    expect((await readTask(tester, harness, 'One')).workDate, TaskDate(dec(10)));
    expect((await readTask(tester, harness, 'Two')).postponementCount, 0);
  });

  testWidgets('a selection begins from the menu too', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'One', day: 11);
    await pumpScreen(tester, harness, const TasksScreen());
    await tapLabel(tester, l10n.tasksMore('One'));
    await tapText(tester, l10n.tasksSelect);
    expect(find.text(l10n.tasksSelected(1)), findsOneWidget);
  });

  testWidgets('back lets go of a selection first', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'One', day: 10);
    await pumpScreen(tester, harness, const TasksScreen());
    await tester.longPress(find.text('One'));
    await settle(tester);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await settle(tester);
    expect(find.text(l10n.tasksSelected(1)), findsNothing);
  });

  testWidgets('a new list, a task moved to it, and the filter by list', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'Essay', day: 10);
    await addTask(tester, harness, 'Dishes', day: 10);
    await pumpScreen(tester, harness, const TasksScreen());
    await tapLabel(tester, l10n.tasksListNew);
    await tapText(tester, l10n.actionSave);
    expect(find.text(l10n.tasksListNameMissing), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Home');
    await tapText(tester, l10n.actionSave);
    expect(find.text(l10n.tasksListName), findsNothing, reason: 'the sheet has closed');

    await tester.longPress(find.text('Dishes'));
    await settle(tester);
    await tapText(tester, l10n.tasksActions);
    await tapText(tester, l10n.tasksMoveToList);
    await tapText(tester, 'Home');
    expect((await readTask(tester, harness, 'Dishes')).listId, isNotNull);

    await tapLabel(tester, l10n.tasksListCount(1, 'Home'));
    expect(find.text('Dishes'), findsOneWidget);
    expect(find.text('Essay'), findsNothing);
  });

  testWidgets('the filter narrows the list and is cleared', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(
      tester,
      harness,
      'Essay',
      day: 10,
      edit: (task) => task.copyWith(priority: TaskPriority.high, tags: <String>['uni']),
    );
    await addTask(tester, harness, 'Dishes', day: 10);
    await pumpScreen(tester, harness, const TasksScreen());
    await tapLabel(tester, l10n.tasksFilter);
    await tapText(tester, 'uni');
    await tapText(tester, l10n.actionDone);
    expect(find.text('Essay'), findsOneWidget);
    expect(find.text('Dishes'), findsNothing);
    await tapLabel(tester, l10n.tasksFilterOn(1));
    await tapText(tester, l10n.tasksFilterClear);
    expect(find.text('Dishes'), findsOneWidget);
  });

  testWidgets('left-over tasks move only as answered, with one undo', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'One', day: 8);
    await addTask(tester, harness, 'Two', day: 9);
    await addTask(tester, harness, 'Three', day: 9);
    await pumpScreen(tester, harness, const TasksScreen());
    await tapText(tester, l10n.tasksTriageOpen);
    // The oldest comes first, and nothing is chosen for the user.
    await tester.tap(
      find.descendant(
        of: find.bySemanticsLabel(l10n.planningToday).at(1),
        matching: find.byType(Text),
      ),
      warnIfMissed: false,
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(l10n.actionDelete).at(1), warnIfMissed: false);
    await settle(tester);
    await tapText(tester, l10n.actionDone);
    final tasks = <Task>[
      for (final title in <String>['One', 'Two', 'Three']) await readTask(tester, harness, title),
    ];
    expect(tasks.where((task) => task.deletedAt != null), hasLength(1));
    expect(tasks.where((task) => task.workDate == TaskDate(dec(10))), hasLength(lessThan(3)));
    expect(tasks.where((task) => task.isLeftOver(dec(10))), isNotEmpty);
    await undo(tester, 'en');
    expect((await readTask(tester, harness, 'One')).workDate, TaskDate(dec(8)));
    expect((await readTask(tester, harness, 'Two')).deletedAt, isNull);
  });

  testWidgets('of a repeating task one or all are deleted, as answered', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(
      tester,
      harness,
      'Plants',
      day: 10,
      edit: (task) => task.copyWith(recurrence: const Recurrence(unit: RecurrenceUnit.day)),
    );
    await pumpScreen(tester, harness, const TasksScreen());
    await tapLabel(tester, l10n.tasksStartTimer('Plants'));
    await tester.drag(find.byType(TaskRow), const Offset(-220, 0));
    await settle(tester);
    expect(find.text(l10n.tasksDeleteRepeating), findsOneWidget);
    await tapText(tester, l10n.planningScopeAll);
    final left = await tester.runAsync(harness.repositories.tasks.tasks.all);
    expect(left, isEmpty);
  });

  for (final language in AppSettings.supportedLanguageCodes) {
    testWidgets('[$language] fits a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final harness = await openHarness(tester, language);
      await addTask(
        tester,
        harness,
        'A rather long title for a task that has much to say',
        day: 8,
        edit: (task) => task.copyWith(
          priority: TaskPriority.high,
          deadline: TaskDate(dec(9)),
          estimate: const Duration(minutes: 95),
          tags: <String>['one', 'two'],
        ),
      );
      await pumpScreen(tester, harness, const TasksScreen(), size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      await tapText(tester, stringsOf(language).tasksTriageOpen);
      expect(tester.takeException(), isNull);
    });
  }
}
