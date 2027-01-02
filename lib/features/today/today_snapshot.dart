import 'dart:ui' show Color;

import '../../core/time/logical_day.dart';
import '../../domain/models/models.dart';
import '../../domain/screen_time/screen_time.dart';
import '../../domain/scoring/scoring.dart';
import '../../ui/charts/charts.dart';

/// What the button at the end of a row does.
enum QuickAction {
  /// Switches a yes/no tracker on or off.
  toggle,

  /// Adds one to a count.
  addOne,

  /// Starts a timer.
  startTimer,

  /// Nothing quick fits: the row opens the entry sheet.
  open,
}

/// One tracker on the Today screen.
class TodayItem {
  /// Creates an item.
  const TodayItem({
    required this.tracker,
    required this.result,
    required this.week,
    required this.isSkipped,
    required this.latest,
    required this.timer,
  });

  /// The tracker.
  final Tracker tracker;

  /// How its day stands.
  final DayResult result;

  /// Where its week stands, for a tracker due N times a week.
  final WeekProgress? week;

  /// Whether the user marked the day skipped.
  final bool isSkipped;

  /// The last entry of the day, or `null`.
  final Entry? latest;

  /// The live timer of this tracker, if it is being timed.
  final TimerState? timer;

  /// Whether a yes/no tracker is done.
  bool get isDone => (result.total ?? 0) >= 1;

  /// The quick action that fits the primary field and the state of the day.
  QuickAction get action {
    final field = tracker.primaryField;
    if (field == null || isSkipped) return QuickAction.open;
    if (field.type == FieldType.yesNo) return QuickAction.toggle;
    if (field.type == FieldType.number && _isCount(field)) return QuickAction.addOne;
    // One that fills itself is not timed by hand.
    if (tracker.autoFill != null) return QuickAction.open;
    if (field.type.isTimed && timer == null) {
      // In a "once a day" tracker a session would replace the day's value:
      // that is a choice for the entry sheet, not for a quick tap.
      final replaces = tracker.entryMode == EntryMode.once && result.hasData;
      if (!replaces) return QuickAction.startTimer;
    }
    return QuickAction.open;
  }

  /// The largest goal that is still counted one by one. Steps of one make
  /// sense for 8 glasses of water, not for 120 grams of protein.
  static const double _largestCount = 20;

  bool _isCount(FieldDefinition field) {
    final goal = tracker.goal;
    if (!goal.isSet) return field.unit == null || field.unit!.trim().isEmpty;
    final bounds = <double>[?goal.lower, ?goal.upper];
    return bounds.every((b) => b <= _largestCount && b == b.roundToDouble());
  }
}

/// Everything the Today screen shows, worked out for one logical day.
class TodaySnapshot {
  const TodaySnapshot._({
    required this.date,
    required this.items,
    required this.trackers,
    required this.hasTrackers,
    required this.week,
    required this.strip,
  });

  /// Works out the screen for [date].
  ///
  /// [trackers] are all that are not deleted, archived ones included, since
  /// their past still counts. [entries] must cover [entryRange].
  factory TodaySnapshot.of({
    required LogicalDate date,
    required LogicalDay day,
    required List<Tracker> trackers,
    required List<Entry> entries,
    List<TimerState> timers = const <TimerState>[],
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
    final active = <TrackerScorer>[
      for (final scorer in scorers)
        if (!scorer.tracker.isArchived) scorer,
    ];
    final live = <String, TimerState>{
      for (final scorer in active)
        for (final timer in timers)
          if (timer.trackerId == scorer.tracker.id) timer.trackerId: timer,
    };
    return TodaySnapshot._(
      date: date,
      trackers: <Tracker>[for (final scorer in active) scorer.tracker],
      hasTrackers: active.isNotEmpty,
      items: <TodayItem>[
        for (final scorer in active)
          if (_belongs(scorer, date) || live.containsKey(scorer.tracker.id))
            TodayItem(
              tracker: scorer.tracker,
              result: scorer.on(date),
              week: scorer.weekProgress(date),
              isSkipped: scorer.isSkipped(date),
              latest: scorer.entriesOn(date).lastOrNull,
              timer: live[scorer.tracker.id],
            ),
      ],
      week: Adherence.series(
        <TrackerScorer>[...scorers, ?screenScorer(screenDays, beside: scorers)],
        date.addDays(1 - chartDays),
        date,
      ),
      strip: _strip(day, date, trackers, byTracker, live),
    );
  }

  /// How many days the hero chart shows.
  static const int chartDays = 7;

  /// The entries [TodaySnapshot.of] needs for [date]: whole weeks, because a
  /// schedule of N times a week is scored over its week.
  static ({LogicalDate first, LogicalDate last}) entryRange(LogicalDate date) {
    final oldest = date.addDays(1 - chartDays);
    LogicalDate weekStart(LogicalDate d) => d.addDays(-((d.weekday - kWeekStart) % 7));
    return (first: weekStart(oldest), last: weekStart(date).addDays(6));
  }

  /// The logical day.
  final LogicalDate date;

  /// The trackers expected or logged today, in the user's order.
  final List<TodayItem> items;

  /// Every tracker in use, on the day or not, in the user's order.
  final List<Tracker> trackers;

  /// Whether the user has any tracker in use.
  final bool hasTrackers;

  /// The overall adherence of the last [chartDays] days, oldest first.
  final List<DayAdherence> week;

  /// The bars of the day strip.
  final List<DayStripRange> strip;

  /// Today's overall adherence, 0 to 1, or `null` when nothing is scheduled.
  double? get adherence => week.last.value;

  /// Whether any day of the chart has a value.
  bool get hasAdherence => week.any((day) => day.value != null);

  static bool _belongs(TrackerScorer scorer, LogicalDate date) {
    final result = scorer.on(date);
    if (result.entryCount > 0 || scorer.isSkipped(date) || result.isScheduled) return true;
    if (scorer.isDueOn(date)) return true;
    // A schedule without a goal is never scored, but the user still asked to
    // be shown the tracker on those days.
    final schedule = scorer.tracker.schedule;
    if (result.state != DayState.untracked || schedule == null) return false;
    if (schedule.hasFixedDays) return schedule.includes(date);
    final start = scorer.weekStartOf(date);
    var logged = 0;
    for (var i = 0; i < 7; i++) {
      if (scorer.entriesOn(start.addDays(i)).isNotEmpty) logged++;
    }
    return logged < schedule.count;
  }

  static List<DayStripRange> _strip(
    LogicalDay day,
    LogicalDate date,
    List<Tracker> trackers,
    Map<String, List<Entry>> entries,
    Map<String, TimerState> live,
  ) {
    final start = day.startOf(date);
    final end = day.endOf(date);
    return <DayStripRange>[
      for (final tracker in trackers)
        if (tracker.showOnTimeline) ...<DayStripRange>[
          for (final entry in entries[tracker.id] ?? const <Entry>[])
            for (final value in entry.values.values)
              if (value is TimeRangeValue && value.start.isBefore(end) && value.end.isAfter(start))
                DayStripRange(
                  start: value.start,
                  end: value.end,
                  color: Color(tracker.color),
                  label: tracker.name,
                ),
          if (live[tracker.id] case final timer?)
            DayStripRange(
              start: timer.startedAt,
              end: timer.pausedAt,
              color: Color(tracker.color),
              label: tracker.name,
            ),
        ],
    ];
  }
}
