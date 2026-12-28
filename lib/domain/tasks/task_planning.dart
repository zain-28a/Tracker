import '../../core/time/logical_day.dart';
import 'task.dart';
import 'task_date.dart';
import 'task_parts.dart';

/// The rules for putting a task on a day and moving it to another.
///
/// These functions change the plan only; stamping `updatedAt` and storing
/// is the service's job.
abstract final class TaskPlanning {
  /// Puts [task] on [to].
  ///
  /// Moving it to a **later day** than the one it was planned for is a
  /// postponement and is recorded. A first plan, an earlier day, or another
  /// time on the same day is not. [at] is the present instant and [today]
  /// its logical day.
  static Task move(Task task, TaskDate to, {required DateTime at, required LogicalDate today}) {
    final from = task.workDate;
    if (from == to) return task;
    if (from == null || !to.date.isAfter(from.date)) return task.copyWith(workDate: to);
    return _slip(task, from, to, at, today);
  }

  /// Takes [task] out of the plan, leaving it without a work date. When its
  /// day had already passed the slip is recorded, so that day keeps showing
  /// what was planned for it.
  static Task unplan(Task task, {required DateTime at, required LogicalDate today}) {
    final from = task.workDate;
    if (from == null) return task;
    if (!from.date.isBefore(today)) return task.copyWith(workDate: null);
    return _slip(task, from, null, at, today);
  }

  static Task _slip(Task task, TaskDate from, TaskDate? to, DateTime at, LogicalDate today) =>
      task.copyWith(
        workDate: to,
        postponements: List<Postponement>.unmodifiable(<Postponement>[
          ...task.postponements,
          Postponement(from: from, to: to, at: at, day: today),
        ]),
      );

  /// The order a day's plan is shown in: tasks with a time first, by time
  /// (counted from the start of the logical day, so 01:00 comes last); then
  /// the more important, the sooner due, and the older.
  static Comparator<Task> planOrder(LogicalDay rule) => (a, b) {
    int compareDates(TaskDate? x, TaskDate? y, DateTime Function(TaskDate date) instant) {
      if (x == null || y == null) return x == y ? 0 : (x == null ? 1 : -1);
      return instant(x).compareTo(instant(y));
    }

    TaskDate? timed(Task task) => (task.workDate?.hasTime ?? false) ? task.workDate : null;
    final byTime = compareDates(timed(a), timed(b), (date) => date.startIn(rule));
    if (byTime != 0) return byTime;
    final byPriority = b.priority.index.compareTo(a.priority.index);
    if (byPriority != 0) return byPriority;
    final byDeadline = compareDates(a.deadline, b.deadline, (date) => date.endIn(rule));
    if (byDeadline != 0) return byDeadline;
    final byAge = a.createdAt.compareTo(b.createdAt);
    return byAge != 0 ? byAge : a.id.compareTo(b.id);
  };
}
