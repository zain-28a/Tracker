import 'dart:async';

import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../app/push_page.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/agenda/series_editor.dart' show EditScope;
import '../../../domain/models/tracker.dart';
import '../../../domain/notes/note.dart' show NoteLink;
import '../../../domain/reminders/reminder.dart';
import '../../../domain/reminders/reminder_times.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/entry_text.dart';
import '../../planning/date_sheet.dart';
import '../../planning/form_page.dart';
import '../../planning/recurrence_sheet.dart';
import '../../planning/scope_sheet.dart';
import '../../reminders/reminder_row.dart';
import '../../slots/notes_slot.dart';
import '../../trackers/editor/widgets/editor_section.dart';
import '../lists/list_sheets.dart';
import '../logic/task_actions.dart';
import '../logic/task_text.dart';
import '../task_menu.dart';
import '../timer/live_timer.dart';
import '../timer/task_timer_flow.dart';
import '../widgets/quality_picker.dart';
import 'steps_editor.dart';
import 'task_sheets.dart';

/// The form of the task editor.
///
/// Leaving with unsaved changes never asks and never blocks the way back: the
/// changes go, and a toast brings the whole form back.
class TaskEditorPage extends StatefulWidget {
  /// Creates the form over [draft]; [baseline] is what an untouched form
  /// holds.
  const TaskEditorPage({
    super.key,
    required this.baseline,
    required this.draft,
    required this.isNew,
  });

  /// The stored task, or the blank one.
  final Task baseline;

  /// What the form opens with.
  final Task draft;

  /// Whether the task is not stored yet.
  final bool isNew;

  @override
  State<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends State<TaskEditorPage> {
  late final AppServices _app = AppScope.of(context);
  late Task _task = widget.draft;
  late int? _quality = widget.baseline.completion?.quality;
  late final TextEditingController _title = TextEditingController(text: _task.title);
  late final TextEditingController _note = TextEditingController(text: _task.note);
  final RejectSignal _rejected = RejectSignal();
  Set<TaskIssue> _issues = const <TaskIssue>{};
  bool _failed = false;
  bool _saving = false;

  late final List<StreamSubscription<void>> _subscriptions;
  List<TaskList> _lists = const <TaskList>[];
  List<Tracker> _trackers = const <Tracker>[];
  List<Task> _others = const <Task>[];
  Duration _spent = Duration.zero;

  @override
  void initState() {
    super.initState();
    dismissToastOnOpen(context);
    final repositories = _app.repositories;
    _subscriptions = <StreamSubscription<void>>[
      repositories.tasks.lists.watchAll().listen((lists) => setState(() => _lists = lists)),
      repositories.trackers.watchActive().listen(
        (trackers) => setState(
          () => _trackers = <Tracker>[
            for (final tracker in trackers)
              if (tracker.timerField != null) tracker,
          ],
        ),
      ),
      repositories.tasks.tasks.watchAll().listen((tasks) => setState(() => _others = tasks)),
      repositories.tasks.sessions
          .watchTask(_task.id)
          .listen(
            (sessions) =>
                setState(() => _spent = sessions.fold(Duration.zero, (sum, s) => sum + s.elapsed)),
          ),
    ];
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _title.dispose();
    _note.dispose();
    _rejected.dispose();
    super.dispose();
  }

  void _edit(Task task) => setState(() {
    _task = task;
    if (_issues.isNotEmpty) _issues = _cleaned.validate();
  });

  /// The task without the steps left empty.
  Task get _cleaned => _task.copyWith(
    subtasks: <Subtask>[
      for (final step in _task.subtasks)
        if (step.title.trim().isNotEmpty) step.copyWith(title: step.title.trim()),
    ],
  );

  bool get _isDirty => _cleaned != widget.baseline;

  // Saving.

  /// Stores the form. `null` when it was refused or the user went back on it.
  Future<Task?> _store() async {
    final task = _cleaned;
    final issues = task.validate();
    if (issues.isNotEmpty) {
      _app.feedback.play(FeedbackToken.error);
      setState(() => _issues = issues);
      _rejected.reject();
      return null;
    }
    var moveSeries = false;
    if (_movesRepeating(task)) {
      final scope = await showScopeSheet(
        context,
        title: context.l10n.tasksMoveRepeating,
        scopes: const <EditScope>[EditScope.thisOne, EditScope.thisAndFollowing],
      );
      if (scope == null) return null;
      moveSeries = scope == EditScope.thisAndFollowing;
    }
    return _app.tasks.tasks.save(task, moveSeries: moveSeries);
  }

  /// Whether [task] is a repeating one that goes to another day under the same
  /// rule: only this time, or from now on?
  bool _movesRepeating(Task task) {
    final before = widget.baseline;
    if (widget.isNew || before.isDone || before.recurrence == null) return false;
    final (from, to) = (before.workDate?.date, task.workDate?.date);
    return task.recurrence == before.recurrence && from != null && to != null && from != to;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!widget.isNew && !_isDirty) return Navigator.of(context).pop();
    _saving = true;
    final toasts = UndoToastHost.of(context);
    final navigator = Navigator.of(context);
    final text = TaskText.of(context);
    final service = _app.tasks.tasks;
    final before = widget.baseline;
    final isNew = widget.isNew;
    FocusScope.of(context).unfocus();
    try {
      final saved = await _store();
      if (saved == null || !mounted) return;
      _app.feedback.play(FeedbackToken.success);
      navigator.pop();
      toasts.show(
        UndoToastData(
          message: isNew
              ? text.added(saved)
              : text.l10n.tasksSavedToast(EntryText.isolate(saved.title)),
          undoLabel: text.l10n.actionUndo,
          onUndo: () => unawaited(
            isNew ? service.delete(<String>[saved.id], endSeries: true) : service.revert(before),
          ),
        ),
      );
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'disciline tasks'),
      );
      if (!mounted) return;
      _app.feedback.play(FeedbackToken.error);
      setState(() => _failed = true);
      _rejected.reject();
    } finally {
      _saving = false;
    }
  }

  /// Runs [action] on the stored task from the page below, after saving what
  /// was changed here.
  Future<void> _leaveWith(Future<void> Function(TaskActions actions, Task task) action) async {
    if (_saving) return;
    final navigator = Navigator.of(context);
    _saving = true;
    final Task? task;
    try {
      task = _isDirty ? await _store() : widget.baseline;
      if (task == null || !mounted) return;
      navigator.pop();
    } finally {
      _saving = false;
    }
    // The navigator's overlay outlives this page and sees every scope.
    await action(TaskActions(navigator.overlay!.context), task);
  }

  void _handlePop(bool didPop, Object? result) {
    if (!didPop || _saving || !_isDirty) return;
    final host = UndoToastHost.of(context);
    final navigator = Navigator.of(context);
    final page = widget;
    final draft = _task;
    host.show(
      UndoToastData(
        message: context.l10n.editorDiscarded,
        undoLabel: context.l10n.actionUndo,
        onUndo: () {
          if (!navigator.mounted) return;
          unawaited(
            pushPage<void>(
              navigator,
              (_) => TaskEditorPage(baseline: page.baseline, draft: draft, isNew: page.isNew),
            ),
          );
        },
      ),
    );
  }

  // The rows.

  Future<void> _askDate({required bool deadline}) async {
    final l10n = context.l10n;
    final choice = await showDateSheet(
      context,
      title: deadline ? l10n.tasksDeadline : l10n.tasksWorkDate,
      value: deadline ? _task.deadline : _task.workDate,
    );
    if (choice == null || !mounted) return;
    final task = deadline
        ? _task.copyWith(deadline: choice.date)
        : _task.copyWith(workDate: choice.date);
    final losesTime =
        (_task.remindedDate?.hasTime ?? false) && !(task.remindedDate?.hasTime ?? false);
    _edit(losesTime ? task.copyWith(reminders: ReminderTimes.forWholeDay(task.reminders)) : task);
  }

  Future<void> _askRecurrence() async {
    final start = (_task.workDate ?? _task.deadline)?.date ?? _app.today;
    final choice = await showRecurrenceSheet(context, value: _task.recurrence, start: start);
    if (choice == null || !mounted) return;
    final rule = choice.recurrence;
    // A repetition needs a day to begin on: the row above shows the one taken.
    final needsDate = rule != null && _task.workDate == null && _task.deadline == null;
    _edit(
      _task.copyWith(recurrence: rule, workDate: needsDate ? TaskDate(_app.today) : _task.workDate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope<Object?>(
      onPopInvokedWithResult: _handlePop,
      child: FormPage(
        title: widget.isNew ? l10n.tasksNew : l10n.tasksEdit,
        onSave: _save,
        rejected: _rejected,
        error: _failed ? l10n.tasksSaveFailed : null,
        main: <Widget>[
          _what(context),
          if (widget.baseline.isDone) _rating(context),
          _when(context),
        ],
        side: <Widget>[
          _steps(context),
          _details(context),
          if (!widget.isNew) ...<Widget>[
            ?notesSlot.linked?.call(context, NoteLink.task(_task.id)),
            _ends(context),
          ],
        ],
      ),
    );
  }

  Widget _what(BuildContext context) {
    final l10n = context.l10n;
    return EditorSection(
      hero: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.tilePadding),
        child: Column(
          children: <Widget>[
            TextFieldWell(
              controller: _title,
              semanticLabel: l10n.tasksTitle,
              hint: l10n.tasksTitleHint,
              autofocus: widget.isNew && widget.draft.title.isEmpty,
              maxLength: 300,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              errorText: _issues.contains(TaskIssue.missingTitle) ? l10n.tasksTitleMissing : null,
              onChanged: (title) => _edit(_task.copyWith(title: title)),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFieldWell(
              controller: _note,
              semanticLabel: l10n.tasksNote,
              hint: l10n.tasksNote,
              minLines: 1,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (note) => _edit(_task.copyWith(note: note)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rating(BuildContext context) => EditorSection(
    title: context.l10n.tasksRateTitle,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.tilePadding),
      child: QualityPicker(
        value: _quality,
        // The rating is kept at once: it is no part of the form.
        onChanged: (quality) {
          setState(() => _quality = quality);
          unawaited(_app.tasks.tasks.rate(_task.id, quality));
        },
      ),
    ),
  );

  Widget _when(BuildContext context) {
    final l10n = context.l10n;
    final planning = TaskText.of(context).planning;
    final slips = widget.baseline.postponementCount;
    return EditorSection(
      title: l10n.tasksWhen,
      error: _issues.contains(TaskIssue.repeatWithoutDate)
          ? l10n.tasksRepeatNeedsDate
          : _task.isPlannedPastDeadline(planning.rule)
          ? l10n.tasksWorkPastDeadline
          : null,
      child: FormRows(
        children: <Widget>[
          GroupedRow(
            title: l10n.tasksWorkDate,
            subtitle: slips > 0 ? l10n.tasksPostponed(slips) : l10n.tasksWorkDateHint,
            value: _task.workDate == null
                ? l10n.planningNoDate
                : planning.taskDate(_task.workDate!),
            showChevron: true,
            onPressed: () => unawaited(_askDate(deadline: false)),
          ),
          GroupedRow(
            title: l10n.tasksDeadline,
            subtitle: l10n.tasksDeadlineHint,
            value: _task.deadline == null
                ? l10n.planningNoDate
                : planning.taskDate(_task.deadline!),
            showChevron: true,
            onPressed: () => unawaited(_askDate(deadline: true)),
          ),
          GroupedRow(
            title: l10n.planningRepeat,
            subtitle: _task.recurrence == null ? null : planning.recurrence(_task.recurrence!),
            value: _task.recurrence == null ? l10n.planningRepeatNever : null,
            showChevron: true,
            onPressed: () => unawaited(_askRecurrence()),
          ),
          // There has to be a day to remind of.
          if (_app.reminders.isSupported)
            if (_task.remindedDate case final date?)
              ReminderRow(
                reminders: _task.reminders,
                when: planning.taskDate(date),
                wholeDay: !date.hasTime,
                onChanged: (reminders) => _edit(_task.copyWith(reminders: reminders)),
              ),
          GroupedRow(
            title: l10n.tasksEstimate,
            value: _task.estimate == null
                ? l10n.tasksEstimateNone
                : planning.duration(_task.estimate!),
            showChevron: true,
            onPressed: () => unawaited(
              showEstimateSheet(
                context,
                value: _task.estimate,
                onChanged: (estimate) {
                  if (mounted) _edit(_task.copyWith(estimate: estimate));
                },
              ),
            ),
          ),
          if (!widget.isNew)
            GroupedRow(
              title: l10n.tasksTimeSpent,
              value: _spent == Duration.zero ? l10n.tasksTimeNone : planning.duration(_spent),
              showChevron: true,
              onPressed: () => unawaited(showSessionsSheet(context, _task)),
            ),
        ],
      ),
    );
  }

  Widget _steps(BuildContext context) => EditorSection(
    title: context.l10n.tasksSteps,
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, AppSpacing.sm, 0, AppSpacing.xs),
      child: StepsEditor(
        steps: _task.subtasks,
        color: colorOfTask(_task, lists: _lists, trackers: _trackers),
        newStep: () => _app.tasks.tasks.newSubtask(''),
        onChanged: (steps) => _edit(_task.copyWith(subtasks: steps)),
        onUndoable: (title, undo) => UndoToastHost.of(context).show(
          UndoToastData(
            message: context.l10n.tasksStepRemoved(EntryText.isolate(title)),
            undoLabel: context.l10n.actionUndo,
            onUndo: () {
              if (mounted) undo();
            },
          ),
        ),
      ),
    ),
  );

  Widget _details(BuildContext context) {
    final l10n = context.l10n;
    final text = TaskText.of(context);
    final list = _lists.where((list) => list.id == _task.listId).firstOrNull;
    final tracker = _trackers.where((tracker) => tracker.id == _task.trackerId).firstOrNull;
    return EditorSection(
      title: l10n.tasksDetails,
      child: FormRows(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.tilePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.tasksPriority, style: AppText.rowTitle),
                const SizedBox(height: AppSpacing.xs),
                SegmentedControl<TaskPriority>(
                  segments: <Segment<TaskPriority>>[
                    for (final priority in TaskPriority.values)
                      Segment<TaskPriority>(value: priority, label: text.priority(priority)),
                  ],
                  selected: _task.priority,
                  onChanged: (priority) => _edit(_task.copyWith(priority: priority)),
                ),
              ],
            ),
          ),
          GroupedRow(
            title: l10n.tasksList,
            value: list?.name ?? l10n.tasksListNone,
            showChevron: true,
            onPressed: () => unawaited(
              showTaskListPicker(
                context,
                current: _task.listId,
                onChosen: (list) {
                  if (mounted) _edit(_task.copyWith(listId: list?.id));
                },
              ),
            ),
          ),
          if (_trackers.isNotEmpty)
            GroupedRow(
              title: l10n.tasksTracker,
              value: tracker?.name ?? l10n.tasksTrackerNone,
              showChevron: true,
              onPressed: () => unawaited(
                showTrackerPicker(
                  context,
                  current: _task.trackerId,
                  trackers: _trackers,
                  onChosen: (tracker) {
                    if (mounted) _edit(_task.copyWith(trackerId: tracker?.id));
                  },
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SectionRule(),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.tilePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(l10n.tasksTags, style: AppText.rowTitle),
                    const SizedBox(height: AppSpacing.xs),
                    TagEditor(
                      tags: _task.tags,
                      suggestions: TaskTags.inUse(_others),
                      onChanged: (tags) => _edit(_task.copyWith(tags: tags)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// What can be done to the stored task from here.
  Widget _ends(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.baseline.isOpen) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: GhostButton(
                  label: l10n.entryTimerStart,
                  feedback: null,
                  onPressed: () => unawaited(
                    _leaveWith(
                      (actions, task) =>
                          startTaskTimer(actions.context, taskId: task.id, openView: true),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: GhostButton(
                  label: l10n.tasksComplete,
                  feedback: FeedbackToken.success,
                  onPressed: () =>
                      unawaited(_leaveWith((actions, task) => actions.complete(<Task>[task]))),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        GhostButton(
          label: l10n.tasksDelete,
          onPressed: () =>
              unawaited(_leaveWith((actions, task) => deleteTasks(actions, <Task>[task]))),
        ),
      ],
    );
  }
}
