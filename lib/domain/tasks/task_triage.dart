import '../../core/time/logical_day.dart';
import 'task.dart';
import 'task_planning.dart';

/// An unfinished task from an earlier day that the user has to answer for.
class TriageItem {
  /// Creates an item.
  const TriageItem({required this.task, required this.plannedFor, required this.daysLate});

  /// The task, as stored.
  final Task task;

  /// The day it was planned for.
  final LogicalDate plannedFor;

  /// Whole days from [plannedFor] to today, at least 1.
  final int daysLate;
}

/// What the user decided about one left-over task.
sealed class TriageDecision {
  const TriageDecision();
}

/// Do it today.
class TriageToday extends TriageDecision {
  /// Creates the decision.
  const TriageToday();
}

/// Do it on a later day.
class TriagePostpone extends TriageDecision {
  /// Creates the decision to move the task to [to], a day after today.
  const TriagePostpone(this.to);

  /// The new day.
  final LogicalDate to;
}

/// Drop it. Of a repeating task only this occurrence is dropped.
class TriageDelete extends TriageDecision {
  /// Creates the decision.
  const TriageDelete();
}

/// The morning question: what about the tasks that were planned for an
/// earlier day and never finished? Until each is answered it stays where it
/// was; nothing is carried over silently.
abstract final class TaskTriage {
  /// The tasks to ask about on [today], the oldest day first and each day in
  /// plan order.
  static List<TriageItem> pending(Iterable<Task> tasks, LogicalDate today, LogicalDay rule) {
    final order = TaskPlanning.planOrder(rule);
    final leftOver = <Task>[
      for (final task in tasks)
        if (task.isLeftOver(today)) task,
    ];
    leftOver.sort((a, b) {
      final byDay = a.workDate!.date.compareTo(b.workDate!.date);
      return byDay != 0 ? byDay : order(a, b);
    });
    return <TriageItem>[
      for (final task in leftOver)
        TriageItem(
          task: task,
          plannedFor: task.workDate!.date,
          daysLate: today.differenceInDays(task.workDate!.date),
        ),
    ];
  }
}
