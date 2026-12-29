# Contracts: insights, reports and the weekly review

Paths are relative to `lib/`. The domain code is pure Dart and holds no screen text. Everything is
scored by the goal in force on its own day, in logical days (05:00) and Sunday weeks. A missing day
is missing, never zero, and each finding says nothing until it has enough data.

## Insights (`domain/insights/insights.dart`)

```dart
DateSpan(first, last)  DateSpan.day(d)  DateSpan.weekOf(d)  DateSpan.monthOf(d)
TrackerHistory.all(trackers, entries)            // each tracker with its entries and totals

PersonalRecords.of(history, today)               // bestDay, lowestDay, bestWeek, longestRun, longestSession
PersonalRecords.overall(histories, today)
RunHistory.of(scorer, today)                     // runs, misses, recovery
Trend.of(scorers, today, count: 12)              // whole weeks; direction from 6 weeks and 8 points
WeekdayProfile.ofAdherence(scorers, span)        // weakest and strongest day, or neither
HourProfile.of(histories, span, rule)            // the three hours that hold most entries
Relations.find(histories, today)                 // same day and next day, strongest first
PeriodComparison.of(histories, from:, to:, today:, tasks:)
TaskInsight.of(tasks, sessions, span, now:, rule:)   // null when the span has not begun
```

Thresholds are constants on each class. Relations need 21 paired days and a strength of 0.3 over at
most 180 days, are corrected for the number of pairs tested, and are never worded as cause.

## Reports (`domain/reports/reports.dart`)

A report is made in three steps, all on the device:

1. `ReportFacts.gather(kind:, span:, trackers:, entries:, tasks:, sessions:, rule:)` lists what is
   true of a week or a month. Nothing after the period is read. `null`: nothing to report.
2. `ReportPlanner.plan(facts, memory)` ranks the facts and picks structure, tone and phrases, the
   same way every time for the same data. `ReportMemory` holds the marks of neighbouring reports.
3. `plan.write(facts, language)` gives a `ReportText`; each `ReportSentence` keeps its `Fact`, so a
   screen can open the records behind it.

`phrases_en.dart` and `phrases_ar.dart` are written separately. `language.dart` does agreement and
numbers. A new `FactKind` needs phrases in both, and `test/domain/reports` checks every one of them
on thousands of made-up users. Changing the order of phrases changes what stored plans say, so add
new ones at the end.

## Data

- `AppServices.reports` (`data/reports/report_service.dart`): `open(kind, date)` writes a finished
  period's report once and keeps it; it is written again when the records behind it change.
  `writeAll(kind, isWanted:)`, `periods(kind, records)`, `watchAll()`.
- `AppServices.weekReviews` (`data/reports/week_review_service.dart`): one `WeekReview` a week, with
  `write`, `finish`, `dismiss`, `delete`, `restore` and `purgeDeletedBefore`. Reviews are in the
  backup file and in "recently deleted". Written reports are not in the backup: they are remade from
  the records.
- `TrackerService.setGoalFromTomorrow(id, goal)`: today keeps the goal it began with.

## Screens

- `features/insights/`: `InsightsSection` under Analytics, a section the user can move or hide
  (Reports, Trend, Rhythm, Records,
  Relations, Compare), `TasksAdherenceRow` at the end of the breakdown (decision 24),
  `openRecordsBehind(...)` for the records behind any figure or sentence.
- `features/reports/`: `ReportsArchiveScreen`, `ReportScreen` (copy text, save a picture),
  `WeekReviewScreen` (report, wins, tasks, goals, reflection, plan) and `WeekReviewTile`, which
  Today shows on the first day of a week until the review is finished or dismissed.

`test/features/reports/preview_app.dart` shows all of it in a browser over a made-up autumn.
