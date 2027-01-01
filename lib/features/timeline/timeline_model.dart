import 'dart:ui' show Color;

import '../../core/theme/app_colors.dart';
import '../../domain/agenda/occurrence.dart';
import '../../domain/models/models.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/timeline/timeline.dart';
import '../tasks/timer/live_timer.dart';

/// What stands behind one item on the thread.
sealed class TimelineItem {
  const TimelineItem();

  /// Its id on the timeline.
  String get id;

  /// Its name.
  String get title;

  /// Its colour.
  Color get color;
}

/// Something logged on a tracker.
class LoggedItem extends TimelineItem {
  /// Creates the item. [fieldId] is the field that holds its hours, or null
  /// when it took no time.
  const LoggedItem(this.entry, this.tracker, [this.fieldId]);

  /// The entry.
  final Entry entry;

  /// Its tracker.
  final Tracker tracker;

  /// The field with its hours.
  final String? fieldId;

  /// Its hours, or null when it took no time.
  TimeRangeValue? get range => fieldId == null ? null : entry.values[fieldId] as TimeRangeValue?;

  @override
  String get id => fieldId == null ? 'entry:${entry.id}' : 'entry:${entry.id}:$fieldId';

  @override
  String get title => tracker.name;

  @override
  Color get color => Color(tracker.color);
}

/// Time spent on a task.
class SessionItem extends TimelineItem {
  /// Creates the item.
  const SessionItem(this.session, this.task, this.color);

  /// The session.
  final TaskSession session;

  /// The task it was spent on.
  final Task task;

  @override
  final Color color;

  @override
  String get id => 'session:${session.id}';

  @override
  String get title => task.title;
}

/// A live timer.
class LiveItem extends TimelineItem {
  /// Creates the item.
  const LiveItem(this.timer);

  /// The timer.
  final LiveTimer timer;

  @override
  String get id => 'live:${timer.id}';

  @override
  String get title => timer.name;

  @override
  Color get color => timer.color;
}

/// A task: planned, done, or known by its deadline alone.
class TaskItem extends TimelineItem {
  /// Creates the item.
  const TaskItem(this.task, this.color);

  /// The task.
  final Task task;

  @override
  final Color color;

  /// The id of the task with [taskId].
  static String idOf(String taskId) => 'task:$taskId';

  @override
  String get id => idOf(task.id);

  @override
  String get title => task.title;
}

/// An appointment, one of its occurrences.
class AppointmentItem extends TimelineItem {
  /// Creates the item.
  const AppointmentItem(this.occurrence);

  /// The occurrence.
  final AppointmentOccurrence occurrence;

  @override
  String get id => 'appointment:${occurrence.key}';

  @override
  String get title => occurrence.details.title;

  @override
  Color get color => Color(occurrence.details.color);
}

/// Where an item that was just dropped should be shown until storage answers.
typedef TimelinePreview = ({String id, DateTime start, DateTime? end});

/// The user's records as the timeline draws them, and the way back from an id
/// to its record.
class TimelineModel {
  const TimelineModel._(this.data, this._items);

  /// Nothing at all.
  static const TimelineModel empty = TimelineModel._(TimelineData(), <String, TimelineItem>{});

  /// Turns records into spans and points.
  ///
  /// [trackers] are all that are not deleted; only those that show on the
  /// timeline count, which is how sleep stays off it. [preview] overrides the
  /// time of one item.
  factory TimelineModel.of({
    required LogicalDay rule,
    required DateTime now,
    required List<Tracker> trackers,
    required List<Entry> entries,
    required List<TaskSession> sessions,
    required List<TaskList> lists,
    required List<Task> tasks,
    required List<AppointmentOccurrence> appointments,
    List<LiveTimer> live = const <LiveTimer>[],
    TimelinePreview? preview,
  }) {
    final items = <String, TimelineItem>{};
    final spans = <TimelineSpan>[];
    final points = <TimelinePoint>[];

    void addSpan(TimelineItem item, DateTime start, DateTime? end, {(DateTime, DateTime)? bounds}) {
      items[item.id] = item;
      final moved = preview != null && preview.id == item.id;
      spans.add(
        TimelineSpan(
          id: item.id,
          title: item.title,
          color: item.color,
          start: (moved ? preview.start : start).toLocal(),
          end: (moved ? preview.end : end)?.toLocal(),
          bounds: bounds,
        ),
      );
    }

    final byTracker = <String, Tracker>{
      for (final tracker in trackers)
        if (tracker.showOnTimeline) tracker.id: tracker,
    };
    final byTask = <String, Task>{for (final task in tasks) task.id: task};
    final spansOf = <String>{};
    // Time on a task that was also logged as an amount is one thing done. Its
    // hours are the session's, so the entry is not shown beside it.
    final toldBySession = <String>{
      for (final session in sessions)
        if (session.ownsEntry && byTask.containsKey(session.taskId)) session.entryId!,
    };
    for (final entry in entries) {
      final tracker = byTracker[entry.trackerId];
      if (tracker == null || entry.isSkip) continue;
      for (final MapEntry(key: fieldId, :value) in entry.values.entries) {
        if (value is! TimeRangeValue) continue;
        spansOf.add(entry.id);
        addSpan(
          LoggedItem(entry, tracker, fieldId),
          value.start,
          value.end,
          bounds: _boundsOf(entry.day, value, rule, now),
        );
      }
      if (spansOf.contains(entry.id) || toldBySession.contains(entry.id)) continue;
      final item = LoggedItem(entry, tracker);
      items[item.id] = item;
      points.add(_logged(item, rule));
    }

    Color colorOf(Task task) => colorOfTask(task, lists: lists, trackers: trackers);
    for (final session in sessions) {
      // A session that was logged to a tracker is on the thread already.
      if (spansOf.contains(session.entryId)) continue;
      final task = byTask[session.taskId];
      if (task == null) continue;
      addSpan(SessionItem(session, task, colorOf(task)), session.startedAt, session.endedAt);
    }
    for (final timer in live) {
      if (timer is LiveTrackerTimer && !timer.tracker.showOnTimeline) continue;
      addSpan(LiveItem(timer), timer.startedAt, timer.pausedAt);
    }

    for (final task in tasks) {
      final item = TaskItem(task, colorOf(task));
      final point = _task(item, rule, preview?.id == item.id ? preview : null);
      if (point == null) continue;
      items[item.id] = item;
      points.add(point);
    }
    for (final occurrence in appointments) {
      final item = AppointmentItem(occurrence);
      final moved = preview != null && preview.id == item.id;
      items[item.id] = item;
      points.add(
        TimelinePoint(
          id: item.id,
          title: item.title,
          kind: TimelinePointKind.appointment,
          color: item.color,
          start: (moved ? preview.start : occurrence.start).toLocal(),
          end: (moved ? preview.end : occurrence.end)?.toLocal(),
          allDay: occurrence.isAllDay,
        ),
      );
    }
    return TimelineModel._(TimelineData(spans: spans, points: points), items);
  }

  /// What the timeline shows.
  final TimelineData data;

  final Map<String, TimelineItem> _items;

  /// Whether there is nothing to show.
  bool get isEmpty => _items.isEmpty;

  /// The record behind [id], or null when it is gone.
  TimelineItem? operator [](String? id) => _items[id];

  /// An entry belongs to its day, so its hours stay inside it, and nothing can
  /// have been done in the future.
  static (DateTime, DateTime) _boundsOf(
    LogicalDate day,
    TimeRangeValue value,
    LogicalDay rule,
    DateTime now,
  ) {
    DateTime earlier(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
    DateTime later(DateTime a, DateTime b) => a.isBefore(b) ? b : a;
    return (
      earlier(rule.startOf(day), value.start.toLocal()),
      later(earlier(rule.endOf(day), now), value.end.toLocal()),
    );
  }

  static TimelinePoint _logged(LoggedItem item, LogicalDay rule) {
    final entry = item.entry;
    final loggedAt = entry.loggedAt.toLocal();
    final time = entry.values.values.whereType<TimeOfDayValue>().firstOrNull;
    // Filled in on another day, the hour it was written down says nothing.
    final isLate = time == null && rule.dateOf(loggedAt) != entry.day;
    return TimelinePoint(
      id: item.id,
      title: item.title,
      kind: TimelinePointKind.log,
      color: item.color,
      start: time != null
          ? TaskDate(entry.day, minutes: time.minutes).startIn(rule)
          : isLate
          ? rule.startOf(entry.day)
          : loggedAt,
      allDay: isLate,
    );
  }

  /// Where the thread puts what has a date and no time.
  static DateTime _middleOf(LogicalDate day, LogicalDay rule) {
    final start = rule.startOf(day);
    return start.add(rule.endOf(day).difference(start) ~/ 2);
  }

  static TimelinePoint? _task(TaskItem item, LogicalDay rule, TimelinePreview? preview) {
    final task = item.task;
    final work = task.workDate;
    final deadline = task.deadline;
    // A deadline without a time is the end of its day.
    final due = deadline == null
        ? null
        : deadline.hasTime
        ? deadline.startIn(rule)
        : deadline.endIn(rule).subtract(const Duration(minutes: 1));
    final completedAt = task.completion?.at.toLocal();
    if (work == null && completedAt == null) {
      if (due == null) return null;
      return TimelinePoint(
        id: item.id,
        title: item.title,
        kind: TimelinePointKind.deadline,
        color: item.color,
        start: due,
      );
    }
    final start = preview?.start ?? work?.startIn(rule) ?? completedAt!;
    final hasTime = work?.hasTime ?? true;
    final shown = preview == null || work == null
        ? task
        : task.copyWith(workDate: TaskDate(rule.dateOf(start), minutes: work.minutes));
    final origin = shown.slippedFrom;
    return TimelinePoint(
      id: item.id,
      title: item.title,
      kind: TimelinePointKind.task,
      color: item.color == AppColors.ink ? null : item.color,
      start: start,
      end:
          preview?.end ??
          (hasTime && task.estimate != null && completedAt == null
              ? start.add(task.estimate!)
              : null),
      allDay: !hasTime,
      originalStart: origin == null
          ? null
          : origin.hasTime
          ? origin.startIn(rule)
          : _middleOf(origin.date, rule),
      since: task.createdAt.toLocal(),
      postponements: task.postponementCount,
      deadline: due,
      completedAt: completedAt,
    );
  }

  /// The logical days worth reading for a view from [first] to [last]: whole
  /// years with room to spare, so that it is read again rarely.
  static (LogicalDate, LogicalDate) windowFor(LogicalDate first, LogicalDate last) {
    final from = first.addDays(-120);
    final to = last.addDays(120);
    return (LogicalDate(from.year, 1, 1), LogicalDate(to.year, 12, 31));
  }
}
