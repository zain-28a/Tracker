import 'dart:math' as math;

import '../models/field.dart';
import '../models/field_value.dart';
import '../models/goal.dart';
import '../models/scoring_config.dart';

/// A score at or above this counts as "met". Guards streaks against
/// floating-point dust.
const double metThreshold = 1 - 1e-9;

/// Whether [score] counts as a fully met day.
bool isMetScore(double score) => score >= metThreshold;

/// The daily score of a [total] against a [goal], from 0 to 1.
///
/// * at least X: `min(1, total / X)`
/// * at most X: `1` when `total <= X`, otherwise `X / total`
/// * between X and Y: `1` inside; below, `total / X`; above, `Y / total`
/// * no goal: `null`, because the tracker is not scored
///
/// A target of zero is always met by "at least", and "at most zero" scores
/// 0 for any total above zero.
double? goalScore(Goal goal, double total) {
  final value = math.max(0.0, total);
  switch (goal.type) {
    case GoalType.none:
      return null;
    case GoalType.atLeast:
      return _towards(value, goal.lower!);
    case GoalType.atMost:
      return _within(value, goal.upper!);
    case GoalType.between:
      if (value < goal.lower!) return _towards(value, goal.lower!);
      return _within(value, goal.upper!);
  }
}

double _towards(double total, double target) =>
    target <= 0 ? 1 : math.min(1, total / target).toDouble();

double _within(double total, double limit) => total <= limit ? 1 : limit / total;

/// The score of a [total] under [config]: [goalScore] with the config's
/// effective goal. For a time of day, the goal's wall-clock minutes are
/// first measured from the start of the logical day, like the total is.
///
/// A time window that straddles the start of the day (between 04:00 and
/// 06:00 when the day starts at 05:00) scores 1 on both sides of it, and
/// between its two ends the better of the two "between" ratios.
double? configScore(ScoringConfig config, double total) {
  var goal = config.effectiveGoal;
  if (config.primaryFieldType == FieldType.timeOfDay && goal.isSet) {
    double? shift(double? minutes) =>
        minutes == null ? null : TimeOfDayValue.intoDay(minutes, dayStartHour: config.dayStartHour);
    goal = switch (goal.type) {
      GoalType.none => goal,
      GoalType.atLeast => Goal.atLeast(shift(goal.lower)!),
      GoalType.atMost => Goal.atMost(shift(goal.upper)!),
      GoalType.between => Goal.between(shift(goal.lower)!, shift(goal.upper)!),
    };
  }
  if (goal.type == GoalType.between && goal.lower! > goal.upper!) {
    return math.max(_towards(total, goal.lower!), _within(total, goal.upper!));
  }
  return goalScore(goal, total);
}
