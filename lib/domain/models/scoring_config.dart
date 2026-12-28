import '../../core/time/logical_day.dart';
import 'field.dart';
import 'goal.dart';
import 'json.dart';
import 'schedule.dart';

/// Everything needed to score one day of one tracker, frozen at a moment.
///
/// It is stored in two places: on every entry as its **snapshot** (what the
/// rules were when it was logged) and in the tracker's revision history
/// (what the rules were on days with no entry). Because of this, changing a
/// goal or a schedule never rescores the past.
class ScoringConfig {
  /// Creates a configuration.
  const ScoringConfig({
    required this.primaryFieldId,
    required this.primaryFieldType,
    required this.goal,
    this.unit,
    this.schedule,
    this.dayStartHour = LogicalDay.defaultStartHour,
  });

  /// Reads a configuration written by [toJson].
  factory ScoringConfig.fromJson(JsonReader json) {
    final hour = json.optInteger('dayStartHour') ?? LogicalDay.defaultStartHour;
    final schedule = json.optObject('schedule');
    final config = ScoringConfig(
      primaryFieldId: json.string('primaryFieldId'),
      primaryFieldType: json.enumValue('primaryFieldType', FieldType.values),
      goal: Goal.fromJson(json.object('goal')),
      unit: json.optString('unit'),
      schedule: schedule == null ? null : Schedule.fromJson(schedule),
      dayStartHour: hour.clamp(0, 23),
    );
    if (!config.goal.isValidFor(config.primaryFieldType)) {
      throw ModelFormatException('${json.path}.goal', 'goal values are out of range');
    }
    return config;
  }

  /// The field whose daily total is scored.
  final String primaryFieldId;

  /// That field's type, which decides how a day's entries add up.
  final FieldType primaryFieldType;

  /// The goal as the user set it.
  final Goal goal;

  /// The unit text of the primary field, for showing old days as they were.
  final String? unit;

  /// The schedule as the user set it, or `null` for none.
  final Schedule? schedule;

  /// The day start hour in force, which a time-of-day total is measured from.
  final int dayStartHour;

  /// The goal that scoring uses: a yes/no tracker always has the implicit
  /// goal "done", and a type that cannot be measured has none.
  Goal get effectiveGoal {
    if (!primaryFieldType.isMeasurable) return const Goal.none();
    if (primaryFieldType == FieldType.yesNo) return const Goal.atLeast(1);
    return goal;
  }

  /// Whether days are scored at all.
  bool get hasGoal => effectiveGoal.isSet;

  /// The schedule that scoring uses: no schedule means every day.
  Schedule get effectiveSchedule => schedule ?? const Schedule.daily();

  /// The configuration as JSON.
  JsonMap toJson() => <String, Object?>{
    'primaryFieldId': primaryFieldId,
    'primaryFieldType': primaryFieldType.name,
    'goal': goal.toJson(),
    if (unit != null) 'unit': unit,
    if (schedule != null) 'schedule': schedule!.toJson(),
    'dayStartHour': dayStartHour,
  };

  @override
  bool operator ==(Object other) =>
      other is ScoringConfig &&
      other.primaryFieldId == primaryFieldId &&
      other.primaryFieldType == primaryFieldType &&
      other.goal == goal &&
      other.unit == unit &&
      other.schedule == schedule &&
      other.dayStartHour == dayStartHour;

  @override
  int get hashCode =>
      Object.hash(primaryFieldId, primaryFieldType, goal, unit, schedule, dayStartHour);
}

/// One step in a tracker's history: the rules from a date on, or a pause.
class ConfigRevision {
  /// The tracker is scored with [config] from [effectiveFrom] on.
  const ConfigRevision({required this.effectiveFrom, required ScoringConfig this.config});

  /// The tracker is not scored from [effectiveFrom] on, until the next
  /// revision. Archiving writes one of these, so the days a tracker spent
  /// archived never turn into missed days when it is brought back.
  const ConfigRevision.paused({required this.effectiveFrom}) : config = null;

  /// Reads a revision written by [toJson].
  factory ConfigRevision.fromJson(JsonReader json) {
    final config = json.optObject('config');
    final from = json.date('effectiveFrom');
    return config == null
        ? ConfigRevision.paused(effectiveFrom: from)
        : ConfigRevision(effectiveFrom: from, config: ScoringConfig.fromJson(config));
  }

  /// The first day this revision applies to.
  final LogicalDate effectiveFrom;

  /// The rules from that day on, or `null` while the tracker is paused.
  final ScoringConfig? config;

  /// Whether this revision pauses the tracker.
  bool get isPause => config == null;

  /// The revision as JSON.
  JsonMap toJson() => <String, Object?>{
    'effectiveFrom': effectiveFrom.toString(),
    'config': config?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is ConfigRevision && other.effectiveFrom == effectiveFrom && other.config == config;

  @override
  int get hashCode => Object.hash(effectiveFrom, config);
}
