// The forms and sheets of tasks and appointments on a small phone with large
// text: nothing may overflow.

import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/agenda/appointment_editor_screen.dart';
import 'package:disciline/features/entry/add_sheet.dart';
import 'package:disciline/features/tasks/editor/task_editor_screen.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tasks/support.dart';

void main() {
  const small = Size(320, 640);

  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    Future<DataHarness> open(WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      return openHarness(tester, language);
    }

    testWidgets('[$language] the task form and its sheets', (tester) async {
      final harness = await open(tester);
      final task = await addTask(
        tester,
        harness,
        'A rather long title for a task that has much to say',
        day: 8,
        edit: (task) => task.copyWith(
          estimate: const Duration(minutes: 95),
          deadline: TaskDate(dec(9), minutes: 1000),
          subtasks: const <Subtask>[Subtask(id: 's', title: 'One')],
          recurrence: const Recurrence(unit: RecurrenceUnit.week, weekdays: <int>{1, 2, 3}),
        ),
      );
      await pumpScreen(tester, harness, TaskEditorScreen(taskId: task.id), size: small);
      for (final row in <String>[l10n.tasksDeadline, l10n.planningRepeat, l10n.tasksEstimate]) {
        await tapText(tester, row);
        expect(tester.takeException(), isNull, reason: row);
        await tapText(tester, l10n.actionDone);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('[$language] the appointment form', (tester) async {
      final harness = await open(tester);
      await pumpScreen(tester, harness, const AppointmentEditorScreen(), size: small);
      await tapText(tester, l10n.agendaStarts);
      expect(tester.takeException(), isNull);
    });

    testWidgets('[$language] quick add with everything in it', (tester) async {
      final harness = await open(tester);
      await pumpScreen(tester, harness, const TodayScreen(), size: small);
      final screen = tester.element(find.byType(TodayScreen));
      showAddSheet(screen).ignore();
      await settle(tester);
      await tester.enterText(
        find.byType(EditableText).last,
        'Write the whole report every Friday at 6 for 2 hours before 1 March at 5 #work !high',
      );
      await settle(tester);
      expect(find.text(l10n.quickAddDetails), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
