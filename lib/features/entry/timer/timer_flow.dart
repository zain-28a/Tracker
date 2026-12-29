import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/services/services.dart';
import '../../../domain/models/models.dart';
import '../../../ui/controls/controls.dart';
import '../../tasks/timer/live_timer.dart';
import '../entry_text.dart';
import '../sheet_flow.dart';
import 'timer_controller.dart';
import 'timer_question.dart';
import 'timer_sheet.dart';

/// Starts a timer for the tracker with [trackerId]: the "Start" quick action.
///
/// * It starts at once, beside any other timer that is live (owner decision
///   61), and opens the timer view only when [openView] is set.
/// * When this tracker is already being timed, it opens the timer view.
/// * When a "once a day" tracker already holds a value that the session would
///   replace, it asks first. The question takes the place of the open sheet,
///   if there is one.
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
  final live = await services.repositories.timers.of(trackerId);
  if (!context.mounted) return;
  if (live != null) {
    services.feedback.play(FeedbackToken.selection);
    return showTimerSheet(context, trackerId);
  }
  if (tracker.entryMode == EntryMode.once) {
    final today = services.today;
    final value = (await services.repositories.entries.inRange(
      today,
      today,
      trackerId: trackerId,
    )).where((entry) => !entry.isSkip).lastOrNull?.values[field.id];
    if (!context.mounted) return;
    if (value != null) {
      services.feedback.play(FeedbackToken.selection);
      return _askAboutReplacing(context, tracker: tracker, value: value);
    }
  }
  await _start(context, trackerId, openView: openView);
}

/// Starts, whatever the day already holds.
Future<void> _start(BuildContext context, String trackerId, {required bool openView}) async {
  final services = AppScope.of(context);
  try {
    await services.timerService.start(trackerId);
  } on RecordNotFoundException {
    return;
  }
  services.frontTimer.show(LiveTrackerTimer.idOf(trackerId));
  services.feedback.play(FeedbackToken.timerStart);
  if (openView && context.mounted) await showTimerSheet(context, trackerId);
}

/// Finishes the timer of the tracker, logs it and says so in an undo toast. Undoing
/// takes the entry back and lets the timer go on.
///
/// When the session would replace the value a "once a day" tracker already
/// holds for the day, nothing is finished yet: the timer view opens, which
/// says so above its own "Finish". Pass [warned] when the user has just been
/// told.
Future<void> finishLiveTimer(BuildContext context, String trackerId, {bool warned = false}) async {
  final services = AppScope.of(context);
  if (!warned) {
    final atRisk = await TimerActions(services).valueAtRisk(trackerId);
    if (!context.mounted) return;
    if (atRisk != null) {
      services.feedback.play(FeedbackToken.warning);
      return showTimerSheet(context, trackerId);
    }
  }
  final toasts = UndoToastHost.of(context);
  final text = EntryText.of(context);
  final done = await TimerActions(services).finish(trackerId);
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

/// Throws the timer of the tracker away and says so in an undo toast. Undoing brings
/// it back as if it had never stopped.
Future<void> discardLiveTimer(BuildContext context, String trackerId) async {
  final services = AppScope.of(context);
  final toasts = UndoToastHost.of(context);
  final l10n = context.l10n;
  final undo = await TimerActions(services).discard(trackerId);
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
