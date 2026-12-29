import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../app/push_page.dart';
import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../tasks/editor/task_editor_screen.dart';
import '../../tasks/logic/task_actions.dart';
import '../../tasks/logic/task_text.dart';
import '../../tasks/task_menu.dart';
import '../../tasks/timer/task_timer_flow.dart';
import '../../tasks/triage_sheet.dart';
import '../../tasks/widgets/task_row.dart';
import '../../trackers/library/tracker_row.dart' show actionIcon;
import '../today_planning.dart';

/// The plan of the day: its tasks, done ones included, and a question about
/// those left over from earlier days. Nothing is carried over by itself.
class PlanSection extends StatelessWidget {
  /// Creates the section.
  const PlanSection({super.key, required this.planning});

  /// The day.
  final TodayPlanning planning;

  void _open(BuildContext context, Task task) =>
      unawaited(pushPage<void>(Navigator.of(context), (_) => TaskEditorScreen(taskId: task.id)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plan = planning.plan;
    final leftOver = planning.leftOverCount;
    final done = plan.where((task) => task.isDone).length;
    return DepthTile(
      padding: EdgeInsets.zero,
      clipContent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.tilePadding,
              AppSpacing.tilePadding,
              AppSpacing.tilePadding,
              AppSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.planTitle,
                      style: AppText.tileTitle.copyWith(color: AppColors.soft),
                    ),
                  ),
                ),
                if (plan.isNotEmpty)
                  Text(
                    AppFormat.ltr('$done / ${plan.length}'),
                    semanticsLabel: l10n.planProgress('$done', '${plan.length}'),
                    style: AppText.figureRow,
                  ),
              ],
            ),
          ),
          if (leftOver > 0)
            _LeftOver(
              count: leftOver,
              onPressed: () => unawaited(showTriageSheet(TaskActions(context))),
            ),
          for (final (i, task) in plan.indexed)
            GroupPosition(
              key: ValueKey<String>(task.id),
              isFirst: i == 0 && leftOver == 0,
              child: _row(context, task),
            ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, Task task) {
    final l10n = context.l10n;
    final actions = TaskActions(context);
    final quality = task.completion?.quality;
    final row = TaskRow(
      task: task,
      color: planning.colorOf(task),
      listName: planning.listNameOf(task),
      note: quality == null ? null : l10n.tasksQualityIs(TaskText.of(context).quality(quality)),
      onToggle: () => unawaited(actions.toggle(task)),
      onOpen: () => _open(context, task),
      onLongPress: () =>
          unawaited(showTaskMenu(actions, <Task>[task], onEdit: (task) => _open(context, task))),
      trailing: task.isDone
          ? quality != null
                ? null
                : IconCircleButton(
                    tone: CircleTone.plain,
                    icon: const Icon(Icons.star_outline_rounded, size: 20, color: AppColors.muted),
                    semanticLabel: l10n.planRate(task.title),
                    onPressed: () => unawaited(showRatingSheet(actions, task)),
                  )
          : planning.taskTimer?.task.id == task.id
          ? null
          : StartTimerButton(
              task: task,
              onPressed: () => unawaited(startTaskTimer(context, taskId: task.id)),
            ),
    );
    if (task.isDone) return row;
    return SwipeActionRow(
      mergeSemantics: false,
      startAction: SwipeAction(
        icon: (color) => actionIcon(Icons.wb_twilight_rounded, color),
        label: l10n.tasksPlanTomorrow,
        removesRow: true,
        onTriggered: () => unawaited(actions.planFor(<Task>[task], planning.day.date.next)),
      ),
      endAction: SwipeAction(
        icon: (color) => actionIcon(Icons.delete_outline_rounded, color),
        label: l10n.actionDelete,
        removesRow: task.recurrence == null,
        onTriggered: () => unawaited(deleteTasks(actions, <Task>[task])),
      ),
      child: row,
    );
  }
}

/// Says how many tasks of earlier days wait, and leads to the question.
class _LeftOver extends StatelessWidget {
  const _LeftOver({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GroupPosition(
    isFirst: true,
    child: GroupedRow(
      leading: const Icon(Icons.history_rounded, size: 20, color: AppColors.ink),
      title: context.l10n.planLeftOver(count),
      subtitle: context.l10n.planLeftOverHint,
      showChevron: true,
      onPressed: onPressed,
    ),
  );
}
