# reports

Written reports about a finished week or month. Pure Dart. Usage and rules: `docs/contracts-insights.md`.

- `reports.dart`: exports the rest.
- `report_facts.dart`: `ReportFacts.gather`, everything true and worth saying about the period.
- `fact.dart`: `FactKind`, what can be said and which values it has; `Fact` with the records behind it.
- `report_plan.dart`: `ReportPlanner` picks and orders facts and phrases; `ReportPlan` is stored and
  written out as `ReportText`; `ReportMemory` keeps neighbours from sounding alike.
- `phrases_en.dart`, `phrases_ar.dart`: the sentences, headlines and linking words, written for each
  language on its own.
- `language.dart`: numbers with their nouns, dates, lengths of time and names in each language.
- `written_report.dart`: a report as it is stored.
- `week_review.dart`: what the user wrote and decided about a week.
- `stable_hash.dart`: the same choice for the same data on every platform.
