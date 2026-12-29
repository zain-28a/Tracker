import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/features/agenda/appointment_editor_screen.dart';
import 'package:disciline/features/reminders/reminder_row.dart';
import 'package:disciline/features/tasks/editor/task_editor_page.dart';
import 'package:disciline/features/tasks/editor/task_editor_screen.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_reminders.dart';
import '../tasks/support.dart';

AppointmentDetails _dentist() => AppointmentDetails(
  title: 'Dentist',
  time: TimedSpan.lasting(WallDateTime.at(dec(10), 17), 60),
  color: 0xFF7FA2FF,
);

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] an appointment: the first reminder asks for permission, once', (
      tester,
    ) async {
      final device = FakeReminders();
      final harness = await openHarness(tester, language, reminders: device);
      await db(tester, () => harness.services.appointments.create(_dentist()));
      await pumpScreen(tester, harness, const TodayScreen());
      await tapText(tester, 'Dentist');
      expect(find.text(l10n.remindersNone), findsOneWidget);
      expect(device.asked, 0);

      await tapText(tester, l10n.remindersTitle);
      await tapText(tester, l10n.remindersMinutesBefore(30));
      await tapText(tester, l10n.remindersDaysBefore(1));
      expect(device.asked, 0);
      await tapText(tester, l10n.actionDone);
      expect(device.asked, 1);
      expect(find.textContaining(l10n.remindersMinutesBefore(30)), findsOneWidget);

      await tapText(tester, l10n.remindersTitle);
      await tapText(tester, l10n.remindersMinutesBefore(10));
      await tapText(tester, l10n.actionDone);
      expect(device.asked, 1);
      await tapText(tester, l10n.actionSave);
      final series = (await db(tester, harness.repositories.agenda.series.all)).single;
      expect(series.details.reminders, <int>[10, 30, 1440]);
    });

    testWidgets('[$language] a task: it needs a day, and a refusal is told', (tester) async {
      final device = FakeReminders(grants: false);
      final harness = await openHarness(tester, language, reminders: device);
      final task = await addTask(tester, harness, 'Essay');
      await pumpScreen(tester, harness, TaskEditorScreen(taskId: task.id));
      expect(find.byType(ReminderRow), findsNothing);
      await tapText(tester, l10n.tasksWorkDate);
      await tapText(tester, l10n.planningTomorrow);
      await tapText(tester, l10n.actionDone);

      await tapText(tester, l10n.remindersTitle);
      final time = language == 'ar' ? '9:00 ${l10n.timeAm}' : '9:00 AM';
      await tapText(tester, l10n.remindersOnTheDay(time));
      await tapText(tester, l10n.actionDone);
      expect(find.textContaining(l10n.remindersOff), findsOneWidget);
      await tapText(tester, l10n.actionSave);
      expect((await readTask(tester, harness, 'Essay')).reminders, <int>[0]);
    });
  }

  testWidgets('without notifications there is no choice of a reminder', (tester) async {
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, const AppointmentEditorScreen());
    expect(find.byType(ReminderRow), findsNothing);
  });

  testWidgets('a tapped reminder opens its task or its appointment', (tester) async {
    final device = FakeReminders();
    final harness = await openHarness(tester, 'en', reminders: device);
    final task = await addTask(tester, harness, 'Essay', day: 11);
    final series = await db(tester, () => harness.services.appointments.create(_dentist()));
    // The one that opened the app.
    device.tapped.value = '{"task":"${task.id}"}';
    await pumpScreen(tester, harness, const TodayScreen());
    await settle(tester);
    expect(tester.widget<TaskEditorPage>(find.byType(TaskEditorPage)).baseline.id, task.id);
    expect(device.tapped.value, isNull);

    device.tapped.value = '{"series":"${series.id}","date":"${dec(10)}"}';
    await settle(tester);
    expect(find.byType(AppointmentEditorScreen), findsOneWidget);
    // Back leads to the form that was open.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(TaskEditorPage), findsOneWidget);

    device.tapped.value = '{"series":"gone","date":"2026-12-10"}';
    await settle(tester);
    expect(find.byType(AppointmentEditorScreen), findsNothing);
  });
}
