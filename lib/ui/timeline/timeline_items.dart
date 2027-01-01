import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

/// A stretch of time that was logged: a study session, a run, a live timer.
///
/// It is drawn as a coloured section of the lit thread.
@immutable
class TimelineSpan {
  /// Creates a span. Leave [end] out while a timer is still running.
  const TimelineSpan({
    required this.id,
    required this.title,
    required this.color,
    required this.start,
    this.end,
    this.bounds,
  });

  /// Identifies the span in callbacks. Unique across spans and points.
  final String id;

  /// What was done: usually the tracker's name.
  final String title;

  /// The tracker's colour.
  final Color color;

  /// When it began.
  final DateTime start;

  /// When it ended, or null while it is still running.
  final DateTime? end;

  /// How early and how late it may be moved and stretched by hand, or null
  /// when it stays as it was logged.
  final (DateTime, DateTime)? bounds;

  @override
  bool operator ==(Object other) =>
      other is TimelineSpan &&
      other.id == id &&
      other.title == title &&
      other.color == color &&
      other.start == start &&
      other.end == end &&
      other.bounds == bounds;

  @override
  int get hashCode => Object.hash(id, title, color, start, end, bounds);
}

/// What a [TimelinePoint] stands for.
enum TimelinePointKind {
  /// Something to do. It can be postponed, become overdue and be dragged.
  task,

  /// Something that happens at a set time. It never branches.
  appointment,

  /// A deadline that stands on its own: its task has no work date.
  deadline,

  /// Something logged that took no time: a glass of water, a weight.
  log,
}

/// A task, an appointment or another single moment on the timeline.
///
/// It knows nothing of the app's models: the screen that shows the
/// timeline maps its records to points.
@immutable
class TimelinePoint {
  /// Creates a point at [start].
  const TimelinePoint({
    required this.id,
    required this.title,
    required this.kind,
    required this.start,
    this.end,
    this.allDay = false,
    this.color,
    this.originalStart,
    this.since,
    this.postponements = 0,
    this.deadline,
    this.completedAt,
  }) : assert(postponements >= 0);

  /// Identifies the point in callbacks. Unique across spans and points.
  final String id;

  /// The title, shown beside its mark.
  final String title;

  /// Task or appointment.
  final TimelinePointKind kind;

  /// When it is planned for now. For a task that was moved, the new date.
  final DateTime start;

  /// When it ends, for an appointment or a task with an estimate.
  final DateTime? end;

  /// Whether only the date matters. Any instant inside the logical day will
  /// do for [start]; the mark sits in the middle of that day, and a task is
  /// overdue only once the day is over.
  final bool allDay;

  /// The colour of its list or calendar, or null for white.
  final Color? color;

  /// Where the task was planned before it was postponed, as an exact instant also
  /// with [allDay]. Null when it is no later than it ever was.
  final DateTime? originalStart;

  /// When the item came to be: no branch begins before it. Null when that is not
  /// known.
  final DateTime? since;

  /// How many times the task was postponed.
  final int postponements;

  /// When the task must be done.
  final DateTime? deadline;

  /// When the task was completed, or null while it is open.
  final DateTime? completedAt;

  /// Whether this is a task.
  bool get isTask => kind == TimelinePointKind.task;

  /// Whether this is a completed task.
  bool get isDone => completedAt != null;

  /// Whether it can be moved along the thread by hand.
  bool get isMovable => (isTask && !isDone) || kind == TimelinePointKind.appointment;

  /// Whether its ends can be dragged.
  bool get isResizable => isMovable && end != null && !allDay;

  @override
  bool operator ==(Object other) =>
      other is TimelinePoint &&
      other.id == id &&
      other.title == title &&
      other.kind == kind &&
      other.start == start &&
      other.end == end &&
      other.allDay == allDay &&
      other.color == color &&
      other.originalStart == originalStart &&
      other.since == since &&
      other.postponements == postponements &&
      other.deadline == deadline &&
      other.completedAt == completedAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    kind,
    start,
    end,
    allDay,
    color,
    originalStart,
    since,
    postponements,
    deadline,
    completedAt,
  );
}

/// Everything one timeline shows. Order does not matter.
@immutable
class TimelineData {
  /// Bundles [spans] and [points].
  const TimelineData({this.spans = const [], this.points = const []});

  /// The logged time ranges.
  final List<TimelineSpan> spans;

  /// The tasks and appointments.
  final List<TimelinePoint> points;

  /// The point with [id], or null.
  TimelinePoint? point(String id) {
    for (final point in points) {
      if (point.id == id) return point;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is TimelineData && listEquals(other.spans, spans) && listEquals(other.points, points);

  @override
  int get hashCode => Object.hash(Object.hashAll(spans), Object.hashAll(points));
}
