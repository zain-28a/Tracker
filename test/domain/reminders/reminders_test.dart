import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/reminders/reminder.dart';
import 'package:disciline/domain/reminders/reminder_times.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

void main() {
  const rule = LogicalDay();
  final created = DateTime.utc(2026, 12);
  Task task({TaskDate? work, TaskDate? deadline, List<int> reminders = const <int>[0]}) => Task(
    id: 'a',
    title: 'Essay',
    createdAt: created,
    updatedAt: created,
    workDate: work,
    deadline: deadline,
    reminders: reminders,
  );
  List<DateTime> times(Task task, [DateTime? now]) => <DateTime>[
    for (final r in task.remindersAfter(now ?? DateTime(2026, 12, 10, 12), rule)) r.at,
  ];

  test('a time counts back from itself, a day from nine in the morning', () {
    final timed = task(
      work: TaskDate(dec(12), minutes: 17 * 60),
      reminders: <int>[0, 90, 1440],
    );
    expect(times(timed), <DateTime>[
      DateTime(2026, 12, 12, 17),
      DateTime(2026, 12, 12, 15, 30),
      DateTime(2026, 12, 11, 17),
    ]);
    expect(times(task(work: TaskDate(dec(12)), reminders: <int>[0, 1440])), <DateTime>[
      DateTime(2026, 12, 12, 9),
      DateTime(2026, 12, 11, 9),
    ]);
  });

  test('the small hours belong to the night after the day', () {
    final late = task(work: TaskDate(dec(12), minutes: 2 * 60));
    expect(times(late), <DateTime>[DateTime(2026, 12, 13, 2)]);
    expect(late.remindersAfter(DateTime(2026, 12, 10), rule).single.day, dec(13));
  });

  test('the work date comes before the deadline', () {
    final both = task(work: TaskDate(dec(12)), deadline: TaskDate(dec(20)));
    expect(times(both).single.day, 12);
    final due = task(deadline: TaskDate(dec(20)));
    expect(times(due).single.day, 20);
    expect(due.remindersAfter(DateTime(2026, 12, 10), rule).single.isDeadline, isTrue);
  });

  test('nothing for what is past, done, deleted or without a day', () {
    final today = task(work: TaskDate(dec(10), minutes: 12 * 60));
    expect(times(today), isEmpty);
    expect(times(today, DateTime(2026, 12, 10, 11, 59)), hasLength(1));
    final open = task(work: TaskDate(dec(12)));
    expect(
      times(
        open.copyWith(
          completion: TaskCompletion(at: created, day: dec(1)),
        ),
      ),
      isEmpty,
    );
    expect(times(open.copyWith(deletedAt: created)), isEmpty);
    expect(times(task()), isEmpty);
  });

  test('reminders are stored, and a file without them still reads', () {
    final stored = task(work: TaskDate(dec(12)), reminders: <int>[0, 60]);
    expect(Task.fromJson(stored.toJson()), stored);
    expect(Task.fromJson(stored.toJson()..remove('reminders')).reminders, isEmpty);
    expect(stored == stored.copyWith(reminders: <int>[0]), isFalse);
  });

  test('a repeating task hands its reminders on', () {
    final daily = TaskRecurrence.anchor(
      task(
        work: TaskDate(dec(10)),
        reminders: <int>[0, 60],
      ).copyWith(recurrence: const Recurrence(unit: RecurrenceUnit.day)),
      previous: null,
      newSeriesId: () => 's',
    );
    final next = TaskRecurrence.next(daily, closedOn: dec(10), now: created, newId: () => 'b')!;
    expect(next.reminders, <int>[0, 60]);
    expect(times(next).last, DateTime(2026, 12, 11, 8));
  });

  test('something that loses its time keeps whole days', () {
    expect(ReminderTimes.forWholeDay(<int>[5, 30, 1440]), <int>[0, 1440]);
    expect(ReminderTimes.forWholeDay(<int>[]), isEmpty);
  });

  test('what a tap leads to survives the trip', () {
    expect(ReminderSubject.decode('{"task":"a","at":1}'), isA<TaskSubject>());
    final subject = ReminderSubject.decode('{"series":"s","date":"2026-12-10"}');
    expect((subject! as AppointmentSubject).date, dec(10));
    for (final bad in <String>['', 'x', '[]', '{"series":"s","date":"soon"}']) {
      expect(ReminderSubject.decode(bad), isNull, reason: bad);
    }
  });
}
