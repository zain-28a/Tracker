import 'package:flutter/widgets.dart';

import '../../core/time/logical_day.dart';
import '../../domain/insights/date_span.dart';
import '../../domain/reports/reports.dart';
import '../analytics/logic/analytics_text.dart';

/// The language reports are written in at [context].
ReportLanguage reportLanguageOf(BuildContext context) =>
    ReportLanguage.of(Localizations.localeOf(context).languageCode);

/// The days of a report: "13–19 December", or "November 2026".
String reportDates(BuildContext context, ReportKind kind, LogicalDate first, LogicalDate today) {
  final span = ReportFacts.spanOf(kind, first);
  return AnalyticsText.of(context).span(span.first, span.last, today);
}

/// The days of a report are those of its [kind].
DateSpan reportSpan(ReportKind kind, LogicalDate date) => ReportFacts.spanOf(kind, date);
