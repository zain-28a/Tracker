import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/agenda/appointment_editor_screen.dart';
import 'package:disciline/features/quick_add/token_text_controller.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/tasks/editor/task_editor_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tasks/support.dart';

void main() {
  Future<DataHarness> open(WidgetTester tester, String language) async {
    final harness = await openHarness(tester, language);
    await pumpScreen(tester, harness, const AppShell());
    await tapLabel(tester, stringsOf(language).actionAdd);
    return harness;
  }

  Future<void> write(WidgetTester tester, String line) async {
    await tester.enterText(find.byType(EditableText).last, line);
    await settle(tester);
  }

  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);
    final arabic = language == 'ar';

    testWidgets('[$language] a line becomes a task, lit up as it is typed', (tester) async {
      final harness = await open(tester, language);
      await write(tester, arabic ? 'قراءة بكرا الساعة 6 #كتب' : 'Read tomorrow at 6 #books');
      final field = tester.widget<EditableText>(find.byType(EditableText).last);
      final controller = field.controller as TokenTextController;
      expect(controller.tokens, hasLength(3));
      final span = controller.buildTextSpan(
        context: tester.element(find.byType(EditableText).last),
        withComposing: false,
      );
      expect(span.toPlainText(), controller.text);
      expect(
        span.children!.whereType<TextSpan>().where((part) => part.style?.background != null),
        hasLength(3),
      );

      // Six was a guess: the other reading is one tap away.
      expect(find.text(l10n.quickAddWhichHalf), findsOneWidget);
      await tapText(tester, '6:00 ${l10n.timeAm}');
      await tapText(tester, l10n.actionAdd);
      final task = await readTask(tester, harness, arabic ? 'قراءة' : 'Read');
      expect(task.workDate, TaskDate(dec(11), minutes: 6 * 60));
      expect(task.tags, hasLength(1));
      // Today does not show it, so the toast says where it went.
      expect(find.textContaining(l10n.planningTomorrowIn), findsOneWidget);
      await undo(tester, language);
      expect((await readTask(tester, harness, task.title)).deletedAt, isNotNull);
    });

    testWidgets('[$language] a line becomes an appointment on Today', (tester) async {
      await open(tester, language);
      await write(tester, arabic ? 'طبيب الأسنان الساعة 4 مساءً' : 'Dentist at 4pm');
      await tapText(tester, l10n.quickAddKindAppointment);
      await tapText(tester, l10n.actionAdd);
      expect(find.text(l10n.agendaToday), findsOneWidget);
      final title = arabic ? 'طبيب الأسنان' : 'Dentist';
      expect(find.text(title), findsOneWidget);
      await undo(tester, language);
      expect(find.text(title), findsNothing);
    });
  }

  final l10n = stringsOf('en');

  testWidgets('a word handed back stays in the title', (tester) async {
    final harness = await open(tester, 'en');
    await write(tester, 'Watch Friday tomorrow');
    await write(tester, 'Read tomorrow');
    await tapLabel(tester, l10n.quickAddDismiss(l10n.planningTomorrow, 'tomorrow'));
    expect(find.text(l10n.quickAddUnplanned), findsOneWidget);
    await tapText(tester, l10n.actionAdd);
    expect((await readTask(tester, harness, 'Read tomorrow')).workDate, isNull);
  });

  testWidgets('an appointment needs a day, and a weekly one names its weekday', (tester) async {
    final harness = await open(tester, 'en');
    await write(tester, 'Meeting');
    await tapText(tester, l10n.quickAddKindAppointment);
    expect(find.text(l10n.quickAddNeedsDay), findsOneWidget);
    await write(tester, 'Meeting every week at 10am');
    await tapText(tester, l10n.actionAdd);
    final series = (await db(tester, harness.repositories.agenda.series.all)).single;
    expect(series, isA<AppointmentSeries>());
    expect(series.details.time, isA<TimedSpan>());
    expect(series.recurrence!.weekdays, <int>{series.details.time.firstDate.weekday});
  });

  testWidgets('more details opens the form with what was understood', (tester) async {
    await open(tester, 'en');
    await write(tester, 'Read tomorrow !high');
    await tapText(tester, l10n.quickAddDetails);
    expect(find.byType(TaskEditorPage), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(find.text(l10n.planningTomorrow), findsOneWidget);
  });

  testWidgets('the full forms open from an empty line', (tester) async {
    await open(tester, 'en');
    await tapText(tester, l10n.quickAddAppointment);
    expect(find.byType(AppointmentEditorScreen), findsOneWidget);
  });
}
