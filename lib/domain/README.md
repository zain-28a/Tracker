# domain

Pure Dart, no Flutter imports: what the app's data means and how it is scored.

- `models/`: the immutable records, field types and values, goals and schedules.
- `scoring/`: daily totals, scores, adherence, streaks and rates.
- `timer/`: `TimerState`, the timer as stored timestamps, and `TimerSession`.
- `export/`: the JSON export and import format, and CSV.
- `ids.dart`: `IdGenerator` and `UuidGenerator`.

`AppSettings` lives in `lib/core/settings`, because the core layer reads it.
