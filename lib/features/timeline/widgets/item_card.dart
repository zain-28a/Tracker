import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../app/push_page.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/timeline/timeline.dart';
import '../../agenda/appointment_actions.dart';
import '../../agenda/appointment_editor_screen.dart';
import '../../entry/entry_sheet.dart';
import '../../entry/entry_text.dart';
import '../../entry/timer/timer_sheet.dart';
import '../../tasks/editor/task_editor_screen.dart';
import '../../tasks/logic/task_actions.dart';
import '../../tasks/task_menu.dart';
import '../../tasks/timer/live_timer.dart';
import '../../tasks/timer/task_timer_flow.dart';
import '../../tasks/timer/task_timer_sheet.dart';
import '../../trackers/library/tracker_row.dart' show actionIcon;
import '../timeline_actions.dart';
import '../timeline_model.dart';
import '../timeline_words.dart';
import 'item_mark.dart';
import 'item_row.dart';

/// The frame of what the lower part shows about a choice on the thread: a
/// heading with a way to close it, a few words and the actions.
class _CardFrame extends StatelessWidget {
  const _CardFrame({
    required this.title,
    required this.closeLabel,
    required this.onClose,
    this.mark,
    this.lines = const <Widget>[],
    this.actions = const <Widget>[],
    this.bottomInset = 0,
  });

  final String title;
  final String closeLabel;
  final VoidCallback onClose;
  final Widget? mark;
  final List<Widget> lines;
  final List<Widget> actions;
  final double bottomInset;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    primary: false,
    padding: EdgeInsetsDirectional.fromSTEB(AppSpacing.lg, 0, AppSpacing.sm, bottomInset),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (mark case final mark?)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 11, end: AppSpacing.md),
                child: mark,
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.heading,
                  ),
                ),
              ),
            ),
            IconCircleButton(
              icon: const GlyphIcon(Glyph.close, size: 15, stroke: 2),
              tone: CircleTone.plain,
              semanticLabel: closeLabel,
              onPressed: onClose,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...lines,
              if (actions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: actions,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// What there is to know and to do about the selected item.
class ItemCard extends StatelessWidget {
  /// Creates the card.
  const ItemCard({
    super.key,
    required this.item,
    required this.words,
    required this.screen,
    required this.onClose,
    this.isOverdue = false,
    this.bottomInset = 0,
  });

  /// The item.
  final TimelineItem item;

  /// Writes it.
  final TimelineWords words;

  /// The context of the screen, which outlives the card.
  final BuildContext screen;

  /// Lets go of the item.
  final VoidCallback onClose;

  /// Whether it is an overdue task.
  final bool isOverdue;

  /// What the bottom bar covers.
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    return _CardFrame(
      title: item.title,
      mark: ItemMark(item: item),
      closeLabel: words.tasks.l10n.actionClose,
      onClose: onClose,
      bottomInset: bottomInset,
      lines: <Widget>[
        for (final line in _lines(item))
          Text(line, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption),
      ],
      actions: switch (item) {
        TaskItem(:final task) => _taskActions(task),
        SessionItem(:final task) => <Widget>[
          _ghost(words.tasks.l10n.timelineOpenTask, () => _openTask(task)),
        ],
        LiveItem(:final timer) => <Widget>[
          PrimaryButton.compact(
            label: words.tasks.l10n.timelineOpenTimer,
            onPressed: () => _openTimer(timer),
          ),
        ],
        AppointmentItem() => <Widget>[
          _ghost(words.tasks.l10n.actionEdit, () => _openAppointment(item)),
          _ghost(
            words.tasks.l10n.actionDelete,
            () => unawaited(AppointmentActions(screen).delete(item.occurrence)),
          ),
        ],
        LoggedItem() => <Widget>[_ghost(words.tasks.l10n.actionEdit, () => _openEntry(item))],
      },
    );
  }

  List<String> _lines(TimelineItem item) {
    final planning = words.tasks.planning;
    final l10n = words.tasks.l10n;
    String on(DateTime instant) => planning.day(planning.rule.dateOf(instant.toLocal()));
    switch (item) {
      case TaskItem(:final task):
        final work = task.workDate;
        final deadline = task.deadline;
        final due = deadline == null
            ? null
            : deadline.hasTime
            ? deadline.startIn(planning.rule)
            : deadline.endIn(planning.rule);
        return <String>[
          if (task.completion case final completion?)
            '${on(completion.at)} · ${words.when(item)}'
          else if (work != null)
            <String>[
              if (isOverdue) words.kind(item, isOverdue: true),
              planning.taskDate(work),
              if (task.estimate case final estimate?) planning.duration(estimate),
              if (task.postponementCount > 0) l10n.tasksPostponed(task.postponementCount),
            ].join(' · '),
          if (due != null && !task.isDone)
            '${words.tasks.deadline(task)} · ${words.left(due.difference(planning.now))}',
        ];
      case AppointmentItem(:final occurrence):
        final details = occurrence.details;
        return <String>[
          '${planning.day(details.time.firstDate)} · ${words.when(item)}',
          if (details.place.isNotEmpty) EntryText.isolate(details.place),
          if (occurrence.series.recurrence case final rule?) planning.recurrence(rule),
          if (details.note.isNotEmpty) EntryText.isolate(details.note),
        ];
      case LoggedItem(:final entry, :final range):
        final field = item.tracker.fields.where((field) => field.id != item.fieldId);
        final text = EntryText.of(screen);
        return <String>[
          <String>[planning.day(entry.day), words.when(item)].join(' · '),
          if (range != null)
            <String>[
              for (final other in field)
                if (entry.values[other.id] case final value?)
                  EntryText.isolate(text.value(other, value)),
            ].join(' · '),
        ].where((line) => line.isNotEmpty).toList();
      case SessionItem(:final session):
        return <String>['${planning.day(session.day)} · ${words.when(item)}'];
      case LiveItem(:final timer):
        final startedAt = switch (timer) {
          LiveTrackerTimer(:final state) => state.startedAt,
          LiveTaskTimer(timer: final task) => task.startedAt,
        };
        return <String>['${words.when(item)} · ${l10n.timelineSince(words.time(startedAt))}'];
    }
  }

  List<Widget> _taskActions(Task task) {
    final l10n = words.tasks.l10n;
    final actions = TaskActions(screen);
    final more = IconCircleButton(
      icon: actionIcon(Icons.more_horiz_rounded),
      semanticLabel: l10n.timelineMore,
      onPressed: () => unawaited(showTaskMenu(actions, <Task>[task], onEdit: _openTask)),
    );
    if (task.isDone) {
      return <Widget>[_ghost(l10n.tasksReopen, () => unawaited(actions.reopen(task))), more];
    }
    return <Widget>[
      PrimaryButton.compact(
        label: l10n.tasksComplete,
        onPressed: () => unawaited(actions.complete(<Task>[task])),
      ),
      if (isOverdue && task.workDate!.date.isBefore(words.tasks.planning.today))
        _ghost(
          l10n.timelineBringBack,
          () => unawaited(actions.planFor(<Task>[task], words.tasks.planning.today)),
        )
      else
        _ghost(l10n.timelinePostpone, () => unawaited(_postpone(actions, task))),
      _ghost(l10n.timelineStartTimer, () => unawaited(startTaskTimer(screen, taskId: task.id))),
      more,
    ];
  }

  Future<void> _postpone(TaskActions actions, Task task) async {
    final planned = task.workDate?.date;
    final day = await askForDay(screen, value: planned?.next);
    if (day != null && screen.mounted) await actions.planFor(<Task>[task], day);
  }

  static Widget _ghost(String label, VoidCallback onPressed) =>
      GhostButton(label: label, compact: true, onPressed: onPressed);

  void _openTask(Task task) =>
      unawaited(pushPage<void>(Navigator.of(screen), (_) => TaskEditorScreen(taskId: task.id)));

  void _openAppointment(AppointmentItem item) => unawaited(
    pushPage<void>(
      Navigator.of(screen),
      (_) => AppointmentEditorScreen(occurrence: item.occurrence),
    ),
  );

  void _openEntry(LoggedItem item) {
    // An undo toast would lie over the sheet.
    UndoToastHost.maybeOf(screen)?.dismiss();
    unawaited(showEntrySheet(screen, trackerId: item.tracker.id, entryId: item.entry.id));
  }

  void _openTimer(LiveTimer timer) {
    UndoToastHost.maybeOf(screen)?.dismiss();
    unawaited(timer is LiveTaskTimer ? showTaskTimerSheet(screen) : showTimerSheet(screen));
  }
}

/// What can begin at the empty moment the user pointed at.
class OpeningCard extends StatelessWidget {
  /// Creates the card.
  const OpeningCard({
    super.key,
    required this.opening,
    required this.words,
    required this.actions,
    required this.onClose,
    this.bottomInset = 0,
  });

  /// The moment.
  final TimelineOpening opening;

  /// Writes it.
  final TimelineWords words;

  /// Opens the editors.
  final TimelineActions actions;

  /// Lets go of the moment.
  final VoidCallback onClose;

  /// What the bottom bar covers.
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final l10n = words.tasks.l10n;
    Widget choice(String label, Future<void> Function(TimelineOpening) add) => GhostButton(
      label: label,
      icon: const GlyphIcon(Glyph.plus, size: 13, stroke: 2.2),
      compact: true,
      onPressed: () {
        final at = opening;
        onClose();
        unawaited(add(at));
      },
    );
    return _CardFrame(
      title: words.moment(opening.at, dateOnly: opening.dateOnly),
      closeLabel: l10n.actionClose,
      onClose: onClose,
      bottomInset: bottomInset,
      lines: <Widget>[
        Text(l10n.timelineAddAt, style: AppText.caption.copyWith(color: AppColors.muted)),
      ],
      actions: <Widget>[
        choice(l10n.timelineAddAppointment, actions.addAppointment),
        choice(l10n.timelineAddTask, actions.addTask),
      ],
    );
  }
}

/// Items at one moment that no zoom can part.
class GroupCard extends StatelessWidget {
  /// Creates the card.
  const GroupCard({
    super.key,
    required this.items,
    required this.words,
    required this.onSelect,
    required this.onClose,
    this.bottomInset = 0,
  });

  /// The items.
  final List<TimelineItem> items;

  /// Writes them.
  final TimelineWords words;

  /// Chooses one.
  final ValueChanged<String> onSelect;

  /// Lets go of them.
  final VoidCallback onClose;

  /// What the bottom bar covers.
  final double bottomInset;

  @override
  Widget build(BuildContext context) => _CardFrame(
    title: words.tasks.l10n.timelineGroup(items.length),
    closeLabel: words.tasks.l10n.actionClose,
    onClose: onClose,
    bottomInset: bottomInset,
    lines: <Widget>[
      for (final item in items)
        SizedBox(
          height: 54,
          child: ItemRow(item: item, words: words, onPressed: () => onSelect(item.id)),
        ),
    ],
  );
}
