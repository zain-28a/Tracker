import '../../core/time/logical_day.dart';
import '../models/json.dart';
import 'wall_date_time.dart';

/// When an appointment is: a [TimedSpan] or an [AllDaySpan]. Either may cover
/// several days.
sealed class AppointmentTime {
  const AppointmentTime();

  /// Reads a time written by [toJson].
  factory AppointmentTime.read(JsonReader json) {
    WallDateTime wall(String key) {
      try {
        return WallDateTime.parse(json.string(key));
      } on ModelFormatException {
        rethrow;
      } on FormatException {
        throw ModelFormatException('${json.path}.$key', 'expected yyyy-MM-ddTHH:mm');
      }
    }

    return switch (json.string('type')) {
      'timed' => TimedSpan(wall('start'), wall('end')),
      'allDay' => AllDaySpan(json.date('first'), json.date('last')),
      final type => throw ModelFormatException('${json.path}.type', 'unknown value "$type"'),
    };
  }

  /// The calendar date it starts on.
  LogicalDate get firstDate;

  /// The calendar date it ends on: the date of the end time, or the last
  /// whole day.
  LogicalDate get lastDate;

  /// Whether it takes whole days.
  bool get isAllDay;

  /// Whether the end is not before the start. An appointment may last no
  /// time at all.
  bool get isValid;

  /// How many dates the end lies after the start: 0 within one date.
  int get spanDays => lastDate.differenceInDays(firstDate);

  /// The same span moved, whole, to start on [date].
  AppointmentTime startingOn(LogicalDate date);

  /// The moment it starts. All-day spans start with the logical day.
  DateTime startInstant(LogicalDay logicalDay);

  /// The moment it ends (exclusive).
  DateTime endInstant(LogicalDay logicalDay);

  /// The time as JSON.
  JsonMap toJson();
}

/// From one wall-clock time to another.
class TimedSpan extends AppointmentTime {
  /// Creates the span.
  const TimedSpan(this.start, this.end);

  /// Creates a span of [minutes] on the wall clock.
  factory TimedSpan.lasting(WallDateTime start, int minutes) {
    final total = start.minute + minutes;
    return TimedSpan(
      start,
      WallDateTime(
        start.date.addDays(total ~/ WallDateTime.minutesPerDay),
        total % WallDateTime.minutesPerDay,
      ),
    );
  }

  /// When it starts.
  final WallDateTime start;

  /// When it ends.
  final WallDateTime end;

  /// How long it lasts on the wall clock, in minutes.
  int get minutes => end.minutesSince(start);

  @override
  LogicalDate get firstDate => start.date;

  @override
  LogicalDate get lastDate => end.date;

  @override
  bool get isAllDay => false;

  @override
  bool get isValid => minutes >= 0;

  @override
  TimedSpan startingOn(LogicalDate date) {
    final days = date.differenceInDays(start.date);
    return days == 0 ? this : TimedSpan(start.addDays(days), end.addDays(days));
  }

  @override
  DateTime startInstant(LogicalDay logicalDay) => start.toInstant();

  @override
  DateTime endInstant(LogicalDay logicalDay) {
    final from = start.toInstant();
    final to = end.toInstant();
    // A clock change can put the two wall times in the wrong order (02:30 to
    // 03:15 on the night 02:00 becomes 03:00); keep the length then.
    if (minutes > 0 && !to.isAfter(from)) return from.add(Duration(minutes: minutes));
    return to;
  }

  @override
  JsonMap toJson() => <String, Object?>{
    'type': 'timed',
    'start': start.toString(),
    'end': end.toString(),
  };

  @override
  bool operator ==(Object other) => other is TimedSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TimedSpan($start, $end)';
}

/// One or more whole days.
class AllDaySpan extends AppointmentTime {
  /// Creates the span from [firstDate] to [lastDate], both included.
  const AllDaySpan(this.firstDate, this.lastDate);

  /// Creates a span of the one day [date].
  const AllDaySpan.on(LogicalDate date) : this(date, date);

  @override
  final LogicalDate firstDate;

  @override
  final LogicalDate lastDate;

  @override
  bool get isAllDay => true;

  @override
  bool get isValid => !lastDate.isBefore(firstDate);

  @override
  AllDaySpan startingOn(LogicalDate date) =>
      date == firstDate ? this : AllDaySpan(date, date.addDays(spanDays));

  @override
  DateTime startInstant(LogicalDay logicalDay) => logicalDay.startOf(firstDate);

  @override
  DateTime endInstant(LogicalDay logicalDay) => logicalDay.endOf(lastDate);

  @override
  JsonMap toJson() => <String, Object?>{
    'type': 'allDay',
    'first': firstDate.toString(),
    'last': lastDate.toString(),
  };

  @override
  bool operator ==(Object other) =>
      other is AllDaySpan && other.firstDate == firstDate && other.lastDate == lastDate;

  @override
  int get hashCode => Object.hash(firstDate, lastDate);

  @override
  String toString() => 'AllDaySpan($firstDate, $lastDate)';
}
