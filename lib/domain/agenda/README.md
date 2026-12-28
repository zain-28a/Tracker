# domain/agenda

Appointments: a series plus exceptions, worked out into occurrences on demand. Pure Dart. The
public API with examples is in `docs/contracts-agenda-notes.md`.

- `wall_date_time.dart`: `WallDateTime`, a date and time as a wall clock shows it, without a zone.
- `appointment_time.dart`: `AppointmentTime`, sealed: `TimedSpan` or `AllDaySpan`.
- `appointment_details.dart`: `AppointmentDetails` (what the user fills in), its `validate()`, and
  `AppointmentChange` (the values one occurrence sets for itself).
- `appointment.dart`: the two stored records, `AppointmentSeries` and `AppointmentException`.
- `series_dates.dart`: `SeriesDates`, the dates of a series, and how to split and move them.
- `occurrence.dart`: `AppointmentOccurrence` and `DueReminder`, computed and never stored.
- `agenda.dart`: `Agenda`, which answers "what is on, from here to there?" and "which reminders?".
- `series_editor.dart`: `SeriesEditor`, which turns "this one / this and following / all" into the
  records to store.
