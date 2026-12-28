import '../../core/time/logical_day.dart';
import 'json.dart';

/// The four kinds of schedule.
enum ScheduleType {
  /// Every day.
  daily,

  /// On chosen days of the week.
  weekdays,

  /// A number of times each week, on any days.
  timesPerWeek,

  /// Every N days, counted from an anchor date.
  everyNDays,
}

/// On which days a tracker is expected.
class Schedule {
  const Schedule._(this.type, {this.weekdays = const <int>{}, this.count = 1, this.anchor});

  /// Every day.
  const Schedule.daily() : this._(ScheduleType.daily);

  /// On the given [weekdays], numbered as in [DateTime]: Monday is 1,
  /// Sunday is 7.
  const Schedule.weekdays(Set<int> weekdays) : this._(ScheduleType.weekdays, weekdays: weekdays);

  /// [times] times each week (1 to 7), on whichever days the user picks.
  /// See `TrackerScorer` for how such a week is scored.
  const Schedule.timesPerWeek(int times) : this._(ScheduleType.timesPerWeek, count: times);

  /// Every [interval] days: on [anchor], then [interval] days later, and so
  /// on. Never before [anchor].
  const Schedule.everyNDays(int interval, {required LogicalDate anchor})
    : this._(ScheduleType.everyNDays, count: interval, anchor: anchor);

  /// Reads a schedule written by [toJson].
  factory Schedule.fromJson(JsonReader json) {
    final type = json.enumValue('type', ScheduleType.values);
    final schedule = switch (type) {
      ScheduleType.daily => const Schedule.daily(),
      ScheduleType.weekdays => Schedule.weekdays(
        json.list('weekdays', (value, path) {
          if (value is int) return value;
          throw ModelFormatException(path, 'expected a weekday number');
        }).toSet(),
      ),
      ScheduleType.timesPerWeek => Schedule.timesPerWeek(json.integer('count')),
      ScheduleType.everyNDays => Schedule.everyNDays(
        json.integer('count'),
        anchor: json.date('anchor'),
      ),
    };
    if (!schedule.isValid) throw ModelFormatException(json.path, 'schedule is out of range');
    return schedule;
  }

  /// The kind of schedule.
  final ScheduleType type;

  /// The chosen weekdays (1 = Monday to 7 = Sunday), for `weekdays`.
  final Set<int> weekdays;

  /// Times per week, or the interval in days, depending on [type].
  final int count;

  /// The first scheduled date of an `everyNDays` schedule.
  final LogicalDate? anchor;

  /// Whether the values make sense.
  bool get isValid => switch (type) {
    ScheduleType.daily => true,
    ScheduleType.weekdays =>
      weekdays.isNotEmpty && weekdays.every((d) => d >= DateTime.monday && d <= DateTime.sunday),
    ScheduleType.timesPerWeek => count >= 1 && count <= 7,
    ScheduleType.everyNDays => count >= 1 && anchor != null,
  };

  /// Whether the schedule fixes its days in advance. `timesPerWeek` does
  /// not: the user chooses the days as the week goes.
  bool get hasFixedDays => type != ScheduleType.timesPerWeek;

  /// Whether [day] is a scheduled day. Only for schedules with fixed days;
  /// for `timesPerWeek` it answers `true` (any day may be used) and the
  /// scorer decides which days count.
  bool includes(LogicalDate day) => switch (type) {
    ScheduleType.daily || ScheduleType.timesPerWeek => true,
    ScheduleType.weekdays => weekdays.contains(day.weekday),
    ScheduleType.everyNDays => !day.isBefore(anchor!) && day.differenceInDays(anchor!) % count == 0,
  };

  /// The schedule as JSON.
  JsonMap toJson() => <String, Object?>{
    'type': type.name,
    if (type == ScheduleType.weekdays) 'weekdays': weekdays.toList()..sort(),
    if (type == ScheduleType.timesPerWeek || type == ScheduleType.everyNDays) 'count': count,
    if (anchor != null) 'anchor': anchor.toString(),
  };

  @override
  bool operator ==(Object other) =>
      other is Schedule &&
      other.type == type &&
      other.count == count &&
      other.anchor == anchor &&
      other.weekdays.length == weekdays.length &&
      other.weekdays.containsAll(weekdays);

  @override
  int get hashCode => Object.hash(type, count, anchor, Object.hashAllUnordered(weekdays));

  @override
  String toString() => 'Schedule(${toJson()})';
}
