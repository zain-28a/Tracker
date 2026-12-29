import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/services/services.dart';
import '../../../domain/models/models.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../entry_text.dart';
import '../sheet_flow.dart';
import 'timer_controller.dart';
import 'timer_sheet.dart';

/// Starts a timer for the tracker with [trackerId]: the "Start" quick action.
///
/// * With no timer live it starts at once, and opens the timer view only
///   when [openView] is set.
/// * When this tracker is already being timed, it opens the timer view.
/// * When another tracker is, or when a "once a day" tracker already holds a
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
    return _askAboutLive(context, live: live, next: tracker);
  }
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

/// Starts, whatever the day already holds.
Future<void> _start(BuildContext context, String trackerId, {required bool openView}) async {
  final services = AppScope.of(context);
  try {
    await services.timerService.start(trackerId);
  } on TimerBusyException {
    // A second tap got here first: that timer is the one to show.
    if (context.mounted) await showTimerSheet(context);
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

Future<void> _askAboutLive(
  BuildContext context, {
  required TimerState live,
  required Tracker next,
}) async {
  final services = AppScope.of(context);
  final current = await services.repositories.trackers.get(live.trackerId);
  final atRisk = await TimerActions(services).valueAtRisk();
  if (current == null || !context.mounted) return;
  final l10n = context.l10n;
  final busy = l10n.entryTimerBusyNote(EntryText.isolate(next.name));

  Future<void> replace(BuildContext context, Future<void> Function(BuildContext) end) async {
    await end(context);
    if (context.mounted) await startTrackerTimer(context, trackerId: next.id, openView: true);
  }

  await openFlowPage(
    context,
    title: l10n.entryTimerBusyTitle,
    builder: (context) => _Question(
      note: atRisk == null ? busy : '$busy\n\n${_replaceNote(context, current, atRisk)}',
      child: GroupedList(
        children: <Widget>[
          LiveTimerRow(tracker: current, state: live, onPressed: () => showTimerSheet(context)),
        ],
      ),
    ),
    footer: (_) => _Answers(
      primary: l10n.entryTimerFinishAndStart,
      onPrimary: (context) => replace(context, (context) => finishLiveTimer(context, warned: true)),
      secondary: l10n.entryTimerDiscardAndStart,
      onSecondary: (context) => replace(context, discardLiveTimer),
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
    builder: (context) => _Question(note: _replaceNote(context, tracker, value)),
    footer: (_) => _Answers(
      primary: l10n.entryTimerStartAnyway,
      onPrimary: (context) => _start(context, tracker.id, openView: true),
    ),
  );
}

String _replaceNote(BuildContext context, Tracker tracker, FieldValue value) =>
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

class _Question extends StatelessWidget {
  const _Question({required this.note, this.child});

  final String note;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Text(note, style: AppText.body.copyWith(color: AppColors.soft)),
      if (child != null) ...<Widget>[const SizedBox(height: AppSpacing.lg), child!],
      const SizedBox(height: AppSpacing.sm),
    ],
  );
}

/// The answers to a question; the first one taken wins.
class _Answers extends StatefulWidget {
  const _Answers({
    required this.primary,
    required this.onPrimary,
    this.secondary,
    this.onSecondary,
  });

  final String primary;
  final Future<void> Function(BuildContext context) onPrimary;
  final String? secondary;
  final Future<void> Function(BuildContext context)? onSecondary;

  @override
  State<_Answers> createState() => _AnswersState();
}

class _AnswersState extends State<_Answers> {
  bool _answered = false;

  void _answer(Future<void> Function(BuildContext context) action) {
    if (_answered) return;
    _answered = true;
    unawaited(action(context));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      PrimaryButton(label: widget.primary, onPressed: () => _answer(widget.onPrimary)),
      if (widget.secondary != null) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        GhostButton(label: widget.secondary!, onPressed: () => _answer(widget.onSecondary!)),
      ],
    ],
  );
}
