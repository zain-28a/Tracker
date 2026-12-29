import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/quick_add/quick_add_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/tasks/task_fixtures.dart';
import '../../support/domain_fixtures.dart';

/// Noon on Thursday, 10 December 2026.
QuickAddDraft _read(
  String line, {
  QuickAddKind kind = QuickAddKind.task,
  Set<String> dismissed = const <String>{},
  Set<QuickAddHalf> otherHalf = const <QuickAddHalf>{},
  DateTime? now,
}) => QuickAddDraft.read(
  line,
  kind: kind,
  now: now ?? DateTime(2026, 12, 10, 12),
  rule: fiveAm,
  dismissed: dismissed,
  otherHalf: otherHalf,
);

Task _task(QuickAddDraft draft) => draft.toTask(taskOn(null), today: dec(10));

void main() {
  test('a line fills every part of a task', () {
    final task = _task(_read('مراجعة فيزياء بكرا 5 المسا لمدة ساعة #جامعة قبل الأحد'));
    expect(task.title, 'مراجعة فيزياء');
    expect(task.workDate, TaskDate(dec(11), minutes: 17 * 60));
    expect(task.deadline, TaskDate(dec(13)));
    expect(task.estimate, const Duration(hours: 1));
    expect(task.tags, <String>['جامعة']);
  });

  test('a part of the day gives a task no hour', () {
    expect(_task(_read('gym tomorrow morning')).workDate, TaskDate(dec(11)));
  });

  test('an appointment keeps the words it has no use for', () {
    final draft = _read(
      'Dinner tomorrow at 8pm #family !high before Sunday',
      kind: QuickAddKind.appointment,
    );
    expect(draft.title, contains('#family'));
    expect(draft.title, contains('!high'));
    expect(draft.title, contains('before Sunday'));
    expect(draft.appointmentTime, TimedSpan.lasting(WallDateTime.at(dec(11), 20), 60));
  });

  test('an appointment without a time takes the day; without a day it waits', () {
    final day = _read('Holiday tomorrow', kind: QuickAddKind.appointment);
    expect(day.appointmentTime, AllDaySpan.on(dec(11)));
    expect(day.isComplete, isTrue);
    expect(_read('Holiday', kind: QuickAddKind.appointment).isComplete, isFalse);
    expect(_read('Holiday').isComplete, isTrue);
    expect(_read('tomorrow').isComplete, isFalse);
  });

  group('the other half of the day', () {
    const start = <QuickAddHalf>{QuickAddHalf.start};

    test('stays on the day that was typed', () {
      final draft = _read('Call tomorrow at 6', otherHalf: start);
      expect(_read('Call tomorrow at 6').start!.minuteOfDay, 18 * 60);
      expect(draft.start!.minuteOfDay, 6 * 60);
      expect(draft.start!.date, dec(11));
    });

    test('goes on to the next one when no day was typed', () {
      // At noon, 6 is this evening; 6 in the morning is tomorrow's.
      final draft = _read('Call at 6', otherHalf: start);
      expect(draft.start!.instant, DateTime(2026, 12, 11, 6));
      expect(draft.start!.date, dec(11));
    });

    test('before the day begins it belongs to the night before', () {
      final draft = _read('Train every Friday at 3', otherHalf: start);
      expect(draft.start!.instant, DateTime(2026, 12, 11, 3));
      expect(draft.start!.date, dec(10));
      expect(draft.taskRule!.weekdays, <int>{DateTime.thursday});
      expect(draft.calendarRule!.weekdays, <int>{DateTime.friday});
    });

    test('is not touched when the hour was clear', () {
      expect(_read('Call at 6pm', otherHalf: start).start!.minuteOfDay, 18 * 60);
    });
  });

  test('repeating: a task counts logical days, an appointment calendar dates', () {
    const line = 'Shift every Friday at 3am';
    final task = _task(_read(line));
    expect(task.workDate, TaskDate(dec(10), minutes: 180));
    expect(task.recurrence!.weekdays, <int>{DateTime.thursday});
    final appointment = _read(line, kind: QuickAddKind.appointment);
    expect(appointment.calendarRule!.weekdays, <int>{DateTime.friday});
    expect(appointment.appointmentTime!.firstDate, dec(11));
    expect(_task(_read('Read every day')).recurrence!.unit, RecurrenceUnit.day);
  });
}
