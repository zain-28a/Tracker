# analytics

How the user is doing, read from the domain's scoring. Nothing is scored here.

- `analytics_screen.dart`: period, overall adherence, one sentence, categories and trackers.
- `tracker_detail_screen.dart`: one tracker's figure, chart, small figures, year and entries.
- `logic/`: periods, the two controllers, and the reports they work out.
  - `analytics_period.dart`, `period_controller.dart`: day, week, month, year and moving between them.
  - `analytics_report.dart`, `analytics_controller.dart`: the overall screen.
    A single day is a line over its hours (`domain/scoring/day_curve.dart`, `widgets/day_curve_chart.dart`).
  - `tracker_report.dart`, `tracker_detail_controller.dart`: the detail screen.
  - `summary.dart`: which fact is worth a sentence.
  - `time_stats.dart`: averages of clock times.
  - `analytics_text.dart`: dates, values and sentences in words.
- `widgets/`: the period bar, tiles, figures, lists, and `chart_pick.dart`, which tells looking at
  a chart from choosing a mark on it.
- `l10n/`: strings, keys prefixed `analytics`.
