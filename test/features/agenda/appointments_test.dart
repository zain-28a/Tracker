import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:disciline/features/agenda/appointment_editor_screen.dart';
import 'package:disciline/features/agenda/appointment_row.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tasks/support.dart';

Future<void> _add(
  WidgetTester tester,
  DataHarness harness,
  String title,
  int hour, {
  Recurrence? rule,
}) => tester.runAsync(
  () => harness.services.appointments.create(
    AppointmentDetails(
      title: title,
      time: TimedSpan.lasting(WallDateTime.at(dec(10), hour), 60),
      color: 0xFF7FA2FF,
    ),
    recurrence: rule,
  ),
);

/// The titles from the 10th to the 13th, as "10 Title".
Future<List<String>> _days(WidgetTester tester, DataHarness harness) async =>
    (await tester.runAsync(() async {
      final agenda = await harness.services.appointments.watchAgenda().first;
      return <String>[
        for (final o in agenda.onDays(dec(10), dec(13))) '${o.start.day} ${o.details.title}',
      ];
    }))!;

const Recurrence _daily = Recurrence(unit: RecurrenceUnit.day);

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] today has its appointments in order, and none means no section', (
      tester,
    ) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const TodayScreen());
      expect(find.text(l10n.agendaToday), findsNothing);
      await _add(tester, harness, 'Later', 17);
      await _add(tester, harness, 'Sooner', 9);
      await settle(tester);
      expect(find.text(l10n.agendaToday), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Sooner')).dy,
        lessThan(tester.getTopLeft(find.text('Later')).dy),
      );
    });

    testWidgets('[$language] an edit asks how far it goes, and is undone', (tester) async {
      final harness = await openHarness(tester, language);
      await _add(tester, harness, 'Walk', 17, rule: _daily);
      await pumpScreen(tester, harness, const TodayScreen());
      await tapText(tester, 'Walk');
      await tester.enterText(find.byType(EditableText).first, 'Run');
      await tapText(tester, l10n.actionSave);
      expect(find.text(l10n.agendaChangeRepeating), findsOneWidget);
      await tapText(tester, l10n.planningScopeOne);
      expect(await _days(tester, harness), <String>['10 Run', '11 Walk', '12 Walk', '13 Walk']);
      await undo(tester, language);
      expect(await _days(tester, harness), <String>['10 Walk', '11 Walk', '12 Walk', '13 Walk']);
    });
  }

  final l10n = stringsOf('en');

  testWidgets('closing the question saves nothing and keeps the form', (tester) async {
    final harness = await openHarness(tester, 'en');
    await _add(tester, harness, 'Walk', 17, rule: _daily);
    await pumpScreen(tester, harness, const TodayScreen());
    await tapText(tester, 'Walk');
    await tester.enterText(find.byType(EditableText).first, 'Run');
    await tapText(tester, l10n.actionSave);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(AppointmentEditorScreen), findsOneWidget);
    expect((await _days(tester, harness)).first, '10 Walk');
  });

  testWidgets('a changed repetition cannot be for one date only', (tester) async {
    final harness = await openHarness(tester, 'en');
    await _add(tester, harness, 'Walk', 17, rule: _daily);
    await pumpScreen(tester, harness, const TodayScreen());
    await tapText(tester, 'Walk');
    await tapText(tester, l10n.planningRepeat);
    await tapText(tester, l10n.planningUnitWeek);
    await tapText(tester, l10n.actionDone);
    await tapText(tester, l10n.actionSave);
    expect(find.text(l10n.planningScopeOne), findsNothing);
    await tapText(tester, l10n.planningScopeAll);
    expect(await _days(tester, harness), <String>['10 Walk']);
    final series = (await tester.runAsync(harness.repositories.agenda.series.all))!.single;
    expect(series.recurrence!.weekdays, <int>{DateTime.thursday});
  });

  testWidgets('a swipe on a repeating one asks before it deletes', (tester) async {
    final harness = await openHarness(tester, 'en');
    await _add(tester, harness, 'Walk', 17, rule: _daily);
    await pumpScreen(tester, harness, const TodayScreen());
    await tester.drag(find.byType(AppointmentRow), const Offset(-220, 0));
    await settle(tester);
    expect(find.text(l10n.agendaDeleteRepeating), findsOneWidget);
    await tapText(tester, l10n.planningScopeOne);
    expect(await _days(tester, harness), <String>['11 Walk', '12 Walk', '13 Walk']);
  });

  testWidgets('a single one is deleted from the form without a question', (tester) async {
    final harness = await openHarness(tester, 'en');
    await _add(tester, harness, 'Dentist', 17);
    await pumpScreen(tester, harness, const TodayScreen());
    await tapText(tester, 'Dentist');
    await tapText(tester, l10n.agendaDelete);
    expect(await _days(tester, harness), isEmpty);
    await undo(tester, 'en');
    expect(await _days(tester, harness), <String>['10 Dentist']);
  });

  testWidgets('all day, and back to the hours it had', (tester) async {
    final harness = await openHarness(tester, 'en');
    await _add(tester, harness, 'Dentist', 17);
    await pumpScreen(tester, harness, const TodayScreen());
    await tapText(tester, 'Dentist');
    await tapLabel(tester, l10n.agendaAllDay);
    expect(find.text('5:00 PM'), findsNothing);
    await tapLabel(tester, l10n.agendaAllDay);
    expect(find.text(l10n.planningDayAndTime(l10n.planningToday, '5:00 PM')), findsOneWidget);
  });
}
