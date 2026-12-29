import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../domain/models/models.dart';
import '../../ui/timeline/timeline.dart';
import '../agenda/appointment_text.dart';
import '../entry/entry_text.dart';
import '../tasks/logic/task_text.dart';
import 'timeline_model.dart';

/// Writes everything on and beside the timeline in the current language.
class TimelineWords {
  /// The writer for [context].
  TimelineWords.of(BuildContext context)
    : _entry = EntryText.of(context),
      tasks = TaskText.of(context),
      _locale = Localizations.localeOf(context).languageCode,
      direction = Directionality.of(context);

  final EntryText _entry;

  /// Writes about tasks and, through its planning part, days and times.
  final TaskText tasks;

  final String _locale;

  /// The reading direction.
  final TextDirection direction;

  /// "5:20 PM".
  String time(DateTime instant) => _entry.time(instant);

  /// "Monday 28 December", or "Today" and its neighbours by name.
  String day(LogicalDate date) => tasks.planning.day(date);

  /// "2:00 PM – 3:30 PM".
  String hours(DateTime start, DateTime end) => '${time(start)} – ${time(end)}';

  /// "1 h 30 min".
  String duration(Duration duration) => tasks.planning.duration(duration);

  /// A moment that was pointed at or dragged to.
  String moment(DateTime at, {required bool dateOnly}) {
    final planning = tasks.planning;
    final text = dateOnly ? planning.day(planning.rule.dateOf(at)) : planning.moment(at);
    return text;
  }

  /// How long until a deadline, or since: "3 days left".
  String left(Duration left) {
    final l10n = tasks.l10n;
    final late = left.isNegative;
    final span = left.abs();
    if (span.inHours >= 48) {
      final days = (span.inHours / 24).round();
      return late ? l10n.timelineDaysLate(days) : l10n.timelineDaysLeft(days);
    }
    final rest = duration(Duration(minutes: span.inMinutes));
    return late ? l10n.timelineLate(rest) : l10n.timelineLeft(rest);
  }

  String _axis(TimelineUnit unit, DateTime date, {required bool compact}) => switch (unit) {
    TimelineUnit.month => DateFormat.MMM(_locale).format(date),
    TimelineUnit.day || TimelineUnit.week =>
      compact ? '${date.day}' : '${DateFormat.E(_locale).format(date)} ${date.day}',
    _ when _entry.use24Hour => time(date),
    _ when date.minute != 0 =>
      '${(date.hour + 11) % 12 + 1}:${date.minute.toString().padLeft(2, '0')}',
    _ => '${(date.hour + 11) % 12 + 1} ${date.hour < 12 ? _entry.l10n.timeAm : _entry.l10n.timePm}',
  };

  String _heading(TimelineUnit unit, DateTime date) {
    final day = LogicalDate(date.year, date.month, date.day);
    return switch (unit) {
      TimelineUnit.day => tasks.planning.fullDay(day),
      TimelineUnit.month => _entry.month(day),
      _ => '${date.year}',
    };
  }

  /// The second line under the name of [item]: when it is, or what was logged.
  String when(TimelineItem item) {
    final l10n = tasks.l10n;
    switch (item) {
      case LoggedItem(:final range?):
        return '${hours(range.start, range.end)} · ${duration(range.duration)}';
      case LoggedItem(:final entry, :final tracker):
        return _values(entry, tracker);
      case SessionItem(:final session):
        return '${hours(session.startedAt, session.endedAt)} · ${duration(session.elapsed)}';
      case LiveItem(:final timer):
        return timer.isRunning ? l10n.timelineRunning : l10n.timelinePaused;
      case TaskItem(:final task):
        if (task.completion case final completion?) {
          return l10n.tasksDoneAt(time(completion.at.toLocal()));
        }
        final work = task.workDate;
        if (work == null) return tasks.deadline(task);
        if (!work.hasTime) return l10n.timelineAnyTime;
        final start = work.startIn(tasks.planning.rule);
        return task.estimate == null ? time(start) : hours(start, start.add(task.estimate!));
      case AppointmentItem(:final occurrence):
        return tasks.planning.hours(occurrence.details.time);
    }
  }

  String _values(Entry entry, Tracker tracker) => <String>[
    for (final field in tracker.fields)
      if (entry.values[field.id] case final value?)
        if (_entry.value(field, value) case final text when text.isNotEmpty)
          EntryText.isolate(text),
  ].join(' · ');

  /// What [item] is, for those who cannot see its shape.
  String kind(TimelineItem item, {bool isOverdue = false}) {
    final l10n = tasks.l10n;
    return switch (item) {
      LoggedItem() || SessionItem() => l10n.timelineKindLogged,
      LiveItem() => l10n.timelineKindTimer,
      TaskItem(:final task) when task.isDone => l10n.timelineKindDone,
      TaskItem() => isOverdue ? l10n.timelineKindOverdue : l10n.timelineKindTask,
      AppointmentItem() => l10n.timelineKindAppointment,
    };
  }

  /// The words on the thread. [itemOf] finds the record behind an id.
  TimelineStrings strings(TimelineItem? Function(String id) itemOf) {
    final l10n = tasks.l10n;
    String whenOf(String id) {
      final item = itemOf(id);
      return item == null ? '' : when(item);
    }

    return TimelineStrings(
      direction: direction,
      axisLabel: _axis,
      axisContext: _heading,
      now: time,
      backToNow: l10n.agendaNow,
      duration: duration,
      pointTime: (point) => whenOf(point.id),
      moment: moment,
      stretch: (start, end) => '${hours(start, end)} · ${duration(end.difference(start))}',
      postponed: l10n.tasksPostponed,
      overdueCount: l10n.timelineOverdue,
      deadlineOf: (point) => l10n.timelineDue(EntryText.isolate(point.title)),
      timeLeft: left,
      timePast: (past) => left(-past),
      viewLabel: l10n.timelineView,
      dayHeading: (date) => day(LogicalDate(date.year, date.month, date.day)),
      pointSummary: (point, {required isOverdue}) {
        final item = itemOf(point.id);
        return item == null
            ? point.title
            : l10n.timelineSummary(kind(item, isOverdue: isOverdue), item.title, when(item));
      },
      spanSummary: (span) =>
          l10n.timelineSummary(l10n.timelineKindLogged, span.title, whenOf(span.id)),
      emptyList: l10n.timelineEmpty,
    );
  }
}
