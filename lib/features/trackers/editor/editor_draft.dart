import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../../domain/models/models.dart';

/// A goal while it is being written: a bound may still be missing, and both
/// bounds are kept when the type changes, so trying another type loses nothing.
@immutable
class GoalDraft {
  /// Creates a goal draft.
  const GoalDraft({this.type = GoalType.none, this.lower, this.upper});

  /// Reads a finished goal.
  GoalDraft.of(Goal goal) : this(type: goal.type, lower: goal.lower, upper: goal.upper);

  /// The kind of goal.
  final GoalType type;

  /// The value of "at least" and the lower bound of "between".
  final double? lower;

  /// The value of "at most" and the upper bound of "between".
  final double? upper;

  /// Whether the lower bound is part of the goal.
  bool get usesLower => type == GoalType.atLeast || type == GoalType.between;

  /// Whether the upper bound is part of the goal.
  bool get usesUpper => type == GoalType.atMost || type == GoalType.between;

  /// A copy with some values replaced; `null` keeps the old one.
  GoalDraft copyWith({GoalType? type, ValueGetter<double?>? lower, ValueGetter<double?>? upper}) =>
      GoalDraft(
        type: type ?? this.type,
        lower: lower == null ? this.lower : lower(),
        upper: upper == null ? this.upper : upper(),
      );

  /// The goal, or no goal while a bound is missing.
  Goal build() => switch (type) {
    GoalType.atLeast when lower != null => Goal.atLeast(lower!),
    GoalType.atMost when upper != null => Goal.atMost(upper!),
    GoalType.between when lower != null && upper != null => Goal.between(lower!, upper!),
    _ => const Goal.none(),
  };

  @override
  bool operator ==(Object other) =>
      other is GoalDraft && other.type == type && other.lower == lower && other.upper == upper;

  @override
  int get hashCode => Object.hash(type, lower, upper);
}

/// A schedule while it is being chosen. The settings of every type are kept.
@immutable
class ScheduleDraft {
  /// Creates a schedule draft.
  const ScheduleDraft({
    this.type = ScheduleType.daily,
    this.weekdays = const <int>{},
    this.times = 3,
    this.interval = 2,
    required this.anchor,
  });

  /// Reads a finished schedule. [today] is where a new interval would start.
  factory ScheduleDraft.of(Schedule? schedule, {required LogicalDate today}) {
    final draft = ScheduleDraft(anchor: schedule?.anchor ?? today);
    if (schedule == null) return draft;
    return draft.copyWith(
      type: schedule.type,
      weekdays: schedule.type == ScheduleType.weekdays ? schedule.weekdays : null,
      times: schedule.type == ScheduleType.timesPerWeek ? schedule.count : null,
      interval: schedule.type == ScheduleType.everyNDays ? schedule.count : null,
    );
  }

  /// The kind of schedule.
  final ScheduleType type;

  /// The chosen weekdays, Monday being 1.
  final Set<int> weekdays;

  /// Times per week.
  final int times;

  /// Days from one scheduled day to the next.
  final int interval;

  /// The first scheduled day of an interval.
  final LogicalDate anchor;

  /// A copy with some values replaced.
  ScheduleDraft copyWith({
    ScheduleType? type,
    Set<int>? weekdays,
    int? times,
    int? interval,
    LogicalDate? anchor,
  }) => ScheduleDraft(
    type: type ?? this.type,
    weekdays: weekdays ?? this.weekdays,
    times: times ?? this.times,
    interval: interval ?? this.interval,
    anchor: anchor ?? this.anchor,
  );

  /// The schedule as chosen.
  Schedule build() => switch (type) {
    ScheduleType.daily => const Schedule.daily(),
    ScheduleType.weekdays => Schedule.weekdays(weekdays),
    ScheduleType.timesPerWeek => Schedule.timesPerWeek(times),
    ScheduleType.everyNDays => Schedule.everyNDays(interval, anchor: anchor),
  };

  @override
  bool operator ==(Object other) =>
      other is ScheduleDraft &&
      other.type == type &&
      setEquals(other.weekdays, weekdays) &&
      other.times == times &&
      other.interval == interval &&
      other.anchor == anchor;

  @override
  int get hashCode => Object.hash(type, Object.hashAllUnordered(weekdays), times, interval, anchor);
}

/// Everything the editor holds, as one immutable value: undoing an edit is
/// putting an earlier draft back.
@immutable
class EditorDraft {
  /// Creates a draft. The goal and schedule of [tracker] are ignored in
  /// favour of [goals] and [schedule].
  EditorDraft({
    required this.tracker,
    required this.schedule,
    Map<String, GoalDraft> goals = const <String, GoalDraft>{},
  }) : goals = UnmodifiableMapView<String, GoalDraft>(goals);

  /// Reads a tracker into a draft.
  factory EditorDraft.of(Tracker tracker, {required LogicalDate today}) => EditorDraft(
    tracker: tracker,
    goals: <String, GoalDraft>{
      if (tracker.goal.isSet) tracker.primaryFieldId: GoalDraft.of(tracker.goal),
    },
    schedule: ScheduleDraft.of(tracker.schedule, today: today),
  );

  /// Name, icon, colour, fields and the other plain settings.
  final Tracker tracker;

  /// The goal written for each field, by field id. Only the main field's is
  /// saved; the others are there when the user switches back.
  final Map<String, GoalDraft> goals;

  /// The schedule.
  final ScheduleDraft schedule;

  /// The main field, or `null` while there are no fields.
  FieldDefinition? get primary => tracker.primaryField;

  /// The goal on the main field.
  GoalDraft get goal => goals[tracker.primaryFieldId] ?? const GoalDraft();

  /// Whether days are scored, which is what a schedule is for.
  bool get isScored => switch (primary?.type) {
    null => false,
    FieldType.yesNo => true,
    final type => type.isMeasurable && goal.type != GoalType.none,
  };

  /// A copy with some parts replaced.
  EditorDraft copyWith({
    Tracker? tracker,
    Map<String, GoalDraft>? goals,
    ScheduleDraft? schedule,
  }) => EditorDraft(
    tracker: tracker ?? this.tracker,
    goals: goals ?? this.goals,
    schedule: schedule ?? this.schedule,
  );

  /// The tracker to save. [original] is the stored one, if any: a schedule
  /// it never had is not written for a choice the user did not make.
  Tracker build({Tracker? original}) {
    final type = primary?.type;
    final measured = type != null && type.isMeasurable && type != FieldType.yesNo;
    Schedule? chosen = original?.schedule;
    if (isScored) {
      final implied = original != null && original.schedule == null;
      chosen = implied && schedule.type == ScheduleType.daily ? null : schedule.build();
    }
    final source = tracker.autoFill;
    return tracker.copyWith(
      // A link that no field can take any more goes.
      autoFill: source != null && tracker.fieldFor(source) != null ? source : null,
      name: tracker.name.trim(),
      fields: <FieldDefinition>[
        for (final field in tracker.fields)
          field.copyWith(
            name: field.name.trim(),
            unit: (field.unit ?? '').trim().isEmpty ? null : field.unit!.trim(),
            options: <SelectOption>[
              for (final option in field.options) option.copyWith(label: option.label.trim()),
            ],
          ),
      ],
      goal: measured ? goal.build() : const Goal.none(),
      schedule: chosen,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EditorDraft &&
      other.tracker == tracker &&
      mapEquals(other.goals, goals) &&
      other.schedule == schedule;

  @override
  int get hashCode => Object.hash(tracker, goals.length, schedule);
}
