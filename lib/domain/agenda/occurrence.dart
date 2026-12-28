import '../../core/time/logical_day.dart';
import 'appointment.dart';
import 'appointment_details.dart';

/// One appointment on the calendar: a date of a series with its exception,
/// if any, applied. Computed, never stored.
class AppointmentOccurrence {
  /// Creates an occurrence; [Agenda] does this.
  const AppointmentOccurrence({
    required this.series,
    required this.date,
    required this.details,
    required this.start,
    required this.end,
    this.exception,
  });

  /// The series it comes from.
  final AppointmentSeries series;

  /// The date the rule gives it. It names the occurrence; when the
  /// occurrence was moved, it differs from the date in [details].
  final LogicalDate date;

  /// What to show: the series' details with this occurrence's changes.
  final AppointmentDetails details;

  /// The moment it starts.
  final DateTime start;

  /// The moment it ends (exclusive); equal to [start] when it takes no time.
  final DateTime end;

  /// What sets it apart from the series, or `null`.
  final AppointmentException? exception;

  /// A stable name for the occurrence, for keys and notifications.
  String get key => '${series.id}@$date';

  /// Whether it belongs to a repeating series, so that an edit has to ask
  /// how far it goes.
  bool get repeats => series.repeats;

  /// Whether it takes whole days.
  bool get isAllDay => details.time.isAllDay;

  /// Whether it touches the time from [from] to [to] (exclusive).
  bool overlaps(DateTime from, DateTime to) =>
      start.isBefore(to) && (end.isAfter(from) || !start.isBefore(from));

  /// The first logical day it touches.
  LogicalDate firstDay(LogicalDay logicalDay) => logicalDay.dateOf(start);

  /// The last logical day it touches.
  LogicalDate lastDay(LogicalDay logicalDay) => end.isAfter(start)
      ? logicalDay.dateOf(end.subtract(const Duration(microseconds: 1)))
      : logicalDay.dateOf(start);

  /// Calendar order: by start, whole days first, then the longer first.
  static int compare(AppointmentOccurrence a, AppointmentOccurrence b) {
    final byStart = a.start.compareTo(b.start);
    if (byStart != 0) return byStart;
    if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
    final byEnd = b.end.compareTo(a.end);
    return byEnd != 0 ? byEnd : a.key.compareTo(b.key);
  }

  @override
  bool operator ==(Object other) =>
      other is AppointmentOccurrence &&
      other.series == series &&
      other.date == date &&
      other.details == details &&
      other.exception == exception &&
      other.start.isAtSameMomentAs(start) &&
      other.end.isAtSameMomentAs(end);

  @override
  int get hashCode => Object.hash(series, date, details, exception);

  @override
  String toString() => 'AppointmentOccurrence($key, "${details.title}", $start to $end)';
}

/// A reminder of one occurrence, and the moment to give it.
class DueReminder {
  /// Creates a reminder; [Agenda] does this.
  const DueReminder({required this.occurrence, required this.minutesBefore, required this.at});

  /// What it reminds of.
  final AppointmentOccurrence occurrence;

  /// How long before the start it was set for.
  final int minutesBefore;

  /// When to show it.
  final DateTime at;

  /// A stable name for the reminder, so a scheduler can compare what is
  /// scheduled with what should be.
  String get key => '${occurrence.key}#$minutesBefore';

  @override
  bool operator ==(Object other) =>
      other is DueReminder &&
      other.occurrence == occurrence &&
      other.minutesBefore == minutesBefore &&
      other.at.isAtSameMomentAs(at);

  @override
  int get hashCode => Object.hash(occurrence, minutesBefore);

  @override
  String toString() => 'DueReminder($key, $at)';
}
