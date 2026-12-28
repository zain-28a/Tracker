import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'task_fixtures.dart';

void main() {
  group('moving', () {
    test('a later day is a postponement, recorded with from, to and when', () {
      final moved = movedTo(taskOn(10), 12, on: 10);
      expect(moved.workDate, TaskDate(dec(12)));
      final slip = moved.postponements.single;
      expect((slip.from, slip.to, slip.day), (TaskDate(dec(10)), TaskDate(dec(12)), dec(10)));
      final again = movedTo(moved, 15, on: 12);
      expect(again.postponementCount, 2);
      expect(again.firstPlannedFor, TaskDate(dec(10)));
    });

    test('a first plan, an earlier day and another time are not', () {
      expect(movedTo(taskOn(null), 12, on: 10).postponements, isEmpty);
      expect(movedTo(taskOn(12), 11, on: 10).postponements, isEmpty);
      final retimed = TaskPlanning.move(
        taskOn(10),
        TaskDate(dec(10), minutes: 900),
        at: DateTime(2026, 12, 10, 12),
        today: dec(10),
      );
      expect(retimed.workDate!.minutes, 900);
      expect(retimed.postponements, isEmpty);
    });

    test('moving to where it already is changes nothing', () {
      final task = taskOn(10);
      expect(identical(movedTo(task, 10, on: 10), task), isTrue);
    });

    test('taking out of the plan is recorded only once the day has passed', () {
      Task unplan(int on) =>
          TaskPlanning.unplan(taskOn(10), at: DateTime(2026, 12, on, 12), today: dec(on));
      expect(unplan(10).postponements, isEmpty);
      expect(unplan(10).workDate, isNull);
      expect(unplan(11).postponements.single.to, isNull);
    });
  });

  test('plan order: by time from the day start, then priority, deadline and age', () {
    final tasks = <Task>[
      taskOn(10, id: 'plain'),
      taskOn(10, id: 'night', minutes: 60),
      taskOn(10, id: 'due').copyWith(deadline: TaskDate(dec(11))),
      taskOn(10, id: 'evening', minutes: 20 * 60),
      taskOn(10, id: 'high').copyWith(priority: TaskPriority.high),
      taskOn(10, id: 'morning', minutes: 6 * 60),
    ]..sort(TaskPlanning.planOrder(fiveAm));
    expect(tasks.map((t) => t.id), <String>['morning', 'evening', 'night', 'high', 'due', 'plain']);
  });

  test('triage asks only about open tasks from earlier days, oldest first', () {
    final items = TaskTriage.pending(
      <Task>[
        taskOn(9, id: 'yesterday'),
        taskOn(10, id: 'today'),
        taskOn(7, id: 'older'),
        taskOn(8, id: 'done', doneOn: 8),
        taskOn(8, id: 'deleted').copyWith(deletedAt: fixtureInstant),
        taskOn(null, id: 'unplanned'),
      ],
      dec(10),
      fiveAm,
    );
    expect(items.map((i) => (i.task.id, i.plannedFor, i.daysLate)), <Object>[
      ('older', dec(7), 3),
      ('yesterday', dec(9), 1),
    ]);
  });

  group('adherence', () {
    test('is finished over planned; a day without a plan has no value', () {
      final tasks = <Task>[
        taskOn(10, id: 'a', doneOn: 10),
        taskOn(10, id: 'b'),
        taskOn(10, id: 'early', doneOn: 9),
        taskOn(10, id: 'late', doneOn: 11),
        taskOn(10, id: 'gone').copyWith(deletedAt: fixtureInstant),
        taskOn(null, id: 'free', doneOn: 10),
      ];
      final day = TaskAdherence.ofDay(tasks, dec(10));
      expect((day.planned, day.finished, day.value), (4, 2, 0.5));
      expect(TaskAdherence.ofDay(tasks, dec(11)).value, isNull);
    });

    test('a task put off on its day counts for that day and for the new one', () {
      final task = movedTo(taskOn(10), 12, on: 10).copyWith(completion: completionOn(12));
      final values = TaskAdherence.series(<Task>[task], dec(10), dec(12)).map((d) => d.value);
      expect(values, <double?>[0, null, 1]);
    });

    test('a task put off in the morning after counts for the day it was missed', () {
      final task = movedTo(taskOn(9), 10, on: 10);
      expect(TaskAdherence.ofDay(<Task>[task], dec(9)).value, 0);
    });

    test('replanning ahead of the day does not count against it', () {
      final task = movedTo(taskOn(11), 14, on: 9);
      expect(TaskAdherence.ofDay(<Task>[task], dec(11)).planned, 0);
    });

    test('a period is the mean of its planned days, whatever their size', () {
      final tasks = <Task>[
        taskOn(8, id: 'a', doneOn: 8),
        taskOn(10, id: 'b', doneOn: 10),
        taskOn(10, id: 'c'),
        taskOn(10, id: 'd'),
        taskOn(10, id: 'e'),
      ];
      expect(TaskAdherence.ofPeriod(tasks, dec(7), dec(11)), (1 + 0.25) / 2);
      expect(TaskAdherence.ofPeriod(tasks, dec(20), dec(21)), isNull);
    });
  });

  group('estimate accuracy', () {
    Task estimated(String id, int minutes, {bool done = true}) =>
        taskOn(10, id: id, doneOn: done ? 10 : null).copyWith(estimate: Duration(minutes: minutes));

    test('is the median of actual over estimate, sessions added up', () {
      final tasks = <Task>[estimated('a', 60), estimated('b', 30), estimated('c', 10)];
      final sessions = <TaskSession>[
        sessionOf('a', 30),
        sessionOf('a', 60),
        sessionOf('a', 500, deletedAt: fixtureInstant),
        sessionOf('b', 30),
        sessionOf('c', 100),
      ];
      final accuracy = EstimateAccuracy.of(tasks, sessions)!;
      expect((accuracy.ratio, accuracy.taskCount), (1.5, 3));
      final even = EstimateAccuracy.of(tasks.take(2), sessions)!;
      expect(even.ratio, 1.25);
    });

    test('leaves out open tasks and those missing either number', () {
      expect(
        EstimateAccuracy.of(
          <Task>[estimated('open', 10, done: false), estimated('idle', 10), taskOn(1, id: 'x')],
          <TaskSession>[sessionOf('open', 10), sessionOf('x', 10)],
        ),
        isNull,
      );
    });
  });
}
