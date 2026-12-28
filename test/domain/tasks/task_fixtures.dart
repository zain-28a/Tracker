// Short ways to make tasks and sessions for the task tests.

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/tasks/tasks.dart';

import '../../support/domain_fixtures.dart';

/// The default day rule: 05:00.
const LogicalDay fiveAm = LogicalDay();

/// A task planned for [day] December 2026, or for no day.
Task taskOn(int? day, {String id = 'a', int? minutes, int? doneOn}) => Task(
  id: id,
  title: 'Task $id',
  workDate: day == null ? null : TaskDate(dec(day), minutes: minutes),
  completion: doneOn == null ? null : completionOn(doneOn),
  createdAt: fixtureInstant,
  updatedAt: fixtureInstant,
);

/// A completion at noon on [day] December 2026.
TaskCompletion completionOn(int day, {int? quality}) =>
    TaskCompletion(at: DateTime(2026, 12, day, 12), day: dec(day), quality: quality);

/// [task] moved to [to] December by a user acting on [on] December.
Task movedTo(Task task, int to, {required int on}) =>
    TaskPlanning.move(task, TaskDate(dec(to)), at: DateTime(2026, 12, on, 12), today: dec(on));

/// A session of [minutes] on the task [taskId].
TaskSession sessionOf(String taskId, int minutes, {String id = 's', DateTime? deletedAt}) {
  final start = DateTime.utc(2026, 12, 10, 9);
  return TaskSession(
    id: id,
    taskId: taskId,
    day: dec(10),
    startedAt: start,
    endedAt: start.add(Duration(minutes: minutes)),
    elapsed: Duration(minutes: minutes),
    createdAt: start,
    updatedAt: start,
    deletedAt: deletedAt,
  );
}
