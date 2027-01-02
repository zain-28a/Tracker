import '../../../domain/models/models.dart';
import '../../../domain/screen_time/screen_time.dart';
import '../../../domain/scoring/scoring.dart';
import '../../../domain/scoring/scoring.dart' as scoring show dayCurve;
import 'analytics_period.dart';

/// One point of the adherence chart: a day, or a week in the year view.
class AdherencePoint {
  /// Creates a point.
  const AdherencePoint({required this.first, required this.last, required this.value});

  /// The first day it covers.
  final LogicalDate first;

  /// The last day it covers; equal to [first] for a single day.
  final LogicalDate last;

  /// The adherence, 0 to 1, or `null` when nothing was scheduled or the day
  /// has not come yet.
  final double? value;
}

/// One tracker's line in the breakdown.
class TrackerSlice {
  /// Creates a slice.
  const TrackerSlice({
    required this.scorer,
    required this.adherence,
    required this.previousAdherence,
    required this.scheduledDays,
    required this.previousScheduledDays,
    required this.metDays,
    required this.entryCount,
  });

  /// The tracker's days, scored.
  final TrackerScorer scorer;

  /// Its adherence in the period, or `null` without a goal or a scheduled day.
  final double? adherence;

  /// The same for the period before.
  final double? previousAdherence;

  /// How many days of the period were scheduled.
  final int scheduledDays;

  /// How many days of the period before were scheduled.
  final int previousScheduledDays;

  /// How many scheduled days were fully met.
  final int metDays;

  /// How many entries the period holds.
  final int entryCount;

  /// The tracker.
  Tracker get tracker => scorer.tracker;
}

/// A category with its trackers.
class CategorySlice {
  /// Creates a slice.
  const CategorySlice({required this.category, required this.adherence, required this.trackers});

  /// The category, or `null` for the trackers without one.
  final Category? category;

  /// The adherence of its trackers together, or `null`.
  final double? adherence;

  /// Its trackers, in the user's order.
  final List<TrackerSlice> trackers;
}

/// Everything the analytics screen shows for one period. The numbers come
/// from the domain's `Adherence` and `TrackerScorer`; nothing is scored here.
class AnalyticsReport {
  const AnalyticsReport._({
    required this.period,
    required this.today,
    required this.adherence,
    required this.previousAdherence,
    required this.series,
    required this.dayCurve,
    required this.categories,
    required this.hasTrackers,
    required this.hasGoals,
  });

  /// Works out the report. [trackers] are all trackers that are not deleted;
  /// [entries] must cover [rangeFor].
  factory AnalyticsReport.build({
    required AnalyticsPeriod period,
    required LogicalDate today,
    required List<Tracker> trackers,
    required List<Category> categories,
    required List<Entry> entries,
    LogicalDay logicalDay = const LogicalDay(),
    DateTime? now,
    List<ScreenDay> screenDays = const <ScreenDay>[],
  }) {
    final byTracker = <String, List<Entry>>{};
    for (final entry in entries) {
      (byTracker[entry.trackerId] ??= <Entry>[]).add(entry);
    }
    final scorers = <TrackerScorer>[
      for (final tracker in trackers)
        TrackerScorer(tracker: tracker, entries: byTracker[tracker.id] ?? const <Entry>[]),
    ];
    // Counts in the overall figures, not under any category or tracker.
    final screen = screenScorer(screenDays, beside: scorers);
    final overall = <TrackerScorer>[...scorers, ?screen];
    final end = period.lastUpTo(today);
    final before = period.previous;

    TrackerSlice sliceOf(TrackerScorer scorer) {
      final days = scorer.between(period.first, end).toList();
      return TrackerSlice(
        scorer: scorer,
        adherence: scorer.adherence(period.first, end),
        previousAdherence: scorer.adherence(before.first, before.last),
        scheduledDays: days.where((d) => d.isScheduled).length,
        previousScheduledDays: scorer
            .between(before.first, before.last)
            .where((d) => d.isScheduled)
            .length,
        metDays: days.where((d) => d.isMet).length,
        entryCount: days.fold(0, (sum, d) => sum + d.entryCount),
      );
    }

    // An archived tracker is listed only where it left a mark.
    final slices = <TrackerSlice>[
      for (final scorer in scorers)
        if (sliceOf(scorer) case final slice
            when !slice.tracker.isArchived || slice.adherence != null || slice.entryCount > 0)
          slice,
    ];
    final known = <String>{for (final category in categories) category.id};
    final byCategory = Adherence.byCategory(scorers, period.first, end, knownCategoryIds: known);
    CategorySlice? groupOf(Category? category) {
      final members = <TrackerSlice>[
        for (final slice in slices)
          if ((known.contains(slice.tracker.categoryId) ? slice.tracker.categoryId : null) ==
              category?.id)
            slice,
      ];
      if (members.isEmpty) return null;
      return CategorySlice(
        category: category,
        adherence: byCategory[category?.id],
        trackers: members,
      );
    }

    return AnalyticsReport._(
      period: period,
      today: today,
      adherence: Adherence.ofPeriod(overall, period.first, end),
      previousAdherence: Adherence.ofPeriod(overall, before.first, before.last),
      series: _series(overall, period, today),
      dayCurve: period.kind != PeriodKind.day || period.first.isAfter(today)
          ? null
          : scoring.dayCurve(
              overall,
              period.first,
              logicalDay: logicalDay,
              now: now ?? logicalDay.endOf(period.first),
            ),
      categories: <CategorySlice>[
        for (final category in categories) ?groupOf(category),
        ?groupOf(null),
      ],
      hasTrackers: trackers.any((t) => !t.isArchived) || slices.isNotEmpty || screen != null,
      hasGoals: screen != null || trackers.any((t) => t.currentConfig(dayStartHour: 0).hasGoal),
    );
  }

  /// The days whose entries [AnalyticsReport.build] needs: the period, the one
  /// before it and the chart's days, widened to whole weeks because a
  /// "times per week" schedule is scored a week at a time.
  static (LogicalDate, LogicalDate) rangeFor(AnalyticsPeriod period) {
    var first = period.previous.first;
    final chart = chartStart(period);
    if (chart.isBefore(first)) first = chart;
    return (
      AnalyticsPeriod.weekStartOf(first),
      AnalyticsPeriod.weekStartOf(period.last).addDays(6),
    );
  }

  /// The first day on the chart. A single day is shown at the end of the
  /// seven that lead up to it.
  static LogicalDate chartStart(AnalyticsPeriod period) =>
      period.kind == PeriodKind.day ? period.first.addDays(-6) : period.first;

  static List<AdherencePoint> _series(
    List<TrackerScorer> scorers,
    AnalyticsPeriod period,
    LogicalDate today,
  ) {
    final points = <AdherencePoint>[];
    var first = chartStart(period);
    while (!first.isAfter(period.last)) {
      var last = first;
      if (period.kind == PeriodKind.year) {
        last = AnalyticsPeriod.weekStartOf(first).addDays(6);
        if (last.isAfter(period.last)) last = period.last;
      }
      final scored = last.isAfter(today) ? today : last;
      points.add(
        AdherencePoint(
          first: first,
          last: last,
          value: first.isAfter(today) ? null : Adherence.ofPeriod(scorers, first, scored),
        ),
      );
      first = last.next;
    }
    return points;
  }

  /// The period reported on.
  final AnalyticsPeriod period;

  /// The logical day it was worked out on.
  final LogicalDate today;

  /// Overall adherence, 0 to 1, or `null` when nothing was scheduled.
  final double? adherence;

  /// Overall adherence of the period before, or `null`.
  final double? previousAdherence;

  /// The chart, oldest first. Days still to come are there without a value.
  final List<AdherencePoint> series;

  /// For a single day, how its adherence built up over the hours; `null` for
  /// longer periods and for a day with nothing scheduled.
  final List<DayCurvePoint>? dayCurve;

  /// The breakdown: categories in the user's order, then the trackers
  /// without one.
  final List<CategorySlice> categories;

  /// Whether there is any tracker to talk about.
  final bool hasTrackers;

  /// Whether any tracker has a goal now.
  final bool hasGoals;

  /// The difference from the period before in whole points, taken between the
  /// rounded figures so that it agrees with what is on screen.
  int? get change => adherence == null || previousAdherence == null
      ? null
      : (adherence! * 100).round() - (previousAdherence! * 100).round();

  /// Every tracker of the breakdown.
  Iterable<TrackerSlice> get trackers => categories.expand((c) => c.trackers);
}
