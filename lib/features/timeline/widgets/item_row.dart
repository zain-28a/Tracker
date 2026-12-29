import 'package:flutter/widgets.dart';

import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../timeline_model.dart';
import '../timeline_words.dart';
import 'item_mark.dart';

/// One item of the timeline as a row: its mark, its name and when it is.
class ItemRow extends StatelessWidget {
  /// Creates the row.
  const ItemRow({
    super.key,
    required this.item,
    required this.words,
    required this.onPressed,
    this.isDeadline = false,
    this.isOverdue = false,
    this.isSelected = false,
  });

  /// The item.
  final TimelineItem item;

  /// Writes the second line.
  final TimelineWords words;

  /// Selects it.
  final VoidCallback onPressed;

  /// Whether the row stands for the deadline of a task.
  final bool isDeadline;

  /// Whether the item is an overdue task.
  final bool isOverdue;

  /// Whether it is the selected item.
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = words.tasks.l10n;
    final item = this.item;
    final details = switch (item) {
      TaskItem(:final task) when isDeadline => words.tasks.deadline(task),
      TaskItem(:final task) when isOverdue =>
        '${words.kind(item, isOverdue: true)} · ${words.tasks.planning.taskDate(task.workDate!)}',
      _ => words.when(item),
    };
    final isQuiet = item is TaskItem && item.task.isDone;
    return Pressable(
      onPressed: onPressed,
      selected: isSelected,
      semanticLabel: l10n.timelineSummary(
        isDeadline ? l10n.timelineDueRow : words.kind(item, isOverdue: isOverdue),
        item.title,
        details,
      ),
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 1),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.raisedRim.withValues(alpha: 0.09) : null,
          borderRadius: AppRadii.tileInnerBorder,
        ),
        child: Row(
          children: <Widget>[
            ItemMark(item: item, isDeadline: isDeadline),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowTitle.copyWith(color: isQuiet ? AppColors.muted : null),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.meta,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
