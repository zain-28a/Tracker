import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/repositories.dart';
import '../../../data/services/services.dart';
import '../../../domain/models/stored_record.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/entry_text.dart';
import 'live_timer.dart';
import 'task_timer_actions.dart';
import 'task_timer_sheet.dart';

/// Reads the live timer of the task with [taskId], or `null` when it is not
/// being timed.
Future<LiveTaskTimer?> readLiveTaskTimer(Repositories repositories, String taskId) async {
  final timer = await repositories.tasks.timers.of(taskId);
  if (timer == null) return null;
  final task = await repositories.tasks.tasks.get(timer.taskId);
  if (task == null || task.isDeleted) return null;
  return LiveTaskTimer(
    timer,
    task,
    colorOfTask(
      task,
      lists: await repositories.tasks.lists.all(),
      trackers: await repositories.trackers.all(),
    ),
  );
}

/// Starts timing the task with [taskId], as `startTrackerTimer` does for
/// trackers: at once, beside any other timer that is live; opening the timer
/// view when this task is already being timed.
///
/// It plays its own feedback, so give the control that calls it
/// `feedback: null`.
Future<void> startTaskTimer(
  BuildContext context, {
  required String taskId,
  bool openView = false,
}) async {
  final services = AppScope.of(context);
  final isTimed = await services.repositories.tasks.timers.of(taskId) != null;
  if (isTimed) {
    if (!context.mounted) return;
    services.feedback.play(FeedbackToken.selection);
    return showTaskTimerSheet(context, taskId);
  }
  try {
    await services.tasks.timers.start(taskId);
  } on RecordNotFoundException {
    return;
  }
  services.frontTimer.show(LiveTaskTimer.idOf(taskId));
  services.feedback.play(FeedbackToken.timerStart);
  if (openView && context.mounted) await showTaskTimerSheet(context, taskId);
}

/// Finishes the timer of the task, keeps its time and says so in an undo toast.
Future<void> finishTaskTimer(BuildContext context, String taskId) async {
  final services = AppScope.of(context);
  final toasts = UndoToastHost.of(context);
  final text = EntryText.of(context);
  final done = await TaskTimerActions(services).finish(taskId);
  services.feedback.play(FeedbackToken.timerStop);
  if (done == null) return;
  toasts.show(
    UndoToastData(
      message: text.l10n.tasksTimerKept(
        EntryText.isolate(text.duration(done.session.elapsed)),
        EntryText.isolate(done.task.title),
      ),
      undoLabel: text.l10n.actionUndo,
      onUndo: () => unawaited(done.undo.undo()),
    ),
  );
}

/// Throws the timer of the task away and says so in an undo toast.
Future<void> discardTaskTimer(BuildContext context, String taskId) async {
  final services = AppScope.of(context);
  final toasts = UndoToastHost.of(context);
  final l10n = context.l10n;
  final undo = await TaskTimerActions(services).discard(taskId);
  if (undo == null) return;
  toasts.show(
    UndoToastData(
      message: l10n.entryTimerDiscarded,
      undoLabel: l10n.actionUndo,
      onUndo: () => unawaited(undo.undo()),
    ),
  );
}
