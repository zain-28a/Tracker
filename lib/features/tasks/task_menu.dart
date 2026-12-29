import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../planning/date_sheet.dart';
import '../planning/scope_sheet.dart';
import '../../domain/agenda/series_editor.dart' show EditScope;
import '../trackers/library/tracker_row.dart' show actionIcon;
import 'lists/list_sheets.dart';
import 'logic/task_actions.dart';
import 'timer/task_timer_flow.dart';
import 'widgets/quality_picker.dart';

/// Opens what can be done to [tasks], one or many. Everything a swipe does is
/// here too.
///
/// [actions] carries the context of the screen. [onEdit] opens the one task;
/// [onDone] runs once an action was taken, to let go of a selection. [onSelect]
/// begins one with the one task, for those who cannot press for long.
Future<void> showTaskMenu(
  TaskActions actions,
  List<Task> tasks, {
  required ValueChanged<Task> onEdit,
  VoidCallback? onDone,
  VoidCallback? onSelect,
}) {
  UndoToastHost.maybeOf(actions.context)?.dismiss();
  final l10n = actions.context.l10n;
  return showAppSheet<void>(
    actions.context,
    title: tasks.length == 1 ? tasks.single.title : l10n.tasksSelected(tasks.length),
    barrierLabel: l10n.actionClose,
    builder: (_) => _TaskMenu(
      actions: actions,
      tasks: tasks,
      onEdit: onEdit,
      onDone: onDone,
      onSelect: onSelect,
    ),
  );
}

class _TaskMenu extends StatelessWidget {
  const _TaskMenu({
    required this.actions,
    required this.tasks,
    required this.onEdit,
    required this.onDone,
    required this.onSelect,
  });

  final TaskActions actions;
  final List<Task> tasks;
  final ValueChanged<Task> onEdit;
  final VoidCallback? onDone;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final app = AppScope.of(context);
    final today = app.today;
    final one = tasks.length == 1 ? tasks.single : null;
    final open = <Task>[
      for (final task in tasks)
        if (task.isOpen) task,
    ];

    void run(Future<void> Function() action) {
      AppSheetController.of(context).close();
      unawaited(action());
      onDone?.call();
    }

    /// The next content takes the place of this one in the same sheet.
    void next(Future<void> Function() action) => unawaited(action());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GroupedList(
          children: <Widget>[
            if (one != null)
              GroupedRow(
                leading: actionIcon(Icons.edit_outlined),
                title: l10n.actionEdit,
                onPressed: () => run(() async => onEdit(one)),
              ),
            if (open.isNotEmpty)
              GroupedRow(
                leading: actionIcon(Icons.check_rounded),
                title: l10n.tasksComplete,
                onPressed: () => run(() => actions.complete(open)),
              ),
            if (one != null && one.isDone) ...<Widget>[
              GroupedRow(
                leading: actionIcon(Icons.replay_rounded),
                title: l10n.tasksReopen,
                onPressed: () => run(() => actions.reopen(one)),
              ),
              GroupedRow(
                leading: actionIcon(Icons.star_outline_rounded),
                title: l10n.tasksRate,
                onPressed: () => next(() => showRatingSheet(actions, one)),
              ),
            ],
            if (one != null && one.isOpen)
              GroupedRow(
                leading: actionIcon(Icons.timer_outlined),
                title: l10n.entryTimerStart,
                onPressed: () =>
                    run(() => startTaskTimer(actions.context, taskId: one.id, openView: true)),
              ),
          ],
        ),
        if (open.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          GroupedList(
            children: <Widget>[
              if (open.any((task) => !task.isPlannedFor(today)))
                GroupedRow(
                  leading: actionIcon(Icons.today_rounded),
                  title: l10n.tasksPlanToday,
                  onPressed: () => run(() => actions.planFor(open, today)),
                ),
              GroupedRow(
                leading: actionIcon(Icons.wb_twilight_rounded),
                title: l10n.tasksPlanTomorrow,
                onPressed: () => run(() => actions.planFor(open, today.next)),
              ),
              GroupedRow(
                leading: actionIcon(Icons.event_outlined),
                title: l10n.tasksPlanOther,
                showChevron: true,
                onPressed: () => next(() async {
                  final day = await askForDay(actions.context, value: one?.workDate?.date);
                  if (day == null) return;
                  await actions.planFor(open, day);
                  onDone?.call();
                }),
              ),
              if (open.any((task) => task.workDate != null))
                GroupedRow(
                  leading: actionIcon(Icons.event_busy_outlined),
                  title: l10n.tasksUnplan,
                  onPressed: () => run(() => actions.unplan(open)),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        GroupedList(
          children: <Widget>[
            if (onSelect case final select? when one != null)
              GroupedRow(
                leading: actionIcon(Icons.checklist_rounded),
                title: l10n.tasksSelect,
                onPressed: () {
                  AppSheetController.of(context).close();
                  select();
                },
              ),
            GroupedRow(
              leading: actionIcon(Icons.list_rounded),
              title: l10n.tasksMoveToList,
              showChevron: true,
              onPressed: () => next(
                () => showTaskListPicker(
                  actions.context,
                  current: one?.listId,
                  onChosen: (list) {
                    unawaited(actions.moveTo(tasks, list));
                    onDone?.call();
                  },
                ),
              ),
            ),
            GroupedRow(
              leading: actionIcon(Icons.tag_rounded),
              title: l10n.tasksEditTags,
              showChevron: true,
              onPressed: () => next(() => showTagSheet(actions, tasks, onDone: onDone)),
            ),
            GroupedRow(
              leading: actionIcon(Icons.delete_outline_rounded),
              title: l10n.actionDelete,
              onPressed: () => next(() => deleteTasks(actions, tasks, onDone: onDone)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Deletes [tasks]. When one of them repeats it first asks whether only this
/// occurrence goes or the whole repetition ends.
Future<void> deleteTasks(TaskActions actions, List<Task> tasks, {VoidCallback? onDone}) async {
  final context = actions.context;
  var endSeries = false;
  if (tasks.any((task) => task.recurrence != null)) {
    final scope = await showScopeSheet(
      context,
      title: context.l10n.tasksDeleteRepeating,
      scopes: const <EditScope>[EditScope.thisOne, EditScope.all],
    );
    if (scope == null) return;
    endSeries = scope == EditScope.all;
  } else {
    Navigator.of(context, rootNavigator: true).popUntil((route) => route is PageRoute);
  }
  if (!context.mounted) return;
  await actions.delete(tasks, endSeries: endSeries);
  onDone?.call();
}

/// Asks for the day to put tasks on, tomorrow at the earliest suggestion.
Future<LogicalDate?> askForDay(BuildContext context, {LogicalDate? value}) async {
  final app = AppScope.of(context);
  final choice = await showDateSheet(
    context,
    title: context.l10n.tasksPlanOther,
    value: TaskDate(value == null || value.isBefore(app.today) ? app.today.next : value),
    allowsTime: false,
    allowsNone: false,
    first: app.today,
  );
  return choice?.date?.date;
}

/// Asks how well the finished [task] went. The answer closes the sheet.
Future<void> showRatingSheet(TaskActions actions, Task task) {
  UndoToastHost.maybeOf(actions.context)?.dismiss();
  final l10n = actions.context.l10n;
  return showAppSheet<void>(
    actions.context,
    title: l10n.tasksRateTitle,
    barrierLabel: l10n.actionClose,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(task.title, style: AppText.body),
        const SizedBox(height: AppSpacing.lg),
        QualityPicker(
          value: task.completion?.quality,
          onChanged: (quality) {
            AppSheetController.of(sheet).close();
            unawaited(actions.rate(task, quality));
          },
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    ),
  );
}

/// Opens the tags of [tasks]: those they all carry are chosen. "Done" applies
/// what changed, as one step.
Future<void> showTagSheet(TaskActions actions, List<Task> tasks, {VoidCallback? onDone}) async {
  final context = actions.context;
  final all = await AppScope.of(context).repositories.tasks.tasks.all();
  if (!context.mounted) return;
  final l10n = context.l10n;
  final before = <String>{
    for (final tag in tasks.first.tags)
      if (tasks.every((t) => t.tags.any((own) => own.toLowerCase() == tag.toLowerCase()))) tag,
  };
  final chosen = ValueNotifier<Set<String>>(before);
  final applied = await showAppSheet<bool>(
    context,
    title: l10n.tasksEditTags,
    barrierLabel: l10n.actionClose,
    builder: (_) => ValueListenableBuilder<Set<String>>(
      valueListenable: chosen,
      builder: (context, tags, _) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: TagEditor(
          tags: tags.toList(),
          suggestions: TaskTags.inUse(all),
          onChanged: (tags) => chosen.value = tags.toSet(),
        ),
      ),
    ),
    footer: (sheet) => PrimaryButton(
      label: l10n.actionDone,
      onPressed: () => AppSheetController.of(sheet).close(true),
    ),
  );
  if (applied != true) return;
  await actions.tag(
    tasks,
    add: chosen.value.difference(before),
    remove: before.difference(chosen.value),
  );
  onDone?.call();
}

/// Chosen tags among those in use, with a field for a new one.
class TagEditor extends StatefulWidget {
  /// Creates the editor.
  const TagEditor({
    super.key,
    required this.tags,
    required this.suggestions,
    required this.onChanged,
  });

  /// The chosen tags.
  final List<String> tags;

  /// Tags in use elsewhere, the most used first.
  final List<String> suggestions;

  /// Called with the new choice.
  final ValueChanged<List<String>> onChanged;

  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  final TextEditingController _new = TextEditingController();
  final FocusNode _focus = FocusNode();

  /// Every chip there has been while this is open, so that none jumps away
  /// when it is let go of.
  late List<String> _shown = TaskTags.normalise(<String>[...widget.tags, ...widget.suggestions]);

  @override
  void didUpdateWidget(TagEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _shown = TaskTags.normalise(<String>[..._shown, ...widget.tags]);
  }

  bool _has(String tag) => widget.tags.any((own) => own.toLowerCase() == tag.toLowerCase());

  void _toggle(String tag) => widget.onChanged(
    _has(tag)
        ? TaskTags.without(widget.tags, <String>[tag])
        : TaskTags.normalise(<String>[...widget.tags, tag]),
  );

  void _add() {
    final typed = _new.text;
    if (typed.trim().isEmpty) return;
    _new.clear();
    widget.onChanged(TaskTags.normalise(<String>[...widget.tags, ...typed.split(RegExp('[,،#]'))]));
    _focus.requestFocus();
  }

  @override
  void dispose() {
    _new.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (_shown.isNotEmpty) ...<Widget>[
          Wrap(
            spacing: AppSpacing.sm,
            children: <Widget>[
              for (final tag in _shown)
                AppChip(
                  key: ValueKey<String>(tag.toLowerCase()),
                  label: tag,
                  selected: _has(tag),
                  onPressed: () => _toggle(tag),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Row(
          children: <Widget>[
            Expanded(
              child: TextFieldWell(
                controller: _new,
                focusNode: _focus,
                semanticLabel: l10n.tasksTagNew,
                hint: l10n.tasksTagNew,
                maxLength: 40,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _add(),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            PrimaryButton.compact(label: l10n.actionAdd, onPressed: _add),
          ],
        ),
      ],
    );
  }
}
