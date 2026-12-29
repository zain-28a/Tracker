import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/services/services.dart';
import '../../../data/tasks/task_timer_busy.dart';
import '../../../domain/models/models.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../tasks/timer/live_timer_question.dart';
import '../../tasks/timer/task_timer_sheet.dart';
import '../entry_text.dart';
import '../sheet_flow.dart';
import 'timer_controller.dart';
import 'timer_question.dart';
import 'timer_sheet.dart';

/// Starts a timer for the tracker with [trackerId]: the "Start" quick action.
///
/// * With no timer live it starts at once, and opens the timer view only
///   when [openView] is set.
/// * When this tracker is already being timed, it opens the timer view.
/// * When another tracker or a task is, or when a "once a day" tracker already holds a
///   value that the session would replace, it asks first. The question takes
///   the place of the open sheet, if there is one.
///
/// It plays its own feedback, so give the control that calls it
/// `feedback: null`. Does nothing for a tracker without a timed field.
Future<void> startTrackerTimer(
  BuildContext context, {
  required String trackerId,
  bool openView = false,
}) async {
  final services = AppScope.of(context);
  final tracker = await services.repositories.trackers.get(trackerId);
  final field = tracker?.timerField;
  if (tracker == null || tracker.isDeleted || field == null) return;
  final live = await services.repositories.timer.get();
  if (!context.mounted) return;
  if (live != null) {
    services.feedback.play(FeedbackToken.selection);
    if (live.trackerId == trackerId) return showTimerSheet(context);
    return askAboutLiveTimer(context, nextName: tracker.name, startNext: _startNext(trackerId));
  }
  if (await services.repositories.tasks.timer.get() != null) {
    if (!context.mounted) return;
    services.feedback.play(FeedbackToken.selection);
    return askAboutLiveTimer(context, nextName: tracker.name, startNext: _startNext(trackerId));
  }
  if (!context.mounted) return;
  if (tracker.entryMode == EntryMode.once) {
    final today = services.today;
    final value = (await services.repositories.entries.inRange(
      today,
      today,
      trackerId: trackerId,
    )).where((entry) => !entry.isSkip).firstOrNull?.values[field.id];
    if (!context.mounted) return;
    if (value != null) {
      services.feedback.play(FeedbackToken.selection);
      return _askAboutReplacing(context, tracker: tracker, value: value);
    }
  }
  await _start(context, trackerId, openView: openView);
}

Future<void> Function(BuildContext context) _startNext(String trackerId) =>
    (context) => startTrackerTimer(context, trackerId: trackerId, openView: true);

/// Starts, whatever the day already holds.
Future<void> _start(BuildContext context, String trackerId, {required bool openView}) async {
  final services = AppScope.of(context);
  try {
    await services.timerService.start(trackerId);
  } on TimerBusyException {
    // A second tap got here first: that timer is the one to show.
    if (context.mounted) await showTimerSheet(context);
    return;
  } on TaskTimerBusyException {
    if (context.mounted) await showTaskTimerSheet(context);
    return;
  } on RecordNotFoundException {
    return;
  }
  services.feedback.play(FeedbackToken.timerStart);
  if (openView && context.mounted) await showTimerSheet(context);
}

/// Finishes the live timer, logs it and says so in an undo toast. Undoing
/// takes the entry back and lets the timer go on.
///
/// When the session would replace the value a "once a day" tracker already
/// holds for the day, nothing is finished yet: the timer view opens, which
/// says so above its own "Finish". Pass [warned] when the user has just been
/// told.
Future<void> finishLiveTimer(BuildContext context, {bool warned = false}) async {
  final services = AppScope.of(context);
  if (!warned) {
    final atRisk = await TimerActions(services).valueAtRisk();
    if (!context.mounted) return;
    if (atRisk != null) {
      services.feedback.play(FeedbackToken.warning);
      return showTimerSheet(context);
    }
  }
  final toasts = UndoToastHost.of(context);
  final text = EntryText.of(context);
  final done = await TimerActions(services).finish();
  if (done == null) return;
  services.feedback.play(FeedbackToken.timerStop);
  toasts.show(
    UndoToastData(
      message: text.l10n.entryTimerLogged(
        EntryText.isolate(text.duration(done.elapsed)),
        EntryText.isolate(done.tracker.name),
      ),
      undoLabel: text.l10n.actionUndo,
      onUndo: () => unawaited(done.undo.undo()),
    ),
  );
}

/// Throws the live timer away and says so in an undo toast. Undoing brings
/// it back as if it had never stopped.
Future<void> discardLiveTimer(BuildContext context) async {
  final services = AppScope.of(context);
  final toasts = UndoToastHost.of(context);
  final l10n = context.l10n;
  final undo = await TimerActions(services).discard();
  if (undo == null) return;
  toasts.show(
    UndoToastData(
      message: l10n.entryTimerDiscarded,
      undoLabel: l10n.actionUndo,
      onUndo: () => unawaited(undo.undo()),
    ),
  );
}

Future<void> _askAboutReplacing(
  BuildContext context, {
  required Tracker tracker,
  required FieldValue value,
}) {
  final l10n = context.l10n;
  return openFlowPage(
    context,
    title: l10n.entryTimerReplaceTitle,
    builder: (context) => TimerQuestion(note: timerReplaceNote(context, tracker, value)),
    footer: (_) => TimerAnswers(
      primary: l10n.entryTimerStartAnyway,
      onPrimary: (context) => _start(context, tracker.id, openView: true),
    ),
  );
}

/// Says that finishing replaces [value], which [tracker] holds for the day.
String timerReplaceNote(BuildContext context, Tracker tracker, FieldValue value) =>
    context.l10n.entryTimerReplaceNote(
      EntryText.isolate(tracker.name),
      EntryText.isolate(EntryText.of(context).timed(value)),
    );

/// The live timer as a row: the tracker, whether it runs and its clock.
class LiveTimerRow extends StatelessWidget {
  /// Shows [state] of [tracker].
  const LiveTimerRow({
    super.key,
    required this.tracker,
    required this.state,
    required this.onPressed,
  });

  /// The tracker being timed.
  final Tracker tracker;

  /// The live timer.
  final TimerState state;

  /// Opens the timer view.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final clock = AppScope.of(context).clock;
    return GroupedRow(
      leading: ColorDot(color: Color(tracker.color)),
      title: tracker.name,
      subtitle: state.isRunning ? context.l10n.entryTimerRunning : context.l10n.entryTimerPaused,
      trailing: RollingClock(
        elapsed: () => state.elapsed(clock.now()),
        running: state.isRunning,
        style: AppText.figureMedium,
      ),
      showChevron: true,
      onPressed: onPressed,
    );
  }
}
