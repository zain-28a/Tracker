import 'package:flutter/widgets.dart' show TextDirection;

import 'engine/axis_ticks.dart';
import 'timeline_items.dart';

/// Every word the timeline shows or speaks, supplied by the screen from its
/// localisations. The timeline itself holds no text.
class TimelineStrings {
  /// Bundles the texts.
  const TimelineStrings({
    required this.direction,
    required this.axisLabel,
    required this.axisContext,
    required this.now,
    required this.backToNow,
    required this.duration,
    required this.pointTime,
    required this.moment,
    required this.stretch,
    required this.postponed,
    required this.overdueCount,
    required this.deadlineOf,
    required this.timeLeft,
    required this.timePast,
    required this.viewLabel,
    required this.dayHeading,
    required this.pointSummary,
    required this.spanSummary,
    required this.emptyList,
  });

  /// The reading direction of the language.
  final TextDirection direction;

  /// A label on the axis. For clock units the time ("14:00"), for a day its
  /// short name and number ("Mon 28"), for a month its short name. With
  /// [compact] a day is its number alone and a month is as short as possible.
  final String Function(TimelineUnit unit, DateTime date, {required bool compact}) axisLabel;

  /// The heading over the axis: the full date for a day, month and year for a
  /// month, the year for a year.
  final String Function(TimelineUnit unit, DateTime date) axisContext;

  /// The chip on the axis over the present: the time, or the word "Now".
  final String Function(DateTime now) now;

  /// The label of the pill that returns to the present.
  final String backToNow;

  /// The length of a logged range ("1 h 20 min").
  final String Function(Duration duration) duration;

  /// The second line of a pendant: when a task is planned or an appointment is
  /// ("14:00", "14:00 to 15:30", "All day").
  final String Function(TimelinePoint point) pointTime;

  /// The instant a dragged task would move to. [dateOnly] when it moves by
  /// whole days.
  final String Function(DateTime instant, {required bool dateOnly}) moment;

  /// The time an item would take while one of its ends is dragged
  /// ("2:00 PM – 3:30 PM, 1 h 30 min").
  final String Function(DateTime start, DateTime end) stretch;

  /// How often a task was postponed ("Postponed twice"). Never asked for 0.
  final String Function(int count) postponed;

  /// Several overdue tasks shown as one ("4 overdue").
  final String Function(int count) overdueCount;

  /// The caption of a deadline mark ("Due: Physics report").
  final String Function(TimelinePoint point) deadlineOf;

  /// On the thread to a deadline ahead ("3 days left").
  final String Function(Duration left) timeLeft;

  /// On the thread to a deadline that has passed ("2 days late").
  final String Function(Duration past) timePast;

  /// What a screen reader calls the timeline.
  final String viewLabel;

  /// The heading of a day in the list for screen readers.
  final String Function(DateTime day) dayHeading;

  /// A task or appointment in one sentence, for screen readers.
  final String Function(TimelinePoint point, {required bool isOverdue}) pointSummary;

  /// A logged range in one sentence, for screen readers.
  final String Function(TimelineSpan span) spanSummary;

  /// What the list says when there is nothing in it.
  final String emptyList;
}
