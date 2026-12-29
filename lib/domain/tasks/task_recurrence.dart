import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../recurrence/recurrence.dart';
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
  ///   the task's work date, or at its deadline when it has no work date. So
  ///   does a series that followed a deadline the task no longer has.
  /// * When only the ending changed (until, count) or nothing did, the
  ///   series goes on as it was, but a time of day edited on the series' own
  ///   date holds for the later ones too. [restart] starts it at the task's
  ///   date and time anyway: "move the whole series".
  /// * A series that starts anew keeps its length: a count the user left as
  ///   it was is lowered by the dates that already went by.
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
    if (old == null || oldRule == null) {
      return task.copyWith(occurrence: _startAt(task, null, newSeriesId()));
    }

    final samePattern = oldRule.copyWith(until: rule.until, count: rule.count) == rule;
    final lostDeadline = old.followsDeadline && task.deadline == null && task.workDate != null;
    final fresh = _startAt(task, old, old.seriesId);
    // A date that did not move is no reason to start again: the 28 February
    // of a task for the 31st must not turn it into one for the 28th.
    if (samePattern && !lostDeadline && (!restart || fresh.date == old.date)) {
      final retimed =
          !old.followsDeadline &&
          task.workDate?.date == old.date &&
          (restart || task.workDate != previous!.workDate);
      return task.copyWith(
        occurrence: TaskOccurrence(
          seriesId: old.seriesId,
          start: old.start,
          date: old.date,
          minutes: retimed ? task.workDate!.minutes : old.minutes,
          followsDeadline: old.followsDeadline,
        ),
      );
    }
    final count = rule.count;
    if (count == null || count != oldRule.count) return task.copyWith(occurrence: fresh);
    final left = count - _countBefore(oldRule, old.start, old.date);
    return task.copyWith(
      occurrence: fresh,
      recurrence: rule.copyWith(count: left < 1 ? 1 : left),
    );
  }

  /// The occurrence of a series that starts at the date of [task], or where
  /// [old] stood when it has none. A series that follows the deadline goes on
  /// doing so, also while this occurrence has a work date.
  static TaskOccurrence _startAt(Task task, TaskOccurrence? old, String seriesId) {
    final byDeadline =
        task.deadline != null && (task.workDate == null || (old?.followsDeadline ?? false));
    final own = byDeadline ? task.deadline : task.workDate;
    final date = own?.date ?? old!.date;
    return TaskOccurrence(
      seriesId: seriesId,
      start: date,
      date: date,
      minutes: own == null ? old!.minutes : (byDeadline ? null : own.minutes),
      followsDeadline: own == null ? old!.followsDeadline : byDeadline,
    );
  }

  /// The task that follows [task] in its series once it is done with on
  /// [closedOn], or `null` when it does not repeat or the series has ended.
  ///
  /// It falls on the first date of the rule after both this occurrence and
  /// [closedOn]: finishing a daily task three days late asks for tomorrow,
  /// not for the days in between. A series limited to a number of times
  /// counts the dates that went by, the task it began with among them.
  ///
  /// The next task keeps the title, note, list, tags, priority, estimate,
  /// tracker, reminders and rule. Its steps are unticked, and it has no postponements.
  /// The time of day is the one of the series, whatever this occurrence was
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
    final date = _nextDate(rule, current.start, after);
    if (date == null) return null;

    final TaskDate? workDate;
    final TaskDate? deadline;
    if (current.followsDeadline) {
      workDate = null;
      deadline = TaskDate(date, minutes: task.deadline?.minutes);
    } else {
      final shift = date.differenceInDays(current.date);
      workDate = TaskDate(date, minutes: current.minutes);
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
        minutes: current.minutes,
        followsDeadline: current.followsDeadline,
      ),
      reminders: task.reminders,
      trackerId: task.trackerId,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Whether a series starts on a date its own rule does not fall on: a task
  /// for Monday that repeats every Tuesday. That task is the first of the
  /// series all the same, so it takes one from the rule's count.
  static bool _startsOffPattern(Recurrence rule, LogicalDate start) =>
      !rule.copyWith(until: null, count: null).includes(start, start);

  static LogicalDate? _nextDate(Recurrence rule, LogicalDate start, LogicalDate after) {
    final count = rule.count;
    if (count == null || !_startsOffPattern(rule, start)) return rule.next(start, after);
    return count == 1 ? null : rule.copyWith(count: count - 1).next(start, after);
  }

  static int _countBefore(Recurrence rule, LogicalDate start, LogicalDate date) =>
      rule.countBefore(start, date) +
      (date.isAfter(start) && _startsOffPattern(rule, start) ? 1 : 0);

  /// Whether [task] was created by its series and not touched since, so it
  /// can be taken away again when the task before it is reopened.
  static bool isUntouched(Task task) =>
      task.isOpen && task.occurrence != null && sameInstant(task.createdAt, task.updatedAt);
}
