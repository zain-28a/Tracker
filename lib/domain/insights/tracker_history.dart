import '../models/models.dart';
import '../scoring/scoring.dart';

/// What a day's total of a tracker means, which decides how days are put
/// together and what counts as a good one.
enum MeasureKind {
  /// Amounts that add up: time and numbers.
  sum,

  /// A rating, which is averaged.
  rating,

  /// Done or not.
  done,

  /// A clock time, in minutes from the start of the logical day.
  clock,

  /// Nothing that can be measured.
  none,
}

/// One tracker with all its entries, ready for the insights.
class TrackerHistory {
  /// Collects [entries] of [tracker]; those of other trackers, and deleted
  /// ones, are ignored.
  TrackerHistory({required this.tracker, required Iterable<Entry> entries})
    : entries = <Entry>[
        for (final entry in entries)
          if (entry.trackerId == tracker.id && !entry.isDeleted) entry,
      ] {
    scorer = TrackerScorer(tracker: tracker, entries: this.entries);
  }

  /// One history for each of [trackers].
  static List<TrackerHistory> all(Iterable<Tracker> trackers, Iterable<Entry> entries) {
    final byTracker = <String, List<Entry>>{};
    for (final entry in entries) {
      (byTracker[entry.trackerId] ??= <Entry>[]).add(entry);
    }
    return <TrackerHistory>[
      for (final tracker in trackers)
        TrackerHistory(tracker: tracker, entries: byTracker[tracker.id] ?? const <Entry>[]),
    ];
  }

  /// The tracker.
  final Tracker tracker;

  /// Its entries, skipped-day marks included.
  final List<Entry> entries;

  /// Scores its days, each by the goal of its own time.
  late final TrackerScorer scorer;

  /// The tracker's id.
  String get id => tracker.id;

  /// The type of the primary field, or `null` when there is none.
  FieldType? get type => tracker.primaryField?.type;

  /// What its totals mean.
  MeasureKind get measure => switch (type) {
    FieldType.duration || FieldType.timeRange || FieldType.number => MeasureKind.sum,
    FieldType.rating => MeasureKind.rating,
    FieldType.yesNo => MeasureKind.done,
    FieldType.timeOfDay => MeasureKind.clock,
    _ => MeasureKind.none,
  };

  /// Whether the user is trying to keep the total down.
  bool get isLimit => tracker.goal.type == GoalType.atMost;

  /// Whether a larger total is a better one.
  bool get wantsMore =>
      (measure == MeasureKind.sum || measure == MeasureKind.rating) &&
      (tracker.goal.type == GoalType.atLeast || tracker.goal.type == GoalType.none);

  /// The total of [day], or `null` when nothing was logged or it was logged
  /// in another unit or field than the tracker has now, so that amounts that
  /// cannot be compared never are.
  double? totalOn(LogicalDate day) => _comparable(scorer.on(day));

  double? _comparable(DayResult result) {
    final config = result.config;
    if (result.total == null || config == null) return null;
    final field = tracker.primaryField;
    if (field == null || config.primaryFieldType != field.type) return null;
    return (config.unit ?? '') == (field.unit ?? '') ? result.total : null;
  }

  /// The days with something logged, in order, up to [last].
  List<LogicalDate> loggedDays(LogicalDate last) => <LogicalDate>{
    for (final entry in entries)
      if (!entry.isSkip && !entry.day.isAfter(last)) entry.day,
  }.toList()..sort();

  /// The totals of the days from [first] to [last] that have a comparable one.
  Map<LogicalDate, double> totals(LogicalDate first, LogicalDate last) => <LogicalDate, double>{
    for (final day in loggedDays(last))
      if (!day.isBefore(first)) day: ?totalOn(day),
  };
}
