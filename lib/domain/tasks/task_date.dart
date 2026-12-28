import '../../core/time/logical_day.dart';
import '../models/json.dart';

/// A day, optionally with a time of day: when a task will be worked on, or
/// when it must be done.
///
/// [date] is a **logical** day. A time before the day start hour belongs to
/// the night that ends that day: with the default start of 5, `02:00` on
/// Thursday is the night between Thursday and Friday. Use
/// [TaskDate.fromInstant] and [startIn] to go between instants and task
/// dates without having to think about it.
class TaskDate {
  /// Creates a task date. [minutes] counts from midnight, 0 to 1439.
  const TaskDate(this.date, {this.minutes})
    : assert(minutes == null || (minutes >= 0 && minutes < minutesPerDay));

  /// The task date, with its time, that names [instant] under [rule].
  factory TaskDate.fromInstant(DateTime instant, LogicalDay rule) {
    final local = instant.toLocal();
    return TaskDate(rule.dateOf(instant), minutes: local.hour * 60 + local.minute);
  }

  /// Reads a date written by [toJson].
  factory TaskDate.read(JsonReader json) {
    final minutes = json.optInteger('minutes');
    if (minutes != null && (minutes < 0 || minutes >= minutesPerDay)) {
      throw ModelFormatException('${json.path}.minutes', 'expected 0 to 1439');
    }
    return TaskDate(json.date('date'), minutes: minutes);
  }

  /// Minutes in a day.
  static const int minutesPerDay = 24 * 60;

  /// The logical day.
  final LogicalDate date;

  /// The time of day in minutes from midnight, or `null` for "that day".
  final int? minutes;

  /// Whether a time of day is set.
  bool get hasTime => minutes != null;

  /// The same time of day on another [day].
  TaskDate onDay(LogicalDate day) => TaskDate(day, minutes: minutes);

  /// The first instant this date covers: its time, or the start of its day.
  DateTime startIn(LogicalDay rule) {
    final time = minutes;
    if (time == null) return rule.startOf(date);
    final calendar = time < rule.startHour * 60 ? date.next : date;
    return DateTime(calendar.year, calendar.month, calendar.day, time ~/ 60, time % 60);
  }

  /// The instant this date is over: its time, or the end of its day. This is
  /// when a deadline passes.
  DateTime endIn(LogicalDay rule) => minutes == null ? rule.endOf(date) : startIn(rule);

  /// The date as JSON.
  JsonMap toJson() => <String, Object?>{
    'date': date.toString(),
    if (minutes != null) 'minutes': minutes,
  };

  @override
  bool operator ==(Object other) =>
      other is TaskDate && other.date == date && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(date, minutes);

  @override
  String toString() => 'TaskDate(${toJson()})';
}
