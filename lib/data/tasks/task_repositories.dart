import '../../core/time/logical_day.dart';
import '../../domain/tasks/tasks.dart';
import '../repositories.dart';

/// The user's tasks. Repositories store records as given; the meaning of a
/// change belongs to `TaskService`.
abstract interface class TaskRepository implements RecordRepository<Task> {
  /// Every task that is not deleted, finished ones included, oldest first:
  /// what the timeline and the figures read.
  Stream<List<Task>> watchAll();

  /// The tasks still to be done, oldest first.
  Stream<List<Task>> watchOpen();

  /// The plan of [day]: its tasks, finished ones included, oldest first.
  /// Sort with `TaskPlanning.planOrder` to show them.
  Stream<List<Task>> watchPlan(LogicalDate day);

  /// The open tasks planned for a day before [today]. Feed them to
  /// `TaskTriage.pending`.
  Stream<List<Task>> watchLeftOver(LogicalDate today);

  /// One task, deleted or not; `null` when it does not exist.
  Stream<Task?> watch(String id);

  /// The tasks of one repeating series, deleted ones included, by occurrence
  /// date.
  Future<List<Task>> forSeries(String seriesId);

  /// Stores every task of [save] and removes the ones with the ids in
  /// [remove] **for good**, all in one transaction. Removing is only for
  /// taking back a task the app itself created a moment ago.
  Future<void> write({Iterable<Task> save, Iterable<String> remove});
}

/// The user's task lists.
abstract interface class TaskListRepository implements RecordRepository<TaskList> {
  /// The live lists, in the user's order.
  Stream<List<TaskList>> watchAll();

  /// Sets the order, as `TrackerRepository.reorder` does.
  Future<void> reorder(List<String> orderedIds, DateTime at);
}

/// The time spent on tasks.
abstract interface class TaskSessionRepository implements RecordRepository<TaskSession> {
  /// Every live session, oldest first.
  Stream<List<TaskSession>> watchAll();

  /// The live sessions of one task, oldest first.
  Stream<List<TaskSession>> watchTask(String taskId);

  /// The live sessions of the days from [first] to [last], both included,
  /// oldest first.
  Stream<List<TaskSession>> watchRange(LogicalDate first, LogicalDate last);

  /// Removes for good every session of the tasks with [taskIds].
  Future<void> purgeForTasks(Iterable<String> taskIds);
}

/// The one live task timer.
abstract interface class TaskTimerRepository {
  /// The live timer, or `null` when none is running or paused.
  Stream<TaskTimer?> watch();

  /// One-off read of the live timer.
  Future<TaskTimer?> get();

  /// Stores [timer] as the live one.
  Future<void> save(TaskTimer timer);

  /// Removes the live timer.
  Future<void> clear();
}

/// Everything stored about tasks. It sits beside `Repositories` and shares
/// its database.
abstract interface class TaskRepositories {
  /// The tasks.
  TaskRepository get tasks;

  /// The lists.
  TaskListRepository get lists;

  /// The sessions.
  TaskSessionRepository get sessions;

  /// The live timer.
  TaskTimerRepository get timer;
}
