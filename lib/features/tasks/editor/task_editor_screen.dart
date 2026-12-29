import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/stored_record.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import 'task_editor_page.dart';

/// Creates a task, or edits the one with [taskId]. Push it with `pushPage`.
class TaskEditorScreen extends StatefulWidget {
  /// Creates the editor. Without [taskId] it starts a new task: [draft] as
  /// far as it is filled in, or a blank one in the list [listId].
  const TaskEditorScreen({super.key, this.taskId, this.draft, this.listId});

  /// The task to edit.
  final String? taskId;

  /// A new task that is not stored yet.
  final Task? draft;

  /// The list a blank task begins in.
  final String? listId;

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  late final Future<Task?> _loaded = AppScope.of(context).repositories.tasks.tasks
      .get(widget.taskId!);
  late final Task _blank = AppScope.of(context).tasks.tasks.draft().copyWith(listId: widget.listId);

  @override
  Widget build(BuildContext context) {
    if (widget.taskId == null) {
      return TaskEditorPage(baseline: _blank, draft: widget.draft ?? _blank, isNew: true);
    }
    return FutureBuilder<Task?>(
      future: _loaded,
      builder: (context, snapshot) {
        final task = snapshot.data;
        // Local storage answers within a frame or two: no spinner, no flash.
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(backgroundColor: AppColors.black);
        }
        if (task == null || task.isDeleted) {
          return Scaffold(
            backgroundColor: AppColors.black,
            body: Center(
              child: EmptyState(
                message: context.l10n.tasksGone,
                actionLabel: context.l10n.actionBack,
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }
        return TaskEditorPage(baseline: task, draft: task, isNew: false);
      },
    );
  }
}
