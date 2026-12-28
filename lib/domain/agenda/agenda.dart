import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../models/stored_record.dart';
import 'appointment.dart';
import 'appointment_time.dart';
import 'occurrence.dart';

/// The stored appointments at one moment: every live series and exception.
class AgendaSnapshot {
  /// Creates a snapshot.
  const AgendaSnapshot({
    this.series = const <AppointmentSeries>[],
    this.exceptions = const <AppointmentException>[],
  });

  /// The series.
  final List<AppointmentSeries> series;

  /// The exceptions, of any series.
  final List<AppointmentException> exceptions;

  @override
  bool operator ==(Object other) =>
      other is AgendaSnapshot &&
      sameItems(other.series, series) &&
      sameItems(other.exceptions, exceptions);

  @override
  int get hashCode => Object.hash(Object.hashAll(series), Object.hashAll(exceptions));
}

/// Works out what is on the calendar: turns series and exceptions into
/// occurrences, and occurrences into reminders.
///
/// Build one from the current [AgendaSnapshot] and ask it for any range; the
/// cost depends on the range, not on how long ago a series began.
class Agenda {
  /// Creates the agenda. [allDayReminderMinute] is the time of day, in
  /// minutes after midnight, that reminders of whole-day appointments count
  /// back from: 09:00, so that "on the day" does not ring at night.
  Agenda(
    AgendaSnapshot snapshot, {
    this.logicalDay = const LogicalDay(),
    this.allDayReminderMinute = 9 * 60,
  }) : _series = <AppointmentSeries>[
         for (final series in snapshot.series)
           if (!series.isDeleted) series,
       ],
       _exceptions = exceptionsBySeries(snapshot.exceptions);

  final List<AppointmentSeries> _series;
  final Map<String, Map<LogicalDate, AppointmentException>> _exceptions;

  /// The rule for where a day starts. Whole-day appointments cover logical
  /// days, and [onDays] speaks of them.
  final LogicalDay logicalDay;

  /// Where reminders of whole-day appointments count back from.
  final int allDayReminderMinute;

  /// The live [exceptions] by series and date. If two devices each made one
  /// for the same date, the newer counts.
  static Map<String, Map<LogicalDate, AppointmentException>> exceptionsBySeries(
    Iterable<AppointmentException> exceptions,
  ) {
    final result = <String, Map<LogicalDate, AppointmentException>>{};
    for (final exception in exceptions) {
      if (exception.isDeleted) continue;
      final dates = result.putIfAbsent(
        exception.seriesId,
        () => <LogicalDate, AppointmentException>{},
      );
      final other = dates[exception.date];
      if (other == null || _isNewer(exception, other)) dates[exception.date] = exception;
    }
    return result;
  }

  static bool _isNewer(AppointmentException a, AppointmentException b) {
    final byTime = a.updatedAt.compareTo(b.updatedAt);
    return byTime != 0 ? byTime > 0 : a.id.compareTo(b.id) > 0;
  }

  /// Everything that touches the time from [from] to [to] (exclusive), in
  /// calendar order. An appointment that began earlier and is still going on
  /// is included.
  List<AppointmentOccurrence> between(DateTime from, DateTime to) =>
      <AppointmentOccurrence>[for (final series in _series) ..._expand(series, from, to)]
        ..sort(AppointmentOccurrence.compare);

  /// Everything that touches the logical days from [first] to [last], both
  /// included.
  List<AppointmentOccurrence> onDays(LogicalDate first, LogicalDate last) =>
      between(logicalDay.startOf(first), logicalDay.endOf(last));

  /// Everything that touches the logical day [date].
  List<AppointmentOccurrence> onDay(LogicalDate date) => onDays(date, date);

  /// The occurrence the rule of [seriesId] puts on [date], wherever it was
  /// moved to; `null` when there is none or it is cancelled.
  AppointmentOccurrence? occurrence(String seriesId, LogicalDate date) {
    for (final series in _series) {
      if (series.id != seriesId || !series.dates.includes(date)) continue;
      final exception = _exceptions[seriesId]?[date];
      return exception != null && exception.isCancelled ? null : _build(series, date, exception);
    }
    return null;
  }

  /// The reminders to give from [from] to [to] (exclusive), in order.
  ///
  /// A reminder of whole days counts them on the calendar: "one day before"
  /// is the same time the day before, also across a clock change.
  List<DueReminder> remindersBetween(DateTime from, DateTime to) {
    final due = <DueReminder>[];
    for (final series in _series) {
      final changes = _exceptions[series.id]?.values ?? const <AppointmentException>[];
      var longest = -1;
      for (final minutes in <int>[
        ...series.details.reminders,
        for (final exception in changes) ...?exception.change?.reminders,
      ]) {
        if (minutes > longest) longest = minutes;
      }
      if (longest < 0) continue;
      // Two days of slack cover clock changes and the all-day anchor.
      final until = to.add(Duration(days: 2, minutes: longest));
      for (final occurrence in _expand(series, from, until)) {
        for (final minutes in occurrence.details.reminders) {
          final at = _reminderInstant(occurrence, minutes);
          if (at.isBefore(from) || !at.isBefore(to)) continue;
          due.add(DueReminder(occurrence: occurrence, minutesBefore: minutes, at: at));
        }
      }
    }
    return due..sort((a, b) {
      final byTime = a.at.compareTo(b.at);
      return byTime != 0 ? byTime : a.key.compareTo(b.key);
    });
  }

  DateTime _reminderInstant(AppointmentOccurrence occurrence, int minutesBefore) {
    final (LogicalDate date, int minute) = switch (occurrence.details.time) {
      TimedSpan(:final start) => (start.date, start.minute),
      AllDaySpan(:final firstDate) => (firstDate, allDayReminderMinute),
    };
    final days = minutesBefore ~/ Duration.minutesPerDay;
    final rest = Duration(minutes: minutesBefore % Duration.minutesPerDay);
    return DateTime(
      date.year,
      date.month,
      date.day - days,
      minute ~/ 60,
      minute % 60,
    ).subtract(rest);
  }

  Iterable<AppointmentOccurrence> _expand(
    AppointmentSeries series,
    DateTime from,
    DateTime to,
  ) sync* {
    final exceptions = _exceptions[series.id] ?? const <LogicalDate, AppointmentException>{};
    // One date of margin on each side: a logical day runs into the next date.
    final first = _calendarDate(from).addDays(-series.details.time.spanDays - 1);
    final last = _calendarDate(to).next;
    for (final date in series.dates.between(first, last)) {
      final exception = exceptions[date];
      if (exception != null && (exception.isCancelled || exception.change!.time != null)) continue;
      final occurrence = _build(series, date, exception);
      if (occurrence.overlaps(from, to)) yield occurrence;
    }
    // Moved occurrences can come from any date, so they are looked at apart.
    for (final exception in exceptions.values) {
      if (exception.change?.time == null || !series.dates.includes(exception.date)) continue;
      final occurrence = _build(series, exception.date, exception);
      if (occurrence.overlaps(from, to)) yield occurrence;
    }
  }

  AppointmentOccurrence _build(
    AppointmentSeries series,
    LogicalDate date,
    AppointmentException? exception,
  ) {
    final base = series.detailsOn(date);
    final details = exception?.change?.applyTo(base) ?? base;
    return AppointmentOccurrence(
      series: series,
      date: date,
      details: details,
      start: details.time.startInstant(logicalDay),
      end: details.time.endInstant(logicalDay),
      exception: exception,
    );
  }

  static LogicalDate _calendarDate(DateTime instant) {
    final local = instant.toLocal();
    return LogicalDate(local.year, local.month, local.day);
  }
}
