import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../data/services/tracker_service.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../library/library_state.dart';
import '../library/library_tabs.dart';
import '../planning/planning_text.dart';
import '../shell/shell_metrics.dart';
import '../trackers/library/presence_column.dart';
import '../trackers/library/tracker_row.dart' show actionIcon;
import 'editor/task_editor_screen.dart';
import 'filter_sheet.dart';
import 'lists/list_sheets.dart';
import 'logic/task_actions.dart';
import 'logic/task_filter.dart';
import 'logic/task_text.dart';
import 'logic/tasks_controller.dart';
import 'task_menu.dart';
import 'timer/task_timer_flow.dart';
import 'triage_sheet.dart';
import 'widgets/task_row.dart';

/// The Tasks part of the Library: open tasks by when they are planned, the
/// finished and the deleted ones, with lists, tags, priorities and a search
/// to narrow them down. A long press begins a selection.
class TasksScreen extends StatefulWidget {
  /// Creates the screen.
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  /// The widest the lists grow on a laptop: longer rows are harder to read.
  static const double _maxWidth = 680;

  /// How many finished or deleted tasks show at first.
  static const int _page = 60;

  late final TasksController _controller = TasksController(AppScope.of(context));
  late final TaskActions _actions = TaskActions(context);
  int _shown = _page;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _create() => _push(TaskEditorScreen(listId: _listForNew));

  /// A task made while a list is on screen begins in it.
  String? get _listForNew {
    final id = _controller.filter.listId;
    return id == TaskFilter.noList ? null : id;
  }

  void _edit(Task task) => _push(TaskEditorScreen(taskId: task.id));

  void _push(Widget screen) => unawaited(pushPage<void>(Navigator.of(context), (_) => screen));

  void _open(Task task) => _controller.isSelecting ? _controller.toggleSelected(task) : _edit(task);

  void _toggle(Task task) {
    if (!task.isDone) _controller.keepInPlace(task);
    unawaited(_actions.toggle(task));
  }

  void _menu(List<Task> tasks) => unawaited(
    showTaskMenu(
      _actions,
      tasks,
      onEdit: _edit,
      onDone: _controller.clearSelection,
      onSelect: _controller.isSelecting ? null : () => _controller.toggleSelected(tasks.single),
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.black,
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: ShellMetrics.scrollPadding(context, constraints.maxWidth),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => PopScope(
                canPop: !_controller.isSelecting,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) _controller.clearSelection();
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const LibraryTabs(only: LibrarySection.tasks),
                    const SizedBox(height: AppSpacing.sm),
                    _bar(context),
                    if (_controller.isReady) ...<Widget>[
                      _lists(context),
                      const SizedBox(height: AppSpacing.md),
                      _body(context),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// The views with the filter and the add button; during a selection, what is
  /// chosen and what can be done with it.
  Widget _bar(BuildContext context) {
    final l10n = context.l10n;
    if (_controller.isSelecting) {
      final selected = _controller.selected;
      return Row(
        children: <Widget>[
          IconCircleButton(
            icon: const GlyphIcon(Glyph.close, size: 13, stroke: 2.2),
            semanticLabel: l10n.tasksSelectionClose,
            onPressed: _controller.clearSelection,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(l10n.tasksSelected(selected.length), style: AppText.rowTitle),
            ),
          ),
          PrimaryButton.compact(label: l10n.tasksActions, onPressed: () => _menu(selected)),
        ],
      );
    }
    final conditions = _controller.filter.conditionCount;
    return Row(
      children: <Widget>[
        Expanded(
          child: SegmentedControl<TaskView>(
            segments: <Segment<TaskView>>[
              Segment<TaskView>(value: TaskView.open, label: l10n.tasksViewOpen),
              Segment<TaskView>(value: TaskView.done, label: l10n.tasksViewDone),
              Segment<TaskView>(value: TaskView.deleted, label: l10n.tasksViewDeleted),
            ],
            selected: _controller.view,
            onChanged: (view) {
              _shown = _page;
              _controller.view = view;
            },
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        IconCircleButton(
          tone: conditions > 0 ? CircleTone.white : CircleTone.dark,
          icon: Icon(
            Icons.tune_rounded,
            size: 18,
            color: conditions > 0 ? AppColors.onWhite : AppColors.ink,
          ),
          semanticLabel: conditions > 0 ? l10n.tasksFilterOn(conditions) : l10n.tasksFilter,
          onPressed: () => unawaited(showTaskFilter(context, _controller)),
        ),
        IconCircleButton(
          tone: CircleTone.white,
          icon: const GlyphIcon(Glyph.plus, size: 13, color: AppColors.onWhite),
          semanticLabel: l10n.tasksNew,
          onPressed: _create,
        ),
      ],
    );
  }

  /// The user's lists as chips that scroll sideways to the edges of the
  /// screen.
  Widget _lists(BuildContext context) {
    final l10n = context.l10n;
    final filter = _controller.filter;
    void choose(String? id) => _controller.filter = filter.copyWith(listId: id);
    final lists = _controller.lists;
    return SizedBox(
      height: 52,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        primary: false,
        clipBehavior: Clip.none,
        child: Row(
          children: <Widget>[
            if (lists.isNotEmpty) ...<Widget>[
              AppChip(
                label: l10n.tasksListAll,
                selected: filter.listId == null,
                onPressed: () => choose(null),
              ),
              for (final list in lists) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                AppChip(
                  key: ValueKey<String>(list.id),
                  label: list.name,
                  color: Color(list.color),
                  selected: filter.listId == list.id,
                  semanticLabel: l10n.tasksListCount(_controller.openCount(list.id), list.name),
                  onPressed: () => choose(list.id),
                ),
              ],
              if (_controller.openCount(TaskFilter.noList) > 0) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                AppChip(
                  label: l10n.tasksListNone,
                  selected: filter.listId == TaskFilter.noList,
                  onPressed: () => choose(TaskFilter.noList),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
            ],
            if (lists.isEmpty)
              AppChip(
                label: l10n.tasksListNew,
                onPressed: () => unawaited(
                  showTaskListForm(
                    context,
                    onDone: (_) => Navigator.of(context, rootNavigator: true).pop(),
                  ),
                ),
              )
            else
              IconCircleButton(
                tone: CircleTone.plain,
                icon: const Icon(Icons.more_horiz_rounded, size: 20, color: AppColors.muted),
                semanticLabel: l10n.tasksListsEdit,
                onPressed: () => unawaited(showTaskLists(context)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) => AnimatedSwitcher(
    duration: MotionPolicy.of(context)
        .duration(AppDurations.medium, reduced: AppDurations.reducedFade),
    switchInCurve: AppCurves.swapIn,
    switchOutCurve: const Interval(0.7, 1),
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: <Widget>[...previous, ?current],
    ),
    child: KeyedSubtree(
      key: ValueKey<(TaskView, String?)>((_controller.view, _controller.filter.listId)),
      child: switch (_controller.view) {
        TaskView.open => _openTasks(context),
        TaskView.done => _doneTasks(context),
        TaskView.deleted => _deletedTasks(context),
      },
    ),
  );

  Widget _empty(String message, {String? action, VoidCallback? onAction}) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl),
    child: EmptyState(message: message, actionLabel: action, onAction: onAction),
  );

  Widget _openTasks(BuildContext context) {
    final l10n = context.l10n;
    final buckets = _controller.buckets;
    if (buckets.isEmpty) {
      return _controller.filter.conditionCount > 0
          ? _empty(
              l10n.tasksEmptyFilter,
              action: l10n.tasksFilterClear,
              onAction: () => _controller.filter = TaskFilter(listId: _controller.filter.listId),
            )
          : _empty(l10n.tasksEmptyOpen, action: l10n.tasksNew, onAction: _create);
    }
    final text = TaskText.of(context);
    return PresenceColumn(
      children: <Widget>[
        for (final MapEntry(key: bucket, value: tasks) in buckets.entries)
          Padding(
            key: ValueKey<TaskBucket>(bucket),
            padding: const EdgeInsets.only(bottom: AppSpacing.lg + AppSpacing.xs),
            child: TaskGroup(
              header: text.bucket(bucket),
              count: tasks.where((task) => task.isOpen).length,
              action: bucket == TaskBucket.leftOver && !_controller.isSelecting
                  ? AppChip(
                      label: l10n.tasksTriageOpen,
                      onPressed: () => unawaited(showTriageSheet(_actions)),
                    )
                  : null,
              rows: <Widget>[for (final task in tasks) _openRow(context, bucket, task)],
            ),
          ),
      ],
    );
  }

  Widget _openRow(BuildContext context, TaskBucket bucket, Task task) {
    final l10n = context.l10n;
    final selecting = _controller.isSelecting;
    final list = _controller.filter.listId == null ? _controller.listOf(task) : null;
    final today = _controller.day.date;
    final row = TaskRow(
      task: task,
      color: _controller.colorOf(task),
      showsDay: switch (bucket) {
        TaskBucket.today || TaskBucket.tomorrow || TaskBucket.unplanned => false,
        _ => true,
      },
      listName: list?.name,
      selected: selecting ? _controller.isSelected(task) : null,
      onToggle: () => _toggle(task),
      onOpen: () => _open(task),
      onLongPress: selecting ? null : () => _controller.toggleSelected(task),
      trailing: selecting || task.isDone
          ? null
          : bucket == TaskBucket.today && !_controller.isTiming(task)
          ? StartTimerButton(
              task: task,
              onPressed: () => unawaited(startTaskTimer(context, taskId: task.id)),
            )
          : IconCircleButton(
              tone: CircleTone.plain,
              icon: const Icon(Icons.more_horiz_rounded, size: 20, color: AppColors.muted),
              semanticLabel: l10n.tasksMore(task.title),
              onPressed: () => _menu(<Task>[task]),
            ),
    );
    final key = ValueKey<String>(task.id);
    if (selecting || task.isDone) return KeyedSubtree(key: key, child: row);
    return SwipeActionRow(
      key: key,
      mergeSemantics: false,
      startAction: SwipeAction(
        icon: (color) => actionIcon(
          bucket == TaskBucket.today ? Icons.wb_twilight_rounded : Icons.today_rounded,
          color,
        ),
        label: bucket == TaskBucket.today ? l10n.tasksPlanTomorrow : l10n.tasksPlanToday,
        onTriggered: () => unawaited(
          _actions.planFor(<Task>[task], bucket == TaskBucket.today ? today.next : today),
        ),
      ),
      endAction: SwipeAction(
        icon: (color) => actionIcon(Icons.delete_outline_rounded, color),
        label: l10n.actionDelete,
        // A repeating task asks first, so its row stays until the answer.
        removesRow: task.recurrence == null,
        onTriggered: () => unawaited(deleteTasks(_actions, <Task>[task])),
      ),
      child: row,
    );
  }

  Widget _doneTasks(BuildContext context) {
    final l10n = context.l10n;
    final days = _controller.done;
    if (days.isEmpty) return _empty(l10n.tasksEmptyDone);
    final text = PlanningText.of(context);
    var left = _shown;
    var total = 0;
    final groups = <Widget>[];
    for (final (day, tasks) in days) {
      total += tasks.length;
      if (left <= 0) continue;
      final shown = tasks.take(left).toList();
      left -= shown.length;
      groups.add(
        Padding(
          key: ValueKey<Object>(day),
          padding: const EdgeInsets.only(bottom: AppSpacing.lg + AppSpacing.xs),
          child: TaskGroup(
            header: text.day(day),
            count: tasks.length,
            rows: <Widget>[for (final task in shown) _doneRow(context, task)],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[...groups, if (total > _shown) _more(context)],
    );
  }

  Widget _doneRow(BuildContext context, Task task) {
    final l10n = context.l10n;
    final selecting = _controller.isSelecting;
    final quality = task.completion?.quality;
    final text = TaskText.of(context);
    return TaskRow(
      key: ValueKey<String>(task.id),
      task: task,
      color: _controller.colorOf(task),
      note: <String>[
        l10n.tasksDoneAt(text.planning.timeOf(task.completion!.at)),
        if (quality != null) l10n.tasksQualityIs(text.quality(quality)),
      ].join(' · '),
      selected: selecting ? _controller.isSelected(task) : null,
      onToggle: () => _toggle(task),
      onOpen: () => _open(task),
      onLongPress: selecting ? null : () => _controller.toggleSelected(task),
      trailing: selecting
          ? null
          : IconCircleButton(
              tone: CircleTone.plain,
              icon: const Icon(Icons.more_horiz_rounded, size: 20, color: AppColors.muted),
              semanticLabel: l10n.tasksMore(task.title),
              onPressed: () => _menu(<Task>[task]),
            ),
    );
  }

  Widget _deletedTasks(BuildContext context) {
    final l10n = context.l10n;
    final deleted = _controller.deleted;
    if (deleted.isEmpty) return _empty(l10n.tasksEmptyDeleted);
    final now = AppScope.of(context).clock.now();
    int daysLeft(Task task) {
      final left = task.deletedAt!.add(TrackerService.retention).difference(now);
      return (left.inMinutes / Duration.minutesPerDay).ceil().clamp(
        1,
        TrackerService.retention.inDays,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GroupedList(
          footer: l10n.trackersDeletedFooter,
          children: <Widget>[
            for (final task in deleted.take(_shown))
              GroupedRow(
                key: ValueKey<String>(task.id),
                leading: ColorDot(color: _controller.colorOf(task)),
                title: task.title,
                subtitle: l10n.settingsDeletedDaysLeft(daysLeft(task)),
                trailing: GhostButton(
                  compact: true,
                  label: l10n.settingsDeletedRestore,
                  feedback: FeedbackToken.selection,
                  onPressed: () => unawaited(_actions.restore(task)),
                ),
              ),
          ],
        ),
        if (deleted.length > _shown) _more(context),
      ],
    );
  }

  Widget _more(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: GhostButton(
      label: context.l10n.settingsDeletedMore,
      onPressed: () => setState(() => _shown += _page),
    ),
  );
}
