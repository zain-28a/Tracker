import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import 'logic/task_filter.dart';
import 'logic/task_text.dart';
import 'logic/tasks_controller.dart';

/// Opens the search, the priorities and the tags to filter by. The list
/// behind the sheet follows every choice at once.
Future<void> showTaskFilter(BuildContext context, TasksController controller) {
  UndoToastHost.maybeOf(context)?.dismiss();
  final l10n = context.l10n;
  return showAppSheet<void>(
    context,
    title: l10n.tasksFilter,
    barrierLabel: l10n.actionClose,
    builder: (_) => _FilterBody(controller: controller),
    footer: (sheet) => ListenableBuilder(
      listenable: controller,
      builder: (_, _) => Row(
        children: <Widget>[
          if (controller.filter.conditionCount > 0) ...<Widget>[
            Expanded(
              child: GhostButton(
                label: l10n.tasksFilterClear,
                onPressed: () {
                  controller.filter = TaskFilter(listId: controller.filter.listId);
                  AppSheetController.of(sheet).close();
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: PrimaryButton(
              label: l10n.actionDone,
              onPressed: () => AppSheetController.of(sheet).close(),
            ),
          ),
        ],
      ),
    ),
  );
}

class _FilterBody extends StatefulWidget {
  const _FilterBody({required this.controller});

  final TasksController controller;

  @override
  State<_FilterBody> createState() => _FilterBodyState();
}

class _FilterBodyState extends State<_FilterBody> {
  late final TextEditingController _query = TextEditingController(
    text: widget.controller.filter.query,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  static Set<T> _toggled<T>(Set<T> set, T value) =>
      set.contains(value) ? set.difference(<T>{value}) : <T>{...set, value};

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final text = TaskText.of(context);
      final controller = widget.controller;
      final filter = controller.filter;
      final tags = <String>{...controller.tagsInUse, ...filter.tags};
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextFieldWell(
            controller: _query,
            semanticLabel: l10n.tasksSearch,
            hint: l10n.tasksSearch,
            textInputAction: TextInputAction.search,
            onChanged: (query) => controller.filter = filter.copyWith(query: query),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.tasksPriority, style: AppText.caption),
          Wrap(
            spacing: AppSpacing.sm,
            children: <Widget>[
              for (final priority in TaskPriority.values.reversed)
                AppChip(
                  label: text.priority(priority),
                  selected: filter.priorities.contains(priority),
                  onPressed: () => controller.filter = filter.copyWith(
                    priorities: _toggled(filter.priorities, priority),
                  ),
                ),
            ],
          ),
          if (tags.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(l10n.tasksTags, style: AppText.caption),
            Wrap(
              spacing: AppSpacing.sm,
              children: <Widget>[
                for (final tag in tags)
                  AppChip(
                    label: tag,
                    selected: filter.tags.contains(tag),
                    onPressed: () =>
                        controller.filter = filter.copyWith(tags: _toggled(filter.tags, tag)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
      );
    },
  );
}
