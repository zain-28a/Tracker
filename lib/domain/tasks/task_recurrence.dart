import '../../core/time/logical_day.dart';
import '../models/json.dart';
import 'task.dart';
import 'task_date.dart';
import 'task_parts.dart';

/// How a repeating task moves from one occurrence to the next.
///
/// Only one occurrence of a series is open at a time. Finishing or dropping
/// it creates the next, so missed occurrences never pile up.
abstract final class TaskRecurrence {
  /// Gives [task] the [TaskOccurrence] that matches its rule.
  ///
  /// * Without a rule, the occurrence is cleared.
  /// * A new rule, or one whose pattern changed since [previous], starts at
  ///   the task's work date, or at its deadline when it has no work date.
  /// * When only the ending changed (until, count) or nothing did, the
  ///   series goes on as it was. [restart] starts it at the task's date
  ///   anyway: "move the whole series".
  ///
  /// The task must have a work date, a deadline or a previous occurrence.
  static Task anchor(
    Task task, {
    required Task? previous,
    required String Function() newSeriesId,
    bool restart = false,
  }) {
    final rule = task.recurrence;
    if (rule == null) return task.copyWith(occurrence: null);
    final old = previous?.occurrence;
    final oldRule = previous?.recurrence;
    final samePattern =
        oldRule != null && oldRule.copyWith(until: rule.until, count: rule.count) == rule;
    if (old != null && samePattern && !restart) return task.copyWith(occurrence: old);
    // A series that follows the deadline goes on doing so, also while this
    // occurrence has a work date.
    final byDeadline =
        task.deadline != null && (task.workDate == null || (old?.followsDeadline ?? false));
    final own = byDeadline ? task.deadline : task.workDate;
    return task.copyWith(
      occurrence: TaskOccurrence(
        seriesId: old?.seriesId ?? newSeriesId(),
        start: own?.date ?? old!.date,
        date: own?.date ?? old!.date,
        followsDeadline: own == null ? old!.followsDeadline : byDeadline,
      ),
    );
  }

  /// The task that follows [task] in its series once it is done with on
  /// [closedOn], or `null` when it does not repeat or the series has ended.
  ///
  /// It falls on the first date of the rule after both this occurrence and
  /// [closedOn]: finishing a daily task three days late asks for tomorrow,
  /// not for the days in between. A series limited to a number of times
  /// counts the dates that went by.
  ///
  /// The next task keeps the title, note, list, tags, priority, estimate,
  /// tracker and rule. Its steps are unticked, and it has no postponements.
  /// The time of day is the one first planned, whatever this occurrence was
  /// moved to; a deadline keeps its distance from the work date.
  static Task? next(
    Task task, {
    required LogicalDate closedOn,
    required DateTime now,
    required String Function() newId,
  }) {
    final rule = task.recurrence;
    final current = task.occurrence;
    if (rule == null || current == null) return null;
    final after = closedOn.isAfter(current.date) ? closedOn : current.date;
    final date = rule.next(current.start, after);
    if (date == null) return null;

    final TaskDate? workDate;
    final TaskDate? deadline;
    if (current.followsDeadline) {
      workDate = null;
      deadline = TaskDate(date, minutes: task.deadline?.minutes);
    } else {
      final shift = date.differenceInDays(current.date);
      workDate = TaskDate(date, minutes: task.firstPlannedFor?.minutes);
      deadline = task.deadline?.onDay(task.deadline!.date.addDays(shift));
    }
    return Task(
      id: newId(),
      title: task.title,
      note: task.note,
      listId: task.listId,
      tags: task.tags,
      priority: task.priority,
      workDate: workDate,
      deadline: deadline,
      estimate: task.estimate,
      subtasks: List<Subtask>.unmodifiable(<Subtask>[
        for (final step in task.subtasks) Subtask(id: newId(), title: step.title),
      ]),
      recurrence: rule,
      occurrence: TaskOccurrence(
        seriesId: current.seriesId,
        start: current.start,
        date: date,
        followsDeadline: current.followsDeadline,
      ),
      trackerId: task.trackerId,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Whether [task] was created by its series and not touched since, so it
  /// can be taken away again when the task before it is reopened.
  static bool isUntouched(Task task) =>
      task.isOpen && task.occurrence != null && sameInstant(task.createdAt, task.updatedAt);
}
