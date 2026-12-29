import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/time/logical_day.dart';
import '../../../domain/models/models.dart';

/// The second line of a tracker's row: what it measures, its goal and when
/// it is due, such as "Duration · At least 8 h · 3 times a week".
String trackerSummary(Tracker tracker, AppLocalizations l10n, {required bool use24Hour}) {
  final field = tracker.primaryField;
  if (field == null) return '';
  final goal = _goalText(tracker.goal, field, l10n, use24Hour: use24Hour);
  // Without a goal nothing is due, except "done", which is a goal by itself.
  final isScored = goal != null || field.type == FieldType.yesNo;
  return <String>[
    _measureText(field, l10n, hasGoal: goal != null),
    ?goal,
    if (isScored) scheduleText(tracker.schedule, l10n),
  ].join(' · ');
}

String _measureText(FieldDefinition field, AppLocalizations l10n, {required bool hasGoal}) {
  final unit = field.unit?.trim() ?? '';
  return switch (field.type) {
    FieldType.timeRange => l10n.trackersMeasureTimeRange,
    FieldType.timeOfDay => l10n.trackersMeasureTimeOfDay,
    FieldType.duration => l10n.trackersMeasureDuration,
    // The goal already names the unit.
    FieldType.number when unit.isEmpty || hasGoal => l10n.trackersMeasureNumber,
    FieldType.number => l10n.trackersMeasureNumberUnit(unit),
    FieldType.yesNo => l10n.trackersMeasureYesNo,
    FieldType.rating => l10n.trackersMeasureRating(field.ratingMax),
    FieldType.singleSelect => l10n.trackersMeasureSingle,
    FieldType.multiSelect => l10n.trackersMeasureMulti,
    FieldType.text => l10n.trackersMeasureText,
  };
}

/// The goal of [tracker] in a few words, or `null` when it has none to change.
String? goalSummary(Tracker tracker, AppLocalizations l10n, {required bool use24Hour}) {
  final field = tracker.primaryField;
  return field == null ? null : _goalText(tracker.goal, field, l10n, use24Hour: use24Hour);
}

String? _goalText(
  Goal goal,
  FieldDefinition field,
  AppLocalizations l10n, {
  required bool use24Hour,
}) {
  if (!goal.isSet || !field.type.isMeasurable || field.type == FieldType.yesNo) return null;

  String amount(double value) {
    switch (field.type.measureUnit!) {
      case MeasureUnit.seconds:
        return l10n.durationShort(Duration(seconds: value.round()));
      case MeasureUnit.minutesIntoDay:
        final minutes = value.round();
        return AppFormat.clock(
          minutes ~/ 60 % 24,
          minutes % 60,
          use24Hour: use24Hour,
          am: l10n.timeAm,
          pm: l10n.timePm,
        );
      case MeasureUnit.number || MeasureUnit.rating || MeasureUnit.done:
        return AppFormat.number(value);
    }
  }

  // "20 pages", but "20 to 30 pages": the unit is said once, at the end.
  final unit = field.type == FieldType.number ? field.unit?.trim() ?? '' : '';
  String withUnit(String text) => unit.isEmpty ? text : '$text $unit';

  final isTime = field.type == FieldType.timeOfDay;
  return switch (goal.type) {
    GoalType.none => null,
    GoalType.atLeast when isTime => l10n.trackersGoalFromTime(amount(goal.lower!)),
    GoalType.atMost when isTime => l10n.trackersGoalByTime(amount(goal.upper!)),
    GoalType.atLeast => l10n.trackersGoalAtLeast(withUnit(amount(goal.lower!))),
    GoalType.atMost => l10n.trackersGoalAtMost(withUnit(amount(goal.upper!))),
    GoalType.between => l10n.trackersGoalBetween(
      amount(goal.lower!),
      withUnit(amount(goal.upper!)),
    ),
  };
}

/// A schedule in words; `null` means every day.
String scheduleText(Schedule? schedule, AppLocalizations l10n) {
  if (schedule == null) return l10n.trackersScheduleDaily;
  return switch (schedule.type) {
    ScheduleType.daily => l10n.trackersScheduleDaily,
    ScheduleType.timesPerWeek when schedule.count == 7 => l10n.trackersScheduleDaily,
    ScheduleType.timesPerWeek => l10n.trackersScheduleWeekly(schedule.count),
    ScheduleType.everyNDays => l10n.trackersScheduleEvery(schedule.count),
    ScheduleType.weekdays when schedule.weekdays.length == 7 => l10n.trackersScheduleDaily,
    ScheduleType.weekdays => _weekdaysText(schedule.weekdays, l10n),
  };
}

/// Weekdays in the order of the week, three or more in a row as a range:
/// "Sun to Thu", or "Sun, Tue, Thu".
String _weekdaysText(Set<int> weekdays, AppLocalizations l10n) {
  final week = <int>[for (var i = 0; i < 7; i++) (kWeekStart - 1 + i) % 7 + 1];
  String name(int index) => l10n.trackersWeekdayShort('d${week[index]}');
  final parts = <String>[];
  for (var from = 0; from < 7; from++) {
    if (!weekdays.contains(week[from])) continue;
    var to = from;
    while (to + 1 < 7 && weekdays.contains(week[to + 1])) {
      to++;
    }
    if (to - from >= 2) {
      parts.add(l10n.trackersWeekdayRange(name(from), name(to)));
      from = to;
    } else {
      parts.add(name(from));
    }
  }
  return parts.join(l10n.trackersListComma);
}
