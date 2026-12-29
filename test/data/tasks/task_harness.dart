// The task services over the shared data harness and its in-memory database.

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/data/services/services.dart';
import 'package:disciline/data/tasks/tasks_data.dart';
import 'package:disciline/domain/tasks/tasks.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

/// Task services, storage and a movable clock. Starts at noon on
/// 10 December 2026, local time.
class TaskHarness {
  TaskHarness._(this.base, this.services);

  /// Opens a harness with an empty database.
  static Future<TaskHarness> open() async {
    final base = await DataHarness.open();
    return TaskHarness._(
      base,
      TaskServices(
        context: ServiceContext(
          repositories: base.repositories,
          clock: base.clock,
          ids: base.services.ids,
          currentLogicalDay: () => const LogicalDay(),
        ),
        repositories: SembastTaskRepositories(base.repositories.database),
        entries: base.services.entryService,
      ),
    );
  }

  /// Trackers, entries, the clock and the database.
  final DataHarness base;

  /// The services under test.
  final TaskServices services;

  /// The task use cases.
  TaskService get tasks => services.tasks;

  /// The timer use cases.
  TaskTimerService get timers => services.timers;

  /// The stored tasks.
  TaskRepository get stored => services.repositories.tasks;

  /// Saves a task with the id [id] planned for [day] December, changed by
  /// [edit].
  Future<Task> add(String id, {int? day, Task Function(Task task)? edit}) {
    final task = Task(
      id: id,
      title: 'Task $id',
      workDate: day == null ? null : TaskDate(dec(day)),
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
    );
    return tasks.save(edit == null ? task : edit(task));
  }

  /// The stored task [id].
  Future<Task> read(String id) async => (await stored.get(id))!;

  /// The ids of every live task.
  Future<Set<String>> liveIds() async => (await stored.all()).map((t) => t.id).toSet();

  /// Moves the clock forward.
  void wait(int minutes) => base.clock.advance(Duration(minutes: minutes));

  /// Closes the database.
  Future<void> close() => base.repositories.close();
}
