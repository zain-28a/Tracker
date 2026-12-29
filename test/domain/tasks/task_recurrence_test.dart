import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'task_fixtures.dart';

void main() {
  const daily = Recurrence(unit: RecurrenceUnit.day);
  const weekly = Recurrence(unit: RecurrenceUnit.week);
  final now = DateTime.utc(2026, 12, 10, 12);

  Task anchored(Task task, {Task? previous, bool restart = false}) => TaskRecurrence.anchor(
    task,
    previous: previous,
    newSeriesId: () => 'series',
    restart: restart,
  );
  Task? next(Task task, int closedOn) =>
      TaskRecurrence.next(task, closedOn: dec(closedOn), now: now, newId: SequentialIds().newId);

  group('next', () {
    test('copies what the task is and resets what happened to it', () {
      final task = anchored(
        taskOn(10, minutes: 540).copyWith(
          recurrence: daily,
          note: 'n',
          listId: 'l',
          trackerId: 't',
          tags: <String>['x'],
          priority: TaskPriority.low,
          estimate: const Duration(minutes: 5),
          subtasks: const <Subtask>[Subtask(id: 's', title: 'step', isDone: true)],
          completion: completionOn(10),
        ),
      );
      final result = next(task, 10)!;
      expect(result.workDate, TaskDate(dec(11), minutes: 540));
      expect(result.isOpen, isTrue);
      expect((result.subtasks.single.title, result.subtasks.single.isDone), ('step', false));
      expect(result.subtasks.single.id, isNot('s'));
      expect(
        (result.note, result.listId, result.trackerId, result.tags, result.priority),
        ('n', 'l', 't', task.tags, TaskPriority.low),
      );
      expect(result.estimate, task.estimate);
      expect(result.occurrence!.seriesId, 'series');
      expect(TaskRecurrence.isUntouched(result), isTrue);
    });

    test('a postponed weekly task returns on its own weekday and time', () {
      final task = anchored(taskOn(7, minutes: 600).copyWith(recurrence: weekly));
      final late = TaskPlanning.move(task, TaskDate(dec(9), minutes: 1200), at: now, today: dec(8));
      final result = next(late, 9)!;
      expect(result.workDate, TaskDate(dec(14), minutes: 600));
      expect(result.postponements, isEmpty);
    });

    test('missed dates do not pile up', () {
      final task = anchored(taskOn(7).copyWith(recurrence: daily));
      expect(next(task, 10)!.workDate!.date, dec(11));
    });

    test('finishing early does not repeat the same date', () {
      final task = anchored(taskOn(10).copyWith(recurrence: daily));
      expect(next(task, 8)!.workDate!.date, dec(11));
    });

    test('a deadline keeps its distance from the work date', () {
      final task = anchored(
        taskOn(7).copyWith(recurrence: weekly, deadline: TaskDate(dec(9), minutes: 60)),
      );
      expect(next(task, 7)!.deadline, TaskDate(dec(16), minutes: 60));
    });

    test('a task repeating by its deadline comes back unplanned', () {
      final task = anchored(
        taskOn(null).copyWith(
          deadline: TaskDate(dec(1)),
          recurrence: const Recurrence(unit: RecurrenceUnit.month),
        ),
      );
      final planned = movedTo(task, 1, on: 1);
      final result = next(planned, 1)!;
      expect(result.workDate, isNull);
      expect(result.deadline, TaskDate(LogicalDate(2027, 1, 1)));
    });

    test('a first task off the chosen weekdays is one of the count', () {
      // Monday the 7th, repeating on Tuesdays.
      Task counted(int count) => anchored(
        taskOn(7).copyWith(
          recurrence: weekly.copyWith(weekdays: <int>{DateTime.tuesday}, count: count),
        ),
      );
      final second = next(counted(3), 7)!;
      expect(second.workDate!.date, dec(8));
      final third = next(second, 8)!;
      expect(third.workDate!.date, dec(15));
      expect(next(third, 15), isNull);
      expect(next(counted(1), 7), isNull);

      // Starting the series anew keeps what is left: two, this one included.
      final changed = second.copyWith(
        recurrence: second.recurrence!.copyWith(weekdays: <int>{DateTime.wednesday}),
      );
      expect(anchored(changed, previous: second).recurrence!.count, 2);
    });

    test('ends with the rule', () {
      final counted = anchored(taskOn(10).copyWith(recurrence: daily.copyWith(count: 2)));
      final second = next(counted, 10)!;
      expect(second.workDate!.date, dec(11));
      expect(next(second, 11), isNull);
      expect(
        next(anchored(taskOn(10).copyWith(recurrence: daily.copyWith(until: dec(10)))), 10),
        isNull,
      );
      expect(next(taskOn(10), 10), isNull);
    });
  });

  group('anchor', () {
    final task = anchored(taskOn(7).copyWith(recurrence: weekly));

    test('a moved task keeps its series unless the series is moved', () {
      final moved = task.copyWith(workDate: TaskDate(dec(8)));
      expect(anchored(moved, previous: task).occurrence, task.occurrence);
      final restarted = anchored(moved, previous: task, restart: true).occurrence!;
      expect((restarted.seriesId, restarted.start, restarted.date), ('series', dec(8), dec(8)));
    });

    test('a new ending keeps the start, a new pattern restarts', () {
      final moved = task.copyWith(workDate: TaskDate(dec(9)));
      final ending = moved.copyWith(recurrence: weekly.copyWith(count: 3));
      expect(anchored(ending, previous: task).occurrence!.start, dec(7));
      final pattern = moved.copyWith(recurrence: daily);
      expect(anchored(pattern, previous: task).occurrence!.start, dec(9));
    });

    test('removing the rule removes the occurrence', () {
      expect(anchored(task.copyWith(recurrence: null), previous: task).occurrence, isNull);
    });

    test('an unplanned task goes on from where its series stood', () {
      final unplanned = task.copyWith(workDate: null, recurrence: daily);
      expect(anchored(unplanned, previous: task).occurrence!.start, dec(7));
    });

    test('a series that follows the deadline goes on doing so when planned', () {
      final rent = anchored(taskOn(null).copyWith(deadline: TaskDate(dec(1)), recurrence: weekly));
      final planned = rent.copyWith(workDate: TaskDate(dec(3)), deadline: TaskDate(dec(4)));
      final moved = anchored(planned, previous: rent, restart: true).occurrence!;
      expect((moved.date, moved.followsDeadline), (dec(4), true));
    });
  });
}
