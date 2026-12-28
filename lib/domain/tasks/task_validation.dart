import 'task.dart';

/// A reason a task cannot be saved.
enum TaskIssue {
  /// The title is empty.
  missingTitle,

  /// A step has an empty title.
  missingSubtaskTitle,

  /// The estimate is not longer than zero.
  invalidEstimate,

  /// The task repeats but has neither a work date nor a deadline to repeat
  /// from.
  repeatWithoutDate,
}

/// Validation of a task before it is saved.
extension TaskValidation on Task {
  /// Everything wrong with the task; empty when it can be saved.
  Set<TaskIssue> validate() => <TaskIssue>{
    if (title.trim().isEmpty) TaskIssue.missingTitle,
    if (subtasks.any((step) => step.title.trim().isEmpty)) TaskIssue.missingSubtaskTitle,
    if (estimate != null && estimate!.inSeconds <= 0) TaskIssue.invalidEstimate,
    if (recurrence != null && workDate == null && deadline == null && occurrence == null)
      TaskIssue.repeatWithoutDate,
  };
}
