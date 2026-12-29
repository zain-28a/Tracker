import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../data/agenda/appointment_service.dart';
import '../../data/services/services.dart';
import '../../domain/agenda/appointment_details.dart';
import '../../domain/agenda/appointment_time.dart';
import '../../domain/agenda/wall_date_time.dart';
import '../../domain/models/models.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../../ui/timeline/timeline.dart';
import '../agenda/appointment_actions.dart';
import '../agenda/appointment_editor_screen.dart';
import '../entry/entry_text.dart';
import '../planning/planning_text.dart';
import '../tasks/editor/task_editor_screen.dart';
import 'timeline_model.dart';
import 'timeline_source.dart';

/// What happens to a record when its item is moved or stretched on the thread,
/// and how something new begins at a moment of it.
///
/// Every change can be taken back from a toast. A repeating appointment asks
/// how far the change goes. The item waits where it was dropped until then.
class TimelineActions {
  /// Creates the actions for the screen at [context].
  const TimelineActions(this.context, this.source);

  /// The screen.
  final BuildContext context;

  /// Where the items come from.
  final TimelineSource source;

  AppServices get _app => source.app;

  /// Moves [item] to [start] and keeps its length.
  Future<void> move(TimelineItem item, DateTime start) {
    final rule = source.day.rule;
    switch (item) {
      case TaskItem(:final task):
        final hasTime = task.workDate?.hasTime ?? false;
        final to = hasTime ? TaskDate.fromInstant(start, rule) : TaskDate(rule.dateOf(start));
        return _hold((id: item.id, start: start, end: null), () => _reschedule(task, to));
      case AppointmentItem(:final occurrence):
        final time = switch (occurrence.details.time) {
          TimedSpan(:final minutes) => TimedSpan.lasting(WallDateTime.of(start), minutes),
          final AllDaySpan span => span.startingOn(rule.dateOf(start)),
        };
        final length = occurrence.end.difference(occurrence.start);
        return _hold((
          id: item.id,
          start: start,
          end: start.add(length),
        ), () => _editTime(item, time));
      case LoggedItem(:final range?):
        final end = start.add(range.end.difference(range.start));
        return _hold((id: item.id, start: start, end: end), () => _log(item, start, end));
      case LoggedItem() || SessionItem() || LiveItem():
        return Future<void>.value();
    }
  }

  /// Lets [item] last from [start] to [end].
  Future<void> stretch(TimelineItem item, DateTime start, DateTime end) =>
      _hold((id: item.id, start: start, end: end), () async {
        switch (item) {
          case TaskItem(:final task):
            await _estimate(task, start, end);
          case AppointmentItem():
            await _editTime(item, TimedSpan(WallDateTime.of(start), WallDateTime.of(end)));
          case LoggedItem():
            await _log(item, start, end);
          case SessionItem() || LiveItem():
        }
      });

  /// Shows [preview] while [change] is asked about and stored.
  Future<void> _hold(TimelinePreview preview, Future<void> Function() change) async {
    source.preview(preview);
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    try {
      await change();
    } on RecordNotFoundException {
      // It was deleted meanwhile; the timeline shows that by itself.
    } on AppointmentValidationException {
      _app.feedback.play(FeedbackToken.error);
      toasts.show(
        UndoToastData(
          message: l10n.timelineChangeFailed,
          undoLabel: l10n.actionClose,
          onUndo: () {},
        ),
      );
    } finally {
      // What was stored comes back through the streams a moment later.
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (context.mounted) source.preview(null);
    }
  }

  Future<void> _reschedule(Task task, TaskDate to) async {
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final change = await _app.tasks.tasks.reschedule(task.id, to);
    if (change.isEmpty) return;
    final title = EntryText.isolate(task.title);
    final when = text.taskDate(to, inSentence: true);
    _offer(
      toasts,
      l10n,
      change.changed.single.isPlannedPastDeadline(text.rule)
          ? l10n.tasksPlannedPastDeadline(title, when)
          : l10n.tasksPlannedToast(1, title, when),
      change.undo.undo,
    );
  }

  Future<void> _estimate(Task task, DateTime start, DateTime end) async {
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final estimate = end.difference(start);
    final service = _app.tasks.tasks;
    await service.save(
      task.copyWith(workDate: TaskDate.fromInstant(start, source.day.rule), estimate: estimate),
    );
    _offer(
      toasts,
      l10n,
      l10n.timelineEstimateToast(EntryText.isolate(task.title), text.duration(estimate)),
      () => service.revert(task),
    );
  }

  Future<void> _editTime(AppointmentItem item, AppointmentTime time) async {
    final occurrence = item.occurrence;
    await AppointmentActions(
      context,
    ).edit(occurrence, occurrence.details.copyWith(time: time), rule: occurrence.series.recurrence);
  }

  Future<void> _log(LoggedItem item, DateTime start, DateTime end) async {
    final range = item.range;
    if (range == null) return;
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final service = _app.entryService;
    final length = end.difference(start);
    await service.update(
      item.entry.id,
      values: <String, FieldValue>{
        ...item.entry.values,
        item.fieldId!: TimeRangeValue(
          start: start,
          end: end,
          paused: range.paused < length ? range.paused : length,
        ),
      },
    );
    _offer(
      toasts,
      l10n,
      l10n.timelineLoggedToast(
        EntryText.isolate(item.title),
        '${text.timeOf(start)} – ${text.timeOf(end)}',
      ),
      () => service.update(item.entry.id, values: item.entry.values),
    );
  }

  static void _offer(
    UndoToastHostState toasts,
    AppLocalizations l10n,
    String message,
    Future<void> Function() undo,
  ) => toasts.show(
    UndoToastData(
      message: message,
      undoLabel: l10n.actionUndo,
      onUndo: () => unawaited(
        undo().onError<RecordNotFoundException>((_, _) {
          // Gone meanwhile: nothing is left to take back.
        }),
      ),
    ),
  );

  /// Opens the editor for a new task at [opening].
  Future<void> addTask(TimelineOpening opening) {
    final rule = source.day.rule;
    final draft = _app.tasks.tasks.draft().copyWith(
      workDate: opening.dateOnly
          ? TaskDate(rule.dateOf(opening.at))
          : TaskDate.fromInstant(opening.at, rule),
    );
    return pushPage<void>(Navigator.of(context), (_) => TaskEditorScreen(draft: draft));
  }

  /// Opens the editor for a new appointment at [opening]: an hour, or the whole
  /// day.
  Future<void> addAppointment(TimelineOpening opening) {
    final time = opening.dateOnly
        ? AllDaySpan.on(source.day.rule.dateOf(opening.at))
        : TimedSpan.lasting(WallDateTime.of(opening.at), 60);
    final details = AppointmentDetails(
      title: '',
      time: time,
      color: AppColors.trackerPalette.first.toARGB32(),
    );
    return pushPage<void>(
      Navigator.of(context),
      (_) => AppointmentEditorScreen(draft: (details: details, rule: null)),
    );
  }
}
