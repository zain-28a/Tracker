import 'field.dart';
import 'field_value.dart';
import 'json.dart';

/// The four kinds of goal.
enum GoalType {
  /// No goal: the tracker is only recorded and never enters adherence.
  none,

  /// The daily total should reach a value.
  atLeast,

  /// The daily total should stay under a value (the inverse goal).
  atMost,

  /// The daily total should fall between two values.
  between,
}

/// A goal on the daily total of a tracker's primary field.
///
/// Values are in the primary field's `MeasureUnit`: seconds for durations
/// and time ranges, the field's own unit for numbers, rating points for
/// ratings, and wall-clock minutes since midnight for a time of day.
class Goal {
  const Goal._(this.type, this.lower, this.upper);

  /// No goal.
  const Goal.none() : this._(GoalType.none, null, null);

  /// Reach at least [value].
  const Goal.atLeast(double value) : this._(GoalType.atLeast, value, null);

  /// Stay at or under [value].
  const Goal.atMost(double value) : this._(GoalType.atMost, null, value);

  /// Land between [lower] and [upper], both included.
  const Goal.between(double lower, double upper) : this._(GoalType.between, lower, upper);

  /// Reads a goal written by [toJson]. Rejects negative values. Whether the
  /// bounds of a `between` are the right way round depends on the field, so
  /// the owner of the goal checks that with [isValidFor].
  factory Goal.fromJson(JsonReader json) {
    final type = json.enumValue('type', GoalType.values);
    final goal = switch (type) {
      GoalType.none => const Goal.none(),
      GoalType.atLeast => Goal.atLeast(json.number('lower')),
      GoalType.atMost => Goal.atMost(json.number('upper')),
      GoalType.between => Goal.between(json.number('lower'), json.number('upper')),
    };
    if (!goal._hasUsableValues) {
      throw ModelFormatException(json.path, 'goal values are out of range');
    }
    return goal;
  }

  /// The kind of goal.
  final GoalType type;

  /// The value to reach (`atLeast`) or the lower bound (`between`).
  final double? lower;

  /// The limit (`atMost`) or the upper bound (`between`).
  final double? upper;

  /// Whether there is a goal at all.
  bool get isSet => type != GoalType.none;

  /// Whether the values make sense for a primary field of [type]: finite,
  /// not negative, and `lower` not above `upper`.
  ///
  /// A time of day may have its bounds either way round, because a window
  /// can cross midnight: "between 23:00 and 01:00".
  bool isValidFor(FieldType type) {
    if (!_hasUsableValues) return false;
    if (type == FieldType.timeOfDay) {
      bool fits(double? v) => v == null || v < TimeOfDayValue.minutesPerDay;
      return fits(lower) && fits(upper);
    }
    return lower == null || upper == null || lower! <= upper!;
  }

  bool get _hasUsableValues {
    bool ok(double? v) => v != null && v.isFinite && v >= 0;
    return switch (type) {
      GoalType.none => true,
      GoalType.atLeast => ok(lower),
      GoalType.atMost => ok(upper),
      GoalType.between => ok(lower) && ok(upper),
    };
  }

  /// The goal as JSON.
  JsonMap toJson() => <String, Object?>{
    'type': type.name,
    if (lower != null) 'lower': lower,
    if (upper != null) 'upper': upper,
  };

  @override
  bool operator ==(Object other) =>
      other is Goal && other.type == type && other.lower == lower && other.upper == upper;

  @override
  int get hashCode => Object.hash(type, lower, upper);

  @override
  String toString() => 'Goal(${type.name}, $lower, $upper)';
}
