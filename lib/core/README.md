# core

What every other layer builds on. No feature code here.

- `theme/`: colour, type, radius and spacing tokens, and the dark `ThemeData`.
- `motion/`: springs, durations, curves, `MotionPolicy`, `SpringController`, `Pressable`.
- `feedback/`: the `FeedbackService` contract, its token vocabulary and the platform haptics.
- `time/`: the injectable `Clock` and the logical day.
- `settings/`: `AppSettings` and `SettingsController`.
- `l10n/`: the shared strings and `context.l10n`.
- `direction.dart`: `GeometryLtr`, `ReadingDirection`, `dirSign`, and `AppFormat` (numbers,
  durations and clock times with Western digits in both languages).
