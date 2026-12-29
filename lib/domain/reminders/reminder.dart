import 'dart:convert';

import '../../core/time/logical_day.dart';
import '../agenda/occurrence.dart';
import '../tasks/tasks.dart';
import 'reminder_times.dart';

/// What a reminder leads to.
sealed class ReminderSubject {
  const ReminderSubject();

  /// Reads a subject written by [encode]; `null` when it cannot be read.
  static ReminderSubject? decode(String text) {
    try {
      return switch (jsonDecode(text)) {
        {'task': final String id} => TaskSubject(id),
        {'series': final String id, 'date': final String date} => AppointmentSubject(
          id,
          LogicalDate.parse(date),
        ),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  /// The subject as text, for the notification to carry.
  Map<String, Object?> encode();
}

/// The task with [id].
class TaskSubject extends ReminderSubject {
  /// Names the task.
  const TaskSubject(this.id);

  /// The id of the task.
  final String id;

  @override
  Map<String, Object?> encode() => <String, Object?>{'task': id};
}

/// The appointment that the series [seriesId] has on [date].
class AppointmentSubject extends ReminderSubject {
  /// Names the occurrence.
  const AppointmentSubject(this.seriesId, this.date);

  /// The id of the series.
  final String seriesId;

  /// The date the rule of the series gives it.
  final LogicalDate date;

  @override
  Map<String, Object?> encode() => <String, Object?>{'series': seriesId, 'date': '$date'};
}

/// One reminder to give, with everything its text is made of.
class Reminder {
  /// Creates a reminder.
  const Reminder({
    required this.key,
    required this.subject,
    required this.title,
    required this.at,
    required this.day,
    required this.minute,
    this.place = '',
    this.isDeadline = false,
  });

  /// The reminder [due] of an appointment.
  factory Reminder.ofAppointment(DueReminder due) {
    final occurrence = due.occurrence;
    final start = occurrence.start;
    return Reminder(
      key: due.key,
      subject: AppointmentSubject(occurrence.series.id, occurrence.date),
      title: occurrence.details.title,
      place: occurrence.details.place,
      at: due.at,
      day: occurrence.details.time.firstDate,
      minute: occurrence.isAllDay ? null : start.hour * 60 + start.minute,
    );
  }

  /// A stable name, the same for the same reminder of the same thing.
  final String key;

  /// What it leads to.
  final ReminderSubject subject;

  /// The title of the task or appointment.
  final String title;

  /// Where the appointment is; empty when there is none.
  final String place;

  /// When to give it.
  final DateTime at;

  /// The calendar day of what it reminds of.
  final LogicalDate day;

  /// The time of day of what it reminds of, in minutes from midnight, or
  /// `null` when it has none.
  final int? minute;

  /// Whether [day] is the deadline of a task.
  final bool isDeadline;
}

/// The reminders of tasks.
extension TaskReminders on Task {
  /// What the reminders of the task count back from: the day the user means to
  /// work on it, or the deadline without one.
  TaskDate? get remindedDate => workDate ?? deadline;

  /// The reminders to give after [now], under the logical-day [rule]. A task
  /// that is done or deleted has none.
  Iterable<Reminder> remindersAfter(DateTime now, LogicalDay rule) sync* {
    final date = remindedDate;
    if (date == null || !isOpen) return;
    final start = date.hasTime ? date.startIn(rule) : null;
    final day = start == null ? date.date : LogicalDate(start.year, start.month, start.day);
    for (final before in reminders) {
      final at = ReminderTimes.instant(day, date.minutes ?? ReminderTimes.wholeDayMinute, before);
      if (!at.isAfter(now)) continue;
      yield Reminder(
        key: '$id#$before',
        subject: TaskSubject(id),
        title: title,
        at: at,
        day: day,
        minute: date.minutes,
        isDeadline: workDate == null,
      );
    }
  }
}
