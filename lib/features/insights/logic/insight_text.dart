import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/insights/insights.dart';
import '../../../domain/models/models.dart';
import '../../analytics/logic/analytics_text.dart';

/// Puts the insights into words.
class InsightText {
  /// The words of the language at [context].
  InsightText.of(BuildContext context) : l10n = context.l10n, dates = AnalyticsText.of(context);

  /// The strings.
  final AppLocalizations l10n;

  /// Dates, clock times and amounts.
  final AnalyticsText dates;

  /// `78%`, kept left to right.
  String percent(double value) =>
      AppFormat.ltr(l10n.analyticsPercentValue(AppFormat.percent(value)));

  /// A total of [history]'s tracker: hours, its own unit, days done, a mean
  /// rating or a clock time.
  String amount(TrackerHistory history, double value, LogicalDay rule) => switch (history.measure) {
    MeasureKind.done => days(value.round()),
    MeasureKind.rating => AppFormat.number(value, maxDecimals: 1),
    MeasureKind.clock => dates.clock(value + rule.startHour * 60),
    _ when history.type?.isTimed ?? false => dates.duration(value),
    _ => dates.amount(
      value.abs() >= 100 ? value.roundToDouble() : (value * 10).round() / 10,
      history.tracker.primaryField?.unit,
    ),
  };

  /// What a tracker comes to on a set of days: like [amount], but a share for
  /// something that is done or not.
  String typical(TrackerHistory history, double value, LogicalDay rule) =>
      history.measure == MeasureKind.done
      ? l10n.insightsShareOfDays(percent(value))
      : amount(history, value, rule);

  /// `5 days`.
  String days(int count) => l10n.insightsDays(count);

  /// Monday, in full, for 1.
  String weekday(int weekday) => dates.weekdayName(weekday);

  /// `6 PM – 9 PM`.
  String hours(HourWindow window) => l10n.analyticsDateRange(hour(window.from), hour(window.to));

  /// `6 PM`.
  String hour(int hour) => dates.hour(hour);

  /// The first and last day of [span].
  String span(DateSpan span, LogicalDate today) => dates.span(span.first, span.last, today);

  /// The word for how close a relation is.
  String strength(RelationStrength strength) => switch (strength) {
    RelationStrength.slight => l10n.insightsSlight,
    RelationStrength.clear => l10n.insightsClear,
    RelationStrength.strong => l10n.insightsStrong,
  };

  /// Which way the weeks are heading.
  String direction(TrendDirection? direction) => switch (direction) {
    TrendDirection.up => l10n.insightsRising,
    TrendDirection.down => l10n.insightsFalling,
    TrendDirection.steady => l10n.insightsSteady,
    null => l10n.insightsLater,
  };
}
