import '../../core/time/logical_day.dart';
import '../models/stored_record.dart';
import 'task.dart';

/// How one day's plan went.
class TaskDayAdherence {
  /// Creates a day's figures.
  const TaskDayAdherence({required this.day, required this.planned, required this.finished});

  /// The day.
  final LogicalDate day;

  /// How many tasks were planned for the day.
  final int planned;

  /// How many of them were finished by the end of the day.
  final int finished;

  /// [finished] over [planned], 0 to 1, or `null` when nothing was planned:
  /// such a day enters no average.
  double? get value => planned == 0 ? null : finished / planned;
}

/// Task adherence: finished over planned.
///
/// A task counts as planned for a day when the day is its work date, or when
/// it was postponed away from that day once the day had begun. So putting
/// today's task off to tomorrow still counts for today, while moving
/// Friday's task on a Tuesday does not count for Friday.
///
/// It counts as finished for that day when it was completed on or before it.
/// Finishing a task late does not mend the day it was missed on. Deleted
/// tasks are left out, as deleted trackers are. Do not pass a period that
/// runs past today.
abstract final class TaskAdherence {
  /// The figures of one [day].
  static TaskDayAdherence ofDay(Iterable<Task> tasks, LogicalDate day) =>
      series(tasks, day, day).single;

  /// The figures of every day from [first] to [last], both included.
  static List<TaskDayAdherence> series(Iterable<Task> tasks, LogicalDate first, LogicalDate last) {
    final planned = <LogicalDate, int>{};
    final finished = <LogicalDate, int>{};
    for (final task in tasks) {
      if (task.isDeleted) continue;
      final doneOn = task.completion?.day;
      for (final day in plannedDays(task)) {
        if (day.isBefore(first) || day.isAfter(last)) continue;
        planned[day] = (planned[day] ?? 0) + 1;
        if (doneOn != null && !doneOn.isAfter(day)) finished[day] = (finished[day] ?? 0) + 1;
      }
    }
    return <TaskDayAdherence>[
      for (var day = first; !day.isAfter(last); day = day.next)
        TaskDayAdherence(day: day, planned: planned[day] ?? 0, finished: finished[day] ?? 0),
    ];
  }

  /// The adherence of a period: the mean of the days that had a plan, or
  /// `null` when none had.
  static double? ofPeriod(Iterable<Task> tasks, LogicalDate first, LogicalDate last) {
    final values = <double>[for (final day in series(tasks, first, last)) ?day.value];
    return values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;
  }

  /// The days whose adherence [task] counts for.
  static Set<LogicalDate> plannedDays(Task task) => <LogicalDate>{
    ?task.workDate?.date,
    for (final slip in task.postponements)
      if (slip.missedItsDay) slip.from.date,
  };
}
