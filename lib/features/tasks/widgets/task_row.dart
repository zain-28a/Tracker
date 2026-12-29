import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../trackers/library/presence_column.dart';
import '../logic/task_text.dart';
import 'priority_mark.dart';
import 'task_check.dart';

/// One task: the mark that finishes it, its title, what there is to know
/// about it and, at the end, one more control. The rest of the row opens it.
class TaskRow extends StatelessWidget {
  /// Creates the row.
  const TaskRow({
    super.key,
    required this.task,
    required this.color,
    required this.onToggle,
    required this.onOpen,
    this.onLongPress,
    this.showsDay = false,
    this.listName,
    this.note,
    this.selected,
    this.trailing,
  });

  /// The task.
  final Task task;

  /// The colour of its list.
  final Color color;

  /// Finishes or reopens it; `null` for a task that cannot be, such as a
  /// deleted one.
  final VoidCallback? onToggle;

  /// Opens it.
  final VoidCallback? onOpen;

  /// Begins a selection.
  final VoidCallback? onLongPress;

  /// Whether the second line names the day it is planned for.
  final bool showsDay;

  /// The name of its list, where the list is not plain from the place.
  final String? listName;

  /// Takes the place of the second line.
  final String? note;

  /// Whether it is chosen while tasks are being selected; `null` when they
  /// are not.
  final bool? selected;

  /// A control at the end, 44 wide, beside the row's own tap.
  final Widget? trailing;

  static const double _checkRoom = AppSizes.minTouch + 6;

  @override
  Widget build(BuildContext context) {
    final isFirst = GroupPosition.isFirstOf(context);
    final row = PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: onOpen,
        onLongPress: onLongPress,
        pressedScale: 0.985,
        selected: selected,
        borderRadius: AppRadii.tileInnerBorder,
        onPressedChanged: onPressedChanged,
        child: CustomPaint(
          painter: _RowLightPainter(press, chosen: selected ?? false),
          child: _content(context, isFirst),
        ),
      ),
    );
    return Stack(
      children: <Widget>[
        row,
        // Over the row, not in it: a press on a control must not sink the row.
        PositionedDirectional(
          start: 3,
          top: 0,
          bottom: 0,
          child: Center(
            child: selected == null
                ? TaskCheck(done: task.isDone, color: color, title: task.title, onPressed: onToggle)
                : IgnorePointer(child: _SelectionMark(selected: selected!)),
          ),
        ),
        if (trailing != null)
          PositionedDirectional(end: 9, top: 0, bottom: 0, child: Center(child: trailing)),
      ],
    );
  }

  Widget _content(BuildContext context, bool isFirst) {
    final details =
        note ?? TaskText.of(context).details(task, showsDay: showsDay, listName: listName);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (!isFirst)
          const Padding(
            padding: EdgeInsetsDirectional.only(start: _checkRoom, end: AppSpacing.tilePadding),
            child: SizedBox(
              height: 1,
              width: double.infinity,
              child: ColoredBox(color: AppColors.hairline),
            ),
          ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            _checkRoom,
            9,
            trailing == null ? AppSpacing.tilePadding : AppSizes.minTouch + AppSpacing.md,
            9,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        task.title,
                        style: task.isDone
                            ? AppText.rowTitle.copyWith(color: AppColors.muted)
                            : AppText.rowTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (details != null)
                        Text(
                          details,
                          style: AppText.meta,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (task.priority != TaskPriority.none && !task.isDone) ...<Widget>[
                  const SizedBox(width: AppSpacing.md),
                  PriorityMark(task.priority),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A tile of task rows under a quiet heading. Rows open their own space when
/// they arrive and close it when they leave.
class TaskGroup extends StatelessWidget {
  /// Creates the group. Every row needs a key.
  const TaskGroup({super.key, this.header, this.count, this.action, required this.rows});

  /// The heading.
  final String? header;

  /// How many tasks there are, beside the heading.
  final int? count;

  /// What can be done to the whole group, at the end of the heading.
  final Widget? action;

  /// The rows.
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      if (header != null)
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: AppSpacing.tilePadding,
            end: action == null ? AppSpacing.tilePadding : 0,
            bottom: action == null ? AppSpacing.sm : 0,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Flexible(
                      child: Semantics(header: true, child: Text(header!, style: AppText.caption)),
                    ),
                    if (count != null) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      Text('$count', style: AppText.figureSmall),
                    ],
                  ],
                ),
              ),
              ?action,
            ],
          ),
        ),
      DepthTile(
        padding: EdgeInsets.zero,
        clipContent: true,
        child: PresenceColumn(
          children: <Widget>[
            for (final (i, row) in rows.indexed)
              GroupPosition(key: ValueKey<Key>(row.key!), isFirst: i == 0, child: row),
          ],
        ),
      ),
    ],
  );
}

class _SelectionMark extends StatelessWidget {
  const _SelectionMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizes.minTouch,
    child: Center(
      child: SizedBox.square(
        dimension: 23,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppColors.ink : null,
            border: Border.all(color: selected ? AppColors.ink : AppColors.faint, width: 1.8),
          ),
          child: selected
              ? const Center(
                  child: GlyphIcon(Glyph.check, size: 11, stroke: 2.4, color: AppColors.onWhite),
                )
              : null,
        ),
      ),
    ),
  );
}

/// The row lights up a little while pressed, and stays lit while chosen.
class _RowLightPainter extends CustomPainter {
  const _RowLightPainter(this.press, {required this.chosen}) : super(repaint: press);

  final ValueListenable<double> press;
  final bool chosen;

  @override
  void paint(Canvas canvas, Size size) {
    final light = 0.05 * press.value.clamp(0.0, 1.0) + (chosen ? 0.06 : 0);
    if (light == 0) return;
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.ink.withValues(alpha: light));
  }

  @override
  bool shouldRepaint(_RowLightPainter oldDelegate) =>
      oldDelegate.press != press || oldDelegate.chosen != chosen;
}

/// The small round button that starts timing a task.
class StartTimerButton extends StatelessWidget {
  /// Creates the button for [task].
  const StartTimerButton({super.key, required this.task, required this.onPressed});

  /// The task.
  final Task task;

  /// Starts the timer, with its own feedback.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconCircleButton(
    semanticLabel: context.l10n.tasksStartTimer(task.title),
    feedback: null,
    onPressed: onPressed,
    icon: const GlyphIcon(Glyph.play, size: 14),
  );
}
