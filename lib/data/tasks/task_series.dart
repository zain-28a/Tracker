import '../../core/time/logical_day.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/tasks/tasks.dart';
import '../services/service_context.dart';
import 'task_repositories.dart';

/// What `TaskService` needs to know about the stored occurrences of a
/// repeating task: whether to create the next one, and which one may be taken
/// away again. It only reads; the caller holds the task lane and writes.
class TaskSeries {
  /// Creates the reader.
  const TaskSeries(this._context, this._tasks);

  final ServiceContext _context;
  final TaskRepositories _tasks;

  /// The occurrence to create once [task] is done with on [closedOn], or
  /// `null` when it does not repeat, has ended, or already went on.
  Future<Task?> nextOf(Task task, {required LogicalDate closedOn}) async {
    final current = task.occurrence;
    if (task.recurrence == null || current == null) return null;
    // The series went on past this one when a later occurrence is open, or
    // was dealt with under the same start: a later finished date must not be
    // asked for twice, nor an ended series come back to life. (An occurrence
    // from before the series was moved says nothing about the dates now.)
    final wentOn = (await _laterThan(task))
        .any((later) => later.isOpen || later.occurrence!.start == current.start);
    if (wentOn) return null;
    return TaskRecurrence.next(
      task,
      closedOn: closedOn,
      now: _context.now(),
      newId: _context.ids.newId,
    );
  }

  /// Whether a task its series created can vanish without losing anything:
  /// never edited, and no time spent on it.
  Future<bool> isUnused(Task task) async {
    if (!TaskRecurrence.isUntouched(task)) return false;
    if ((await _tasks.timer.get())?.taskId == task.id) return false;
    return (await _tasks.sessions.watchTask(task.id).first).isEmpty;
  }

  /// Every occurrence after [task] in its series, deleted ones included.
  Future<List<Task>> _laterThan(Task task) async {
    final current = task.occurrence;
    if (current == null) return const <Task>[];
    return <Task>[
      for (final other in await _tasks.tasks.forSeries(current.seriesId))
        if (other.occurrence!.date.isAfter(current.date)) other,
    ];
  }

  /// The occurrence that directly followed [task], when it can be taken away
  /// again. Once the series went further, the open occurrence belongs to
  /// another day and stays.
  Future<List<Task>> unusedNext(Task task) async {
    final later = await _laterThan(task);
    return later.length == 1 && await isUnused(later.single) ? later : const <Task>[];
  }

  /// The ids of the open occurrences in the series of the tasks [ids].
  Future<Set<String>> openIn(Set<String> ids) async {
    final found = <String>{};
    for (final id in ids) {
      final task = await _tasks.tasks.get(id);
      final current = task?.occurrence;
      if (task == null || task.isDeleted || current == null) continue;
      for (final other in await _tasks.tasks.forSeries(current.seriesId)) {
        if (other.isOpen) found.add(other.id);
      }
    }
    return found;
  }

  /// Whether [removed], an occurrence that was taken away, has since been
  /// replaced by another for the same date or a later one.
  Future<bool> isReplaced(Task removed) async {
    final own = removed.occurrence!;
    final series = await _tasks.tasks.forSeries(own.seriesId);
    return series.any((task) => !task.isDeleted && !task.occurrence!.date.isBefore(own.date));
  }
}
