import 'clock.dart';

/// The first day of the week everywhere in the app.
const int kWeekStart = DateTime.sunday;

/// A calendar date with no time and no zone: the name of one logical day.
///
/// Arithmetic is done on the calendar, so adding a day is always the next
/// date, however long that day lasted on the clock.
class LogicalDate implements Comparable<LogicalDate> {
  /// Creates a date. Out-of-range parts roll over as in [DateTime].
  factory LogicalDate(int year, int month, int day) =>
      LogicalDate._(DateTime.utc(year, month, day));

  const LogicalDate._(this._utc);

  /// Parses `yyyy-MM-dd`, the form [toString] writes.
  factory LogicalDate.parse(String text) {
    final parts = text.split('-');
    if (parts.length != 3) throw FormatException('Not a date', text);
    final numbers = parts.map(int.tryParse).toList();
    if (numbers.any((n) => n == null)) throw FormatException('Not a date', text);
    final date = LogicalDate(numbers[0]!, numbers[1]!, numbers[2]!);
    if (date.month != numbers[1] || date.day != numbers[2]) {
      throw FormatException('Not a date', text);
    }
    return date;
  }

  /// Midnight UTC of the date: a carrier for calendar maths, not an instant.
  final DateTime _utc;

  /// The year.
  int get year => _utc.year;

  /// The month, 1 to 12.
  int get month => _utc.month;

  /// The day of the month, from 1.
  int get day => _utc.day;

  /// The day of the week, [DateTime.monday] (1) to [DateTime.sunday] (7).
  int get weekday => _utc.weekday;

  /// The date [days] later, or earlier when negative.
  LogicalDate addDays(int days) => LogicalDate(year, month, day + days);

  /// The next date.
  LogicalDate get next => addDays(1);

  /// The previous date.
  LogicalDate get previous => addDays(-1);

  /// Whole days from [other] to this date; negative when this is earlier.
  int differenceInDays(LogicalDate other) => _utc.difference(other._utc).inDays;

  /// Whether this date is before [other].
  bool isBefore(LogicalDate other) => _utc.isBefore(other._utc);

  /// Whether this date is after [other].
  bool isAfter(LogicalDate other) => _utc.isAfter(other._utc);

  /// A sortable integer, `yyyymmdd`. Useful as a database key.
  int get key => year * 10000 + month * 100 + day;

  @override
  int compareTo(LogicalDate other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) => other is LogicalDate && other._utc == _utc;

  @override
  int get hashCode => _utc.hashCode;

  /// The ISO form, `yyyy-MM-dd`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// The rule that maps instants to logical days.
///
/// A logical day runs from [startHour] local time to the same hour on the
/// next calendar date, and is named after the date it starts on. With the
/// default of 5, an entry at 02:00 on the 12th belongs to the 11th.
///
/// On a daylight-saving change a logical day lasts 23 or 25 hours; it still
/// starts at [startHour] on the wall clock. If [startHour] itself does not
/// exist that night, the day starts at the first instant after the gap.
class LogicalDay {
  /// Creates the rule. [startHour] is 0 to 23.
  const LogicalDay({this.startHour = defaultStartHour}) : assert(startHour >= 0 && startHour < 24);

  /// The owner's default: the day ends at 5 in the morning.
  static const int defaultStartHour = 5;

  /// The local hour at which a logical day starts.
  final int startHour;

  /// The logical date [instant] belongs to.
  LogicalDate dateOf(DateTime instant) {
    final local = instant.toLocal();
    var date = LogicalDate(local.year, local.month, local.day);
    if (local.hour < startHour) date = date.previous;
    // Around a clock change the wall-clock hour alone can be off by one day
    // (a repeated or a missing start hour); settle it against real instants.
    if (instant.isBefore(startOf(date))) return date.previous;
    if (!instant.isBefore(endOf(date))) return date.next;
    return date;
  }

  /// The first instant of [date], in local time.
  DateTime startOf(LogicalDate date) => DateTime(date.year, date.month, date.day, startHour);

  /// The first instant after [date]: the start of the next day. A day
  /// contains `start <= t < end`.
  DateTime endOf(LogicalDate date) => startOf(date.next);

  /// How long [date] lasts: 24 hours, or 23 or 25 across a clock change.
  Duration lengthOf(LogicalDate date) => endOf(date).difference(startOf(date));

  /// Whether [instant] falls in [date].
  bool contains(LogicalDate date, DateTime instant) =>
      !instant.isBefore(startOf(date)) && instant.isBefore(endOf(date));

  /// The logical date of the present moment.
  LogicalDate today(Clock clock) => dateOf(clock.now());

  /// How far through [date] the [instant] is, 0 at its start to 1 at its
  /// end, clamped. This places the "now" bead on the day strip.
  double fractionOf(LogicalDate date, DateTime instant) {
    final start = startOf(date);
    final length = endOf(date).difference(start).inMicroseconds;
    final elapsed = instant.difference(start).inMicroseconds;
    return (elapsed / length).clamp(0.0, 1.0);
  }

  /// Every date from [first] to [last], both included, in order. Empty when
  /// [last] is before [first].
  Iterable<LogicalDate> range(LogicalDate first, LogicalDate last) sync* {
    for (var date = first; !date.isAfter(last); date = date.next) {
      yield date;
    }
  }

  /// The [count] dates that end with [last], oldest first: "the last 30 days".
  Iterable<LogicalDate> lastDays(LogicalDate last, int count) =>
      count <= 0 ? const <LogicalDate>[] : range(last.addDays(1 - count), last);

  @override
  bool operator ==(Object other) => other is LogicalDay && other.startHour == startHour;

  @override
  int get hashCode => startHour.hashCode;
}
