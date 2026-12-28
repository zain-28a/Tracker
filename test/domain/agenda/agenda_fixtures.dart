// Builders for appointment tests.

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';

/// The instant fixtures are created at.
final DateTime created = DateTime.utc(2026, 1, 1, 12);

/// The instant fixtures are edited at.
final DateTime edited = DateTime.utc(2026, 1, 2, 12);

/// A date in 2026.
LogicalDate d(int month, int day) => LogicalDate(2026, month, day);

/// [date] from [hour] for [minutes] minutes.
TimedSpan at(LogicalDate date, int hour, [int minutes = 60]) =>
    TimedSpan.lasting(WallDateTime.at(date, hour), minutes);

/// Details with only a title and a time that matter.
AppointmentDetails detailsAt(
  AppointmentTime time, {
  String title = 'Lecture',
  List<int> reminders = const <int>[],
}) => AppointmentDetails(title: title, time: time, color: 0xFF7C9EFF, reminders: reminders);

/// A series `s`.
AppointmentSeries seriesAt(
  AppointmentTime time, {
  String id = 's',
  Recurrence? recurrence,
  List<int> reminders = const <int>[],
}) => AppointmentSeries(
  id: id,
  details: detailsAt(time, reminders: reminders),
  recurrence: recurrence,
  createdAt: created,
  updatedAt: created,
);

/// An exception of the series `s` on [date]; cancelled without a [change].
AppointmentException exceptionOn(
  LogicalDate date, {
  String id = 'x',
  AppointmentChange? change,
  DateTime? updatedAt,
}) => AppointmentException(
  id: id,
  seriesId: 's',
  date: date,
  change: change,
  createdAt: created,
  updatedAt: updatedAt ?? created,
);

/// Every week on [weekdays].
Recurrence weekly(Set<int> weekdays, {int interval = 1, int? count, LogicalDate? until}) =>
    Recurrence(
      unit: RecurrenceUnit.week,
      interval: interval,
      weekdays: weekdays,
      count: count,
      until: until,
    );
