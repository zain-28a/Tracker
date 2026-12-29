import '../../../domain/models/models.dart';
import '../../../domain/scoring/scoring.dart';
import '../../../ui/charts/chart_buckets.dart';
import '../../../ui/charts/calendar_heatmap.dart' show HeatmapDay;
import 'analytics_period.dart';
import 'time_stats.dart';

/// How a tracker's days add up over a period.
enum TrackerMeasure {
  /// Days are summed: time spent, pages read.
  total,

  /// Days are averaged: ratings, and numbers taken once a day such as weight.
  mean,

  /// Clock times are averaged round the clock.
  clock,

  /// Days answered "yes" are counted.
  done,

  /// Entries are counted, for selections and text.
  entries;

  /// The measure that suits [tracker]'s primary field.
  static TrackerMeasure of(Tracker tracker) => switch (tracker.primaryField?.type) {
    FieldType.timeRange || FieldType.duration => total,
    // A number logged once a day is a reading (weight) unless its goal asks
    // to reach an amount (pages).
    FieldType.number =>
      tracker.entryMode == EntryMode.many || tracker.goal.type == GoalType.atLeast ? total : mean,
    FieldType.rating => mean,
    FieldType.timeOfDay => clock,
    FieldType.yesNo => done,
    FieldType.singleSelect || FieldType.multiSelect || FieldType.text || null => entries,
  };

  /// Whether a longer period can only make the figure larger.
  bool get accumulates => this == total || this == done || this == entries;
}

/// One mark of a tracker's chart.
class TrackerBucket {
  /// Creates a bucket.
  const TrackerBucket({required this.first, required this.last, required this.value});

  /// The first day it covers.
  final LogicalDate first;

  /// The last day it covers.
  final LogicalDate last;

  /// The value in the measure's own unit, or `null` without entries. Clock
  /// times are in minutes since the logical day began.
  final double? value;
}

/// How often one option was chosen.
typedef OptionCount = ({SelectOption option, int count, double share});

/// Everything the detail screen shows of one tracker for one period.
class TrackerReport {
  const TrackerReport._({
    required this.tracker,
    required this.period,
    required this.today,
    required this.dayStartHour,
    required this.measure,
    required this.values,
    required this.value,
    required this.previousValue,
    required this.loggedDays,
    required this.scoredDays,
    required this.buckets,
    required this.bucketSize,
    required this.chartGoal,
    required this.rate,
    required this.streak,
    required this.starts,
    required this.ends,
    required this.clock,
    required this.options,
    required this.heatmap,
    required this.entries,
  });

  /// Works out the report from all of the tracker's live entries.
  factory TrackerReport.build({
    required Tracker tracker,
    required List<Entry> entries,
    required AnalyticsPeriod period,
    required LogicalDate today,
    required int dayStartHour,
  }) {
    final scorer = TrackerScorer(tracker: tracker, entries: entries);
    final measure = TrackerMeasure.of(tracker);
    final primary = tracker.primaryField;
    final end = period.lastUpTo(today);

    final byDay = <LogicalDate, List<Entry>>{};
    for (final entry in entries) {
      if (!entry.isSkip) (byDay[entry.day] ??= <Entry>[]).add(entry);
    }
    // Always read through the present primary field, so that a tracker whose
    // primary field was changed never mixes two units in one figure.
    final values = <LogicalDate, double>{};
    for (final MapEntry(key: day, value: logged) in byDay.entries) {
      final value = measure == TrackerMeasure.entries
          ? logged.length.toDouble()
          : dailyTotal(
              logged,
              fieldId: primary!.id,
              type: primary.type,
              dayStartHour: dayStartHour,
            );
      if (value != null) values[day] = value;
    }

    double? valueOver(LogicalDate first, LogicalDate last) {
      final inside = <double>[
        for (final e in values.entries)
          if (!e.key.isBefore(first) && !e.key.isAfter(last)) e.value,
      ];
      if (inside.isEmpty) return null;
      final sum = inside.fold<double>(0, (a, b) => a + b);
      return switch (measure) {
        TrackerMeasure.total || TrackerMeasure.done || TrackerMeasure.entries => sum,
        TrackerMeasure.mean => sum / inside.length,
        TrackerMeasure.clock => ClockStats.of(inside)?.mean,
      };
    }

    final size = _bucketSize(period.kind, measure, tracker.entryMode);
    final chartFirst = period.kind == PeriodKind.day ? period.first.addDays(-6) : period.first;
    final buckets = <TrackerBucket>[
      // The shared helper cuts the days; the value is ours, because clock
      // times do not average like numbers.
      for (final bucket in bucketByDate(
        const <LogicalDate, double>{},
        first: chartFirst,
        last: period.last,
        size: size,
      ))
        TrackerBucket(
          first: bucket.first,
          last: bucket.last,
          value: valueOver(bucket.first, bucket.last),
        ),
    ];

    final inPeriod = <Entry>[
      for (final entry in entries)
        if (period.contains(entry.day)) entry,
    ];
    final ranges = <TimeRangeValue>[
      if (primary?.type == FieldType.timeRange)
        for (final entry in inPeriod)
          if (entry.values[primary!.id] case final TimeRangeValue range) range,
    ];
    final hasGoal = tracker.currentConfig(dayStartHour: dayStartHour).hasGoal;
    final year = AnalyticsPeriod.containing(PeriodKind.year, end);
    return TrackerReport._(
      tracker: tracker,
      period: period,
      today: today,
      dayStartHour: dayStartHour,
      measure: measure,
      values: values,
      value: valueOver(period.first, period.last),
      previousValue: valueOver(period.previous.first, period.previous.last),
      loggedDays: values.keys.where(period.contains).length,
      scoredDays: scorer.between(period.first, end).where((d) => d.isScheduled).length,
      buckets: buckets,
      bucketSize: size,
      chartGoal: size == BucketSize.day ? _goalLine(scorer.on(end).config, primary) : null,
      rate: hasGoal ? scorer.rate(today) : null,
      streak: hasGoal ? scorer.streak(today) : null,
      starts: ClockStats.of(ranges.map((r) => clockMinutes(r.start))),
      ends: ClockStats.of(ranges.map((r) => clockMinutes(r.end))),
      clock: primary?.type == FieldType.timeOfDay
          ? ClockStats.of(<double>[
              for (final entry in inPeriod)
                if (entry.values[primary!.id] case TimeOfDayValue(:final minutes))
                  minutes.toDouble(),
            ])
          : null,
      options: _options(primary, inPeriod),
      heatmap: _heatmap(scorer, values, measure, year, today),
      entries: entries.toList()
        ..sort((a, b) {
          final byDay = b.day.compareTo(a.day);
          return byDay != 0 ? byDay : b.loggedAt.compareTo(a.loggedAt);
        }),
    );
  }

  static BucketSize _bucketSize(PeriodKind kind, TrackerMeasure measure, EntryMode mode) =>
      switch (kind) {
        PeriodKind.day || PeriodKind.week => BucketSize.day,
        // Thirty full-or-empty bars say little; times per week say a lot.
        PeriodKind.month
            when measure == TrackerMeasure.done ||
                (measure == TrackerMeasure.entries && mode == EntryMode.once) =>
          BucketSize.week,
        PeriodKind.month => BucketSize.day,
        PeriodKind.year => measure.accumulates ? BucketSize.month : BucketSize.week,
      };

  /// The one line a goal draws across daily marks: a floor or a ceiling. A
  /// window has two edges and a yes/no goal none worth drawing.
  static double? _goalLine(ScoringConfig? config, FieldDefinition? primary) {
    if (config == null || primary == null) return null;
    if (config.primaryFieldId != primary.id || config.primaryFieldType != primary.type) return null;
    final goal = config.goal;
    final bound = switch (goal.type) {
      GoalType.atLeast => goal.lower,
      GoalType.atMost => goal.upper,
      GoalType.none || GoalType.between => null,
    };
    if (bound == null || primary.type == FieldType.yesNo) return null;
    return primary.type == FieldType.timeOfDay
        ? TimeOfDayValue.intoDay(bound, dayStartHour: config.dayStartHour)
        : bound;
  }

  static List<OptionCount> _options(FieldDefinition? primary, List<Entry> entries) {
    if (primary == null || !primary.type.hasOptions) return const <OptionCount>[];
    var answered = 0;
    final counts = <String, int>{};
    for (final entry in entries) {
      final chosen = switch (entry.values[primary.id]) {
        SingleSelectValue(:final optionId) => <String>{optionId},
        MultiSelectValue(:final optionIds) => optionIds,
        _ => const <String>{},
      };
      if (chosen.isEmpty) continue;
      answered++;
      for (final id in chosen) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    final result = <OptionCount>[
      for (final option in primary.options)
        if (counts[option.id] case final count?)
          (option: option, count: count, share: count / answered),
    ];
    return result..sort((a, b) => b.count.compareTo(a.count));
  }

  static Map<LogicalDate, HeatmapDay> _heatmap(
    TrackerScorer scorer,
    Map<LogicalDate, double> values,
    TrackerMeasure measure,
    AnalyticsPeriod year,
    LogicalDate today,
  ) {
    final days = <LogicalDate, double>{
      for (final e in values.entries)
        if (year.contains(e.key)) e.key: e.value,
    };
    var most = 0.0;
    for (final value in days.values) {
      if (value > most) most = value;
    }
    return <LogicalDate, HeatmapDay>{
      for (final e in days.entries)
        e.key: switch (scorer.on(e.key).rawScore) {
          final score? => HeatmapDay(score: score, goalMet: isMetScore(score)),
          // Without a goal a day is as strong as its share of the best one;
          // a clock time is simply there or not.
          null => HeatmapDay(
            score: measure == TrackerMeasure.clock || most == 0 ? 1 : e.value / most,
          ),
        },
    };
  }

  /// The tracker.
  final Tracker tracker;

  /// The period reported on.
  final AnalyticsPeriod period;

  /// The logical day it was worked out on.
  final LogicalDate today;

  /// The hour the logical day starts at, which clock charts begin from.
  final int dayStartHour;

  /// How the figures add up.
  final TrackerMeasure measure;

  /// Every logged day's own figure, in the measure's unit.
  final Map<LogicalDate, double> values;

  /// The period's figure in the measure's unit (seconds for time, minutes
  /// into the logical day for a clock), or `null` without entries.
  final double? value;

  /// The same for the period before.
  final double? previousValue;

  /// How many days of the period have a value.
  final int loggedDays;

  /// How many days of the period were scheduled.
  final int scoredDays;

  /// The chart, oldest first.
  final List<TrackerBucket> buckets;

  /// What one mark of the chart covers.
  final BucketSize bucketSize;

  /// Where the dashed goal line goes, if anywhere.
  final double? chartGoal;

  /// "26 of the last 30 days", or `null` without a goal.
  final RateResult? rate;

  /// The streak, or `null` without a goal.
  final StreakResult? streak;

  /// When the period's time ranges begin.
  final ClockStats? starts;

  /// When the period's time ranges end.
  final ClockStats? ends;

  /// The period's times of day.
  final ClockStats? clock;

  /// The chosen options, most frequent first.
  final List<OptionCount> options;

  /// The calendar year that holds the period.
  final Map<LogicalDate, HeatmapDay> heatmap;

  /// All entries, newest first, skipped-day markers included.
  final List<Entry> entries;

  /// The average of the logged days, for figures that add up.
  double? get dailyAverage =>
      measure == TrackerMeasure.total && loggedDays > 0 ? value! / loggedDays : null;

  /// The calendar year the heatmap covers.
  AnalyticsPeriod get year => AnalyticsPeriod.containing(PeriodKind.year, period.lastUpTo(today));

  /// The difference from the period before. A total that is still growing is
  /// compared only once it has passed the earlier one: before that it would
  /// report a loss that has not happened.
  double? get change {
    final now = value;
    final before = previousValue;
    if (now == null || before == null || measure == TrackerMeasure.clock) return null;
    final running = !period.last.isBefore(today);
    if (measure.accumulates && running && now <= before) return null;
    return now - before;
  }
}
