import '../../core/time/logical_day.dart';

/// A date and a time of day as a clock on the wall shows them, with no zone.
///
/// Appointments are kept in wall-clock time: nine o'clock stays nine o'clock
/// on both sides of a daylight-saving change, and in whichever zone the
/// device is. [toInstant] turns it into a moment, at the time it is needed.
class WallDateTime implements Comparable<WallDateTime> {
  /// Creates the time [minute] minutes after midnight (0 to 1439) on [date].
  const WallDateTime(this.date, this.minute) : assert(minute >= 0 && minute < minutesPerDay);

  /// Creates a time from an [hour] and [minute] on [date].
  WallDateTime.at(this.date, int hour, [int minute = 0])
    : assert(hour >= 0 && hour < 24 && minute >= 0 && minute < 60),
      minute = hour * 60 + minute;

  /// What a wall clock on this device shows at [instant], to the minute.
  factory WallDateTime.of(DateTime instant) {
    final local = instant.toLocal();
    return WallDateTime(
      LogicalDate(local.year, local.month, local.day),
      local.hour * 60 + local.minute,
    );
  }

  /// Parses `yyyy-MM-ddTHH:mm`, the form [toString] writes.
  factory WallDateTime.parse(String text) {
    final match = _pattern.firstMatch(text);
    final hour = int.parse(match?.group(2) ?? '99');
    final minute = int.parse(match?.group(3) ?? '99');
    if (match == null || hour > 23 || minute > 59) {
      throw FormatException('Not a wall-clock time', text);
    }
    return WallDateTime.at(LogicalDate.parse(match.group(1)!), hour, minute);
  }

  static final RegExp _pattern = RegExp(r'^(\d{4,}-\d\d-\d\d)T(\d\d):(\d\d)$');

  /// Minutes in a calendar day on the wall clock.
  static const int minutesPerDay = 24 * 60;

  /// The calendar date. This is the date on the clock, not the logical day:
  /// 02:00 on the 13th has the 13th here.
  final LogicalDate date;

  /// Minutes since midnight.
  final int minute;

  /// The hour, 0 to 23.
  int get hour => minute ~/ 60;

  /// The minute within the hour, 0 to 59.
  int get minuteOfHour => minute % 60;

  /// The moment this is on this device. A time that a clock change skips
  /// becomes the same distance after the gap (02:30 reads 03:30).
  DateTime toInstant() => DateTime(date.year, date.month, date.day, hour, minuteOfHour);

  /// The same time of day [days] later.
  WallDateTime addDays(int days) => WallDateTime(date.addDays(days), minute);

  /// Minutes on the wall clock from [other] to this, ignoring clock changes.
  int minutesSince(WallDateTime other) =>
      date.differenceInDays(other.date) * minutesPerDay + minute - other.minute;

  @override
  int compareTo(WallDateTime other) {
    final byDate = date.compareTo(other.date);
    return byDate != 0 ? byDate : minute.compareTo(other.minute);
  }

  @override
  bool operator ==(Object other) =>
      other is WallDateTime && other.date == date && other.minute == minute;

  @override
  int get hashCode => Object.hash(date, minute);

  /// The ISO form, `yyyy-MM-ddTHH:mm`.
  @override
  String toString() =>
      '${date}T${hour.toString().padLeft(2, '0')}:${minuteOfHour.toString().padLeft(2, '0')}';
}
