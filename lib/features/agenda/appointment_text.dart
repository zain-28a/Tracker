import '../../domain/agenda/appointment_details.dart';
import '../../domain/agenda/appointment_time.dart';
import '../planning/planning_text.dart';

/// Writes when appointments are.
extension AppointmentText on PlanningText {
  /// "All day" or "2:00 PM – 3:00 PM", with the days when it ends on another
  /// one than it begins.
  String hours(AppointmentTime span) {
    switch (span) {
      case AllDaySpan():
        return span.spanDays == 0 ? l10n.agendaAllDay : l10n.agendaAllDayUntil(day(span.lastDate));
      case TimedSpan(:final start, :final end):
        if (span.minutes == 0) return time(start.minute);
        final last = span.spanDays == 0
            ? time(end.minute)
            : l10n.planningDayAndTime(day(end.date), time(end.minute));
        return '${time(start.minute)} – $last';
    }
  }

  /// [hours] with the day it begins on.
  String appointmentTime(AppointmentTime span) =>
      l10n.planningDayAndTime(day(span.firstDate), hours(span));

  /// What is wrong with an appointment, in words.
  String appointmentIssue(AppointmentIssue issue) => switch (issue) {
    AppointmentIssue.missingTitle => l10n.agendaTitleMissing,
    AppointmentIssue.endsBeforeStart => l10n.agendaEndsBeforeStart,
    AppointmentIssue.neverHappens => l10n.agendaNeverHappens,
    AppointmentIssue.invalidReminder => l10n.agendaSaveFailed,
  };
}
