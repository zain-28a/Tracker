import '../../core/time/logical_day.dart';
import '../models/json.dart';

/// Reminders are kept as whole minutes before what they remind of, so that
/// they move along with it.
abstract final class ReminderTimes {
  /// The time of day, in minutes after midnight, that the reminders of
  /// something without a time count back from: 09:00, so that "on the day" does
  /// not ring at night.
  static const int wholeDayMinute = 9 * 60;

  /// The choices for something with a time.
  static const List<int> timedChoices = <int>[0, 5, 10, 15, 30, 60, 120, _day];

  /// The choices for something that takes a whole day.
  static const List<int> wholeDayChoices = <int>[0, _day, 2 * _day, 7 * _day];

  static const int _day = Duration.minutesPerDay;

  /// Sorts [reminders], nearest first, and drops repeats.
  static List<int> normalise(Iterable<int> reminders) =>
      List<int>.unmodifiable(reminders.toSet().toList()..sort());

  /// Reads the `reminders` list of [json]; empty when there is none.
  static List<int> read(JsonReader json) => json.list('reminders', (value, path) {
    if (value is int) return value;
    throw ModelFormatException(path, 'expected a whole number');
  });

  /// [reminders] carried over to something that has lost its time: whole days
  /// before stay, anything shorter becomes "on the day".
  static List<int> forWholeDay(Iterable<int> reminders) =>
      normalise(<int>[for (final minutes in reminders) minutes % _day == 0 ? minutes : 0]);

  /// The moment [minutesBefore] the [minute] of the calendar [date].
  ///
  /// Whole days are counted on the calendar: "one day before" is the same time
  /// the day before, also across a clock change.
  static DateTime instant(LogicalDate date, int minute, int minutesBefore) => DateTime(
    date.year,
    date.month,
    date.day - minutesBefore ~/ _day,
    minute ~/ 60,
    minute % 60,
  ).subtract(Duration(minutes: minutesBefore % _day));
}
