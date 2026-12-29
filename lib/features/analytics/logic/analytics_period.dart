import '../../../core/time/logical_day.dart';

/// The lengths of time analytics can look at.
enum PeriodKind {
  /// One logical day.
  day,

  /// Seven days from [kWeekStart].
  week,

  /// A calendar month.
  month,

  /// A calendar year.
  year,
}

/// A day, week, month or year of logical dates.
class AnalyticsPeriod {
  const AnalyticsPeriod._(this.kind, this.first, this.last);

  /// The period of [kind] that holds [date].
  factory AnalyticsPeriod.containing(PeriodKind kind, LogicalDate date) {
    switch (kind) {
      case PeriodKind.day:
        return AnalyticsPeriod._(kind, date, date);
      case PeriodKind.week:
        final first = weekStartOf(date);
        return AnalyticsPeriod._(kind, first, first.addDays(6));
      case PeriodKind.month:
        return AnalyticsPeriod._(
          kind,
          LogicalDate(date.year, date.month, 1),
          LogicalDate(date.year, date.month + 1, 0),
        );
      case PeriodKind.year:
        return AnalyticsPeriod._(
          kind,
          LogicalDate(date.year, 1, 1),
          LogicalDate(date.year, 12, 31),
        );
    }
  }

  /// The first day of the week that holds [date].
  static LogicalDate weekStartOf(LogicalDate date) =>
      date.addDays(-((date.weekday - kWeekStart) % 7));

  /// How long the period is.
  final PeriodKind kind;

  /// Its first day.
  final LogicalDate first;

  /// Its last day, which may still lie ahead.
  final LogicalDate last;

  /// The period just before this one.
  AnalyticsPeriod get previous => AnalyticsPeriod.containing(kind, first.previous);

  /// The period just after this one.
  AnalyticsPeriod get next => AnalyticsPeriod.containing(kind, last.next);

  /// Whether [date] falls in the period.
  bool contains(LogicalDate date) => !date.isBefore(first) && !date.isAfter(last);

  /// The last day that can be scored: [last], or [today] while the period is
  /// still running.
  LogicalDate lastUpTo(LogicalDate today) => last.isAfter(today) ? today : last;

  /// The period to show when the length changes to [kind]: the one that holds
  /// today when this one does, otherwise the one that holds its last day.
  AnalyticsPeriod withKind(PeriodKind kind, LogicalDate today) =>
      AnalyticsPeriod.containing(kind, contains(today) ? today : last);

  @override
  bool operator ==(Object other) =>
      other is AnalyticsPeriod && other.kind == kind && other.first == first;

  @override
  int get hashCode => Object.hash(kind, first);
}
