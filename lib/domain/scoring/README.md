# domain/scoring

Import `scoring.dart` for all of them.

- `daily_total.dart`: `dailyTotal`, how a day's values combine per field type.
- `goal_score.dart`: `goalScore` and `configScore`, the formulas.
- `tracker_scorer.dart`: `TrackerScorer`, one tracker's days, streak and rate. Its doc comment
  holds the rules, including the one for "N times per week".
- `day_result.dart`: the result types.
- `adherence.dart`: `Adherence`, across trackers, for a day, a period and by category.
