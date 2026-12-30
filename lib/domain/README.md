# domain

Pure Dart, no Flutter imports: what the app's data means and how it is scored.

- `models/`: the immutable records, field types and values, goals and schedules.
- `scoring/`: daily totals, scores, adherence, streaks and rates.
- `screen_time/`: time in apps per day, and how a daily limit enters adherence.
- `timer/`: `TimerState`, the timer as stored timestamps, and `TimerSession`.
- `tasks/`, `agenda/`, `notes/`: tasks, appointments and notes.
- `recurrence/`: how tasks and appointments repeat.
- `reminders/`: when to remind of tasks and appointments.
- `quick_add/`: reads a typed line in Arabic or English.
- `export/`: the JSON export and import format, and CSV.
- `sync/`: which records sync, and which of two copies is the later one.
- `ids.dart`: `IdGenerator` and `UuidGenerator`.

`AppSettings` lives in `lib/core/settings`, because the core layer reads it.
