import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/time/logical_day.dart';
import '../../../data/tasks/task_change.dart';
import '../../../data/tasks/task_service.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/entry_text.dart';
import '../../planning/planning_text.dart';

/// What the rows, menus and sheets do to tasks, each with the toast that
/// takes it back.
///
/// It keeps the [context] of a screen, which outlives the sheets opened from
/// it. Actions take one or many tasks and are one step to undo.
class TaskActions {
  /// Creates the actions for the screen at [context].
  const TaskActions(this.context);

  /// The screen.
  final BuildContext context;

  TaskService get _service => AppScope.of(context).tasks.tasks;

  static List<String> _ids(Iterable<Task> tasks) => <String>[for (final task in tasks) task.id];

  /// Finishes [tasks].
  Future<void> complete(Iterable<Task> tasks) =>
      _run(() => _service.complete(_ids(tasks)), (l10n, text, change) {
        final next = change.created.length == 1 ? change.created.single : null;
        final day = next?.workDate ?? next?.deadline;
        return change.changed.length == 1 && day != null
            ? l10n.tasksCompletedNext(_title(change), text.taskDate(day, inSentence: true))
            : l10n.tasksCompletedToast(change.changed.length, _title(change));
      });

  /// Takes the mark of [task] away again.
  Future<void> reopen(Task task) => _run(
    () => _service.reopen(<String>[task.id]),
    (l10n, text, change) => l10n.tasksReopenedToast(_title(change)),
  );

  /// Finishes an open task, reopens a finished one.
  Future<void> toggle(Task task) => task.isDone ? reopen(task) : complete(<Task>[task]);

  /// Rates the finished [task], or clears its rating.
  Future<void> rate(Task task, int? quality) => _run(
    () => _service.rate(task.id, quality),
    (l10n, text, change) => quality == null
        ? l10n.tasksRatingCleared(_title(change))
        : l10n.tasksRatedToast(_title(change), l10n.entryRatingOf(quality, 5)),
  );

  /// Puts [tasks] in the plan of [day].
  Future<void> planFor(Iterable<Task> tasks, LogicalDate day) =>
      _run(() => _service.planFor(_ids(tasks), day), (l10n, text, change) {
        final count = change.changed.length;
        final late = count == 1 && change.changed.single.isPlannedPastDeadline(text.rule);
        return late
            ? l10n.tasksPlannedPastDeadline(_title(change), text.day(day, inSentence: true))
            : l10n.tasksPlannedToast(count, _title(change), text.day(day, inSentence: true));
      });

  /// Takes [tasks] out of the plan.
  Future<void> unplan(Iterable<Task> tasks) => _run(
    () => _service.unplan(_ids(tasks)),
    (l10n, text, change) => l10n.tasksUnplannedToast(change.changed.length, _title(change)),
  );

  /// Moves [tasks] to [list], or out of any list.
  Future<void> moveTo(Iterable<Task> tasks, TaskList? list) => _run(
    () => _service.moveToList(_ids(tasks), list?.id),
    (l10n, text, change) => list == null
        ? l10n.tasksMovedOutToast(change.changed.length, _title(change))
        : l10n.tasksMovedToast(change.changed.length, _title(change), EntryText.isolate(list.name)),
  );

  /// Adds and removes tags.
  Future<void> tag(
    Iterable<Task> tasks, {
    Iterable<String> add = const <String>[],
    Iterable<String> remove = const <String>[],
  }) => _run(
    () => _service.tag(_ids(tasks), add: add, remove: remove),
    (l10n, text, change) => l10n.tasksTaggedToast(change.changed.length, _title(change)),
  );

  /// Deletes [tasks]. Of repeating ones only this occurrence goes, unless
  /// [endSeries] is set.
  Future<void> delete(Iterable<Task> tasks, {bool endSeries = false}) => _run(
    () => _service.delete(_ids(tasks), endSeries: endSeries),
    (l10n, text, change) => l10n.tasksDeletedToast(change.changed.length, _title(change)),
  );

  /// Brings [task] back from the deleted ones.
  Future<void> restore(Task task) async {
    final (toasts, l10n, feedback) = _surroundings();
    final service = _service;
    await service.restore(<String>[task.id]);
    feedback.play(FeedbackToken.success);
    toasts.show(
      UndoToastData(
        message: l10n.tasksRestoredToast(EntryText.isolate(task.title)),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(service.delete(<String>[task.id], endSeries: true)),
      ),
    );
  }

  /// Carries out the answers about tasks left over from earlier days.
  Future<void> triage(Map<String, TriageDecision> answers) => _run(
    () => _service.triage(answers),
    (l10n, text, change) => l10n.tasksTriagedToast(change.changed.length),
  );

  (UndoToastHostState, AppLocalizations, FeedbackService) _surroundings() =>
      (UndoToastHost.of(context), context.l10n, AppScope.of(context).feedback);

  static String _title(TaskChange change) =>
      change.isEmpty ? '' : EntryText.isolate(change.changed.first.title);

  Future<void> _run(
    Future<TaskChange> Function() action,
    String Function(AppLocalizations l10n, PlanningText text, TaskChange change) message,
  ) async {
    // Looked up first: the screen may be gone afterwards.
    final (toasts, l10n, _) = _surroundings();
    final text = PlanningText.of(context);
    final change = await action();
    if (change.isEmpty) return;
    toasts.show(
      UndoToastData(
        message: message(l10n, text, change),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(change.undo.undo()),
      ),
    );
  }
}
