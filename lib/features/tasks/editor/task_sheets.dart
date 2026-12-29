import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/tracker.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../../entry/entry_text.dart';
import '../../planning/planning_text.dart';
import '../../planning/wheels.dart';
import '../../trackers/library/tracker_row.dart' show actionIcon;
import '../../trackers/tracker_badge.dart';

/// Asks how long a task takes. [onChanged] runs with the answer, `null` for
/// "no estimate"; not at all when the sheet is closed without one.
Future<void> showEstimateSheet(
  BuildContext context, {
  required Duration? value,
  required ValueChanged<Duration?> onChanged,
}) {
  final l10n = context.l10n;
  final choice = ValueNotifier<Duration>(value ?? const Duration(minutes: 30));
  void answer(BuildContext sheet, Duration? value) {
    AppSheetController.of(sheet).close();
    onChanged(value);
  }

  return showAppSheet<void>(
    context,
    title: l10n.tasksEstimate,
    barrierLabel: l10n.actionClose,
    builder: (_) => ValueListenableBuilder<Duration>(
      valueListenable: choice,
      builder: (context, duration, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.sm,
            children: <Widget>[
              for (final minutes in const <int>[15, 30, 45, 60, 90, 120])
                AppChip(
                  label: l10n.durationShort(Duration(minutes: minutes)),
                  selected: duration.inMinutes == minutes,
                  onPressed: () => choice.value = Duration(minutes: minutes),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          DurationWheels(duration: duration, onChanged: (value) => choice.value = value),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    ),
    footer: (sheet) => Row(
      children: <Widget>[
        if (value != null) ...<Widget>[
          Expanded(
            child: GhostButton(label: l10n.tasksEstimateNone, onPressed: () => answer(sheet, null)),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: PrimaryButton(
            label: l10n.actionDone,
            onPressed: () => answer(sheet, choice.value > Duration.zero ? choice.value : null),
          ),
        ),
      ],
    ),
  );
}

/// Asks which tracker the time of a task is logged to, among those that can
/// be timed. [onChosen] runs once with the answer.
Future<void> showTrackerPicker(
  BuildContext context, {
  required String? current,
  required List<Tracker> trackers,
  required ValueChanged<Tracker?> onChosen,
}) {
  final l10n = context.l10n;
  return showAppSheet<void>(
    context,
    title: l10n.tasksTracker,
    barrierLabel: l10n.actionClose,
    builder: (sheet) {
      Widget row(Tracker? tracker, {required bool chosen}) => GroupedRow(
        leading: tracker == null ? null : TrackerBadge.of(tracker),
        title: tracker?.name ?? l10n.tasksTrackerNone,
        trailing: SizedBox.square(
          dimension: 20,
          child: chosen ? const Center(child: GlyphIcon(Glyph.check, size: 13)) : null,
        ),
        onPressed: () {
          AppSheetController.of(sheet).close();
          onChosen(tracker);
        },
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(l10n.tasksTrackerNote, style: AppText.body),
          const SizedBox(height: AppSpacing.md),
          GroupedList(
            children: <Widget>[
              row(null, chosen: trackers.every((tracker) => tracker.id != current)),
              for (final tracker in trackers) row(tracker, chosen: tracker.id == current),
            ],
          ),
        ],
      );
    },
  );
}

/// Lists the time spent on [task], latest first, each session with a way to
/// delete it. [context] is that of the screen.
Future<void> showSessionsSheet(BuildContext context, Task task) => showAppSheet<void>(
  context,
  title: context.l10n.tasksTimeSpent,
  barrierLabel: context.l10n.actionClose,
  builder: (_) => _Sessions(screen: context, task: task),
);

class _Sessions extends StatefulWidget {
  const _Sessions({required this.screen, required this.task});

  final BuildContext screen;
  final Task task;

  @override
  State<_Sessions> createState() => _SessionsState();
}

class _SessionsState extends State<_Sessions> {
  late final Stream<List<TaskSession>> _sessions = AppScope.of(context).repositories.tasks.sessions
      .watchTask(widget.task.id);

  Future<void> _delete(TaskSession session) async {
    final toasts = UndoToastHost.of(widget.screen);
    final l10n = context.l10n;
    final length = EntryText.isolate(l10n.durationShort(session.elapsed));
    final undo = await AppScope.of(context).tasks.timers.deleteSession(session.id);
    toasts.show(
      UndoToastData(
        message: l10n.tasksSessionDeleted(length),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(undo.undo()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<TaskSession>>(
    stream: _sessions,
    builder: (context, snapshot) {
      final sessions = snapshot.data;
      if (sessions == null) return const SizedBox(height: 60, width: double.infinity);
      final l10n = context.l10n;
      if (sessions.isEmpty) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Text(l10n.tasksNoSessions, style: AppText.body),
        );
      }
      final text = PlanningText.of(context);
      return GroupedList(
        children: <Widget>[
          for (final session in sessions.reversed)
            GroupedRow(
              key: ValueKey<String>(session.id),
              title: text.duration(session.elapsed),
              subtitle: l10n.planningDayAndTime(
                text.day(session.day),
                '${text.timeOf(session.startedAt)} – ${text.timeOf(session.endedAt)}',
              ),
              trailing: IconCircleButton(
                tone: CircleTone.plain,
                icon: actionIcon(Icons.delete_outline_rounded),
                semanticLabel: l10n.actionDelete,
                onPressed: () => unawaited(_delete(session)),
              ),
            ),
        ],
      );
    },
  );
}
