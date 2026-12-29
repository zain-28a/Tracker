import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/controls/controls.dart';
import '../widgets/date_text.dart';
import 'deleted_items.dart';
import 'entry_text.dart';

/// One deleted thing with its "Restore" button. When it is restored the row
/// fades and closes its gap, and an undo toast appears.
class DeletedRow extends StatefulWidget {
  /// Creates the row of [item].
  const DeletedRow({super.key, required this.item, required this.controller});

  /// What was deleted.
  final DeletedItem item;

  /// Restores it.
  final DeletedItemsController controller;

  @override
  State<DeletedRow> createState() => _DeletedRowState();
}

class _DeletedRowState extends State<DeletedRow> with SingleTickerProviderStateMixin {
  /// 1 while the row has its height, 0 once its gap has closed.
  late final SpringController _gap = SpringController(vsync: this, value: 1);
  bool _leaving = false;

  String _nameOf(AppLocalizations l10n) =>
      widget.item.name.isEmpty ? l10n.settingsDeletedUntitled : widget.item.name;

  Future<void> _restore() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    final feedback = FeedbackScope.of(context);
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final policy = MotionPolicy.of(context);
    final UndoToastData toast;
    try {
      if (policy.allowsSpatial) await _gap.animateTo(0, spring: AppSprings.snappy);
      final undo = await widget.controller.restore(widget.item);
      toast = UndoToastData(
        message: l10n.settingsDeletedRestored(_nameOf(l10n)),
        undoLabel: l10n.actionUndo,
        onUndo: undo.undo,
      );
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'disciline settings'),
      );
      feedback.play(FeedbackToken.error);
      if (mounted) {
        setState(() => _leaving = false);
        _gap.animateTo(1, policy: policy);
      }
      return;
    }
    feedback.play(FeedbackToken.success);
    toasts.show(toast);
  }

  @override
  void dispose() {
    _gap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    final left = l10n.settingsDeletedDaysLeft(widget.controller.daysLeft(item));
    final (String what, Color color) = switch (item) {
      DeletedTracker(:final record) => (l10n.settingsDeletedTracker, Color(record.color)),
      DeletedCategory() => (l10n.settingsDeletedCategory, AppColors.muted),
      DeletedEntry(:final record, :final tracker) => (
        <String>[
          entryText(context, record, tracker),
          _dayText(context, record.day),
        ].where((part) => part.isNotEmpty).join(' · '),
        Color(tracker.color),
      ),
      DeletedTask() => (l10n.settingsDeletedTask, AppColors.muted),
      DeletedTaskList(:final record) => (l10n.settingsDeletedTaskList, Color(record.color)),
      DeletedAppointment(:final record) => (
        l10n.settingsDeletedAppointment,
        Color(record.details.color),
      ),
      DeletedNote() => (l10n.settingsDeletedNote, AppColors.muted),
      DeletedNoteFolder() => (l10n.settingsDeletedNoteFolder, AppColors.muted),
      DeletedWeekReview() => (l10n.settingsDeletedWeekReview, AppColors.muted),
    };
    final name = _nameOf(l10n);
    return AnimatedBuilder(
      animation: _gap.animation,
      builder: (context, child) => ClipRect(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          heightFactor: _gap.value.clamp(0.0, 1.0),
          child: child,
        ),
      ),
      child: FadeTransition(
        opacity: _gap.opacity,
        child: MergeSemantics(
          child: _content(
            context,
            name: name,
            color: color,
            lines: <String>[what, left],
            restore: GhostButton(
              label: l10n.settingsDeletedRestore,
              compact: true,
              onPressed: _leaving ? null : _restore,
            ),
          ),
        ),
      ),
    );
  }

  /// Laid out like a `GroupedRow`, with room for three lines of text that wrap
  /// rather than end early: the days left must stay readable at any size.
  Widget _content(
    BuildContext context, {
    required String name,
    required Color color,
    required List<String> lines,
    required Widget restore,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
    child: Row(
      children: <Widget>[
        ColorDot(color: color),
        const SizedBox(width: 10),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: GroupPosition.isFirstOf(context)
                  ? null
                  : const Border(top: BorderSide(color: AppColors.hairline)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          name,
                          style: AppText.rowTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        for (final line in lines)
                          if (line.isNotEmpty) Text(line, style: AppText.meta),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  restore,
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  static String _dayText(BuildContext context, LogicalDate day) =>
      shortDate(context, DateTime(day.year, day.month, day.day));
}
