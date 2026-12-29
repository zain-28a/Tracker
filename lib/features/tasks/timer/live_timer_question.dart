import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/entry_text.dart';
import '../../entry/sheet_flow.dart';
import '../../entry/timer/timer_controller.dart';
import '../../entry/timer/timer_flow.dart';
import '../../entry/timer/timer_question.dart';
import '../../entry/timer/timer_sheet.dart';
import 'task_timer_flow.dart';
import 'task_timer_sheet.dart';

/// Asks what to do with the live timer before another one starts: one timer
/// runs at a time, whether it times a tracker or a task. [startNext] runs once
/// the way is free; [nextName] is what it will time.
///
/// The question takes the place of the open sheet, if there is one.
Future<void> askAboutLiveTimer(
  BuildContext context, {
  required String nextName,
  required Future<void> Function(BuildContext context) startNext,
}) async {
  UndoToastHost.maybeOf(context)?.dismiss();
  final services = AppScope.of(context);
  final busy = context.l10n.entryTimerBusyNote(EntryText.isolate(nextName));
  final String note;
  final Widget row;
  final Future<void> Function(BuildContext context) finish;
  final Future<void> Function(BuildContext context) discard;
  if (await services.repositories.timer.get() case final live?) {
    final tracker = await services.repositories.trackers.get(live.trackerId);
    final atRisk = await TimerActions(services).valueAtRisk();
    if (tracker == null || !context.mounted) return;
    note = atRisk == null ? busy : '$busy\n\n${timerReplaceNote(context, tracker, atRisk)}';
    row = Builder(
      builder: (context) =>
          LiveTimerRow(tracker: tracker, state: live, onPressed: () => showTimerSheet(context)),
    );
    finish = (context) => finishLiveTimer(context, warned: true);
    discard = discardLiveTimer;
  } else {
    final live = await readLiveTaskTimer(services.repositories);
    if (!context.mounted) return;
    if (live == null) {
      // It ended while we looked, or its task is gone: nothing to ask about.
      await services.tasks.timers.discard();
      if (context.mounted) await startNext(context);
      return;
    }
    note = busy;
    row = Builder(
      builder: (context) =>
          LiveTaskTimerRow(live: live, onPressed: () => showTaskTimerSheet(context)),
    );
    finish = finishTaskTimer;
    discard = discardTaskTimer;
  }

  Future<void> replace(BuildContext context, Future<void> Function(BuildContext) end) async {
    await end(context);
    if (context.mounted) await startNext(context);
  }

  final l10n = context.l10n;
  await openFlowPage(
    context,
    title: l10n.entryTimerBusyTitle,
    builder: (_) => TimerQuestion(
      note: note,
      child: GroupedList(children: <Widget>[row]),
    ),
    footer: (_) => TimerAnswers(
      primary: l10n.entryTimerFinishAndStart,
      onPrimary: (context) => replace(context, finish),
      secondary: l10n.entryTimerDiscardAndStart,
      onSecondary: (context) => replace(context, discard),
    ),
  );
}
