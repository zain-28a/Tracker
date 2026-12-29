import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/repositories.dart';
import '../../../data/services/services.dart';
import '../../../data/tasks/task_timer_busy.dart';
import '../../../domain/models/stored_record.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/entry_text.dart';
import 'live_timer.dart';
import 'live_timer_question.dart';
import 'task_timer_actions.dart';
import 'task_timer_sheet.dart';

/// Reads the live task timer with its task, or `null` when no task is timed.
Future<LiveTaskTimer?> readLiveTaskTimer(Repositories repositories) async {
  final timer = await repositories.tasks.timer.get();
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
/// trackers: at once when nothing is in the way; opening the timer view when
/// this task is already being timed; asking first when something else is.
///
/// It plays its own feedback, so give the control that calls it
/// `feedback: null`.
Future<void> startTaskTimer(
  BuildContext context, {
  required String taskId,
  bool openView = false,
}) async {
  final services = AppScope.of(context);
  final repositories = services.repositories;
  final task = await repositories.tasks.tasks.get(taskId);
  if (task == null || !task.isOpen) return;
  final live = await repositories.tasks.timer.get();
  final isBusy = live != null || await repositories.timer.get() != null;
  if (!context.mounted) return;
  if (live?.taskId == taskId) {
    services.feedback.play(FeedbackToken.selection);
    return showTaskTimerSheet(context);
  }
  Future<void> startNext(BuildContext context) =>
      startTaskTimer(context, taskId: taskId, openView: true);
  if (isBusy) {
    services.feedback.play(FeedbackToken.selection);
    return askAboutLiveTimer(context, nextName: task.title, startNext: startNext);
  }
  try {
    await services.tasks.timers.start(taskId);
  } on TimerBusyException {
    if (context.mounted) {
      await askAboutLiveTimer(context, nextName: task.title, startNext: startNext);
    }
    return;
  } on TaskTimerBusyException {
    if (context.mounted) await showTaskTimerSheet(context);
    return;
  } on RecordNotFoundException {
    return;
  }
  services.feedback.play(FeedbackToken.timerStart);
  if (openView && context.mounted) await showTaskTimerSheet(context);
}

/// Finishes the live task timer, keeps its time and says so in an undo toast.
Future<void> finishTaskTimer(BuildContext context) async {
  final services = AppScope.of(context);
  final toasts = UndoToastHost.of(context);
  final text = EntryText.of(context);
  final done = await TaskTimerActions(services).finish();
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

/// Throws the live task timer away and says so in an undo toast.
Future<void> discardTaskTimer(BuildContext context) async {
  final services = AppScope.of(context);
  final toasts = UndoToastHost.of(context);
  final l10n = context.l10n;
  final undo = await TaskTimerActions(services).discard();
  if (undo == null) return;
  toasts.show(
    UndoToastData(
      message: l10n.entryTimerDiscarded,
      undoLabel: l10n.actionUndo,
      onUndo: () => unawaited(undo.undo()),
    ),
  );
}

/// The live task timer as a row: the task, whether it runs and its clock.
class LiveTaskTimerRow extends StatelessWidget {
  /// Shows [live].
  const LiveTaskTimerRow({super.key, required this.live, required this.onPressed});

  /// The timer with its task.
  final LiveTaskTimer live;

  /// Opens the timer view.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final clock = AppScope.of(context).clock;
    return GroupedRow(
      leading: ColorDot(color: live.color),
      title: live.name,
      subtitle: live.isRunning ? context.l10n.entryTimerRunning : context.l10n.entryTimerPaused,
      trailing: RollingClock(
        elapsed: () => live.elapsed(clock.now()),
        running: live.isRunning,
        style: AppText.figureMedium,
      ),
      showChevron: true,
      onPressed: onPressed,
    );
  }
}
