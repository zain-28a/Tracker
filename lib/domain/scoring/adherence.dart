import '../../core/time/logical_day.dart';
import 'tracker_scorer.dart';

/// The overall adherence of one day.
class DayAdherence {
  /// Creates a day's adherence.
  const DayAdherence({required this.day, required this.value, required this.scheduledCount});

  /// The day.
  final LogicalDate day;

  /// The plain mean of the scores of the trackers scheduled that day, or
  /// `null` when none was scheduled.
  final double? value;

  /// How many trackers were scheduled that day.
  final int scheduledCount;
}

/// Overall adherence across trackers. Every tracker weighs the same.
///
/// Pass one [TrackerScorer] per tracker. Leave out deleted trackers; keep
/// archived ones, whose past still counts (the scorer stops scheduling them
/// from the day they were archived). Do not pass a period that runs past
/// today: future scheduled days would count as zero.
abstract final class Adherence {
  /// The adherence of [day]: the plain mean of the scores of the trackers
  /// scheduled that day. Skipped, unscheduled and goal-less trackers are
  /// left out. `null` when no tracker was scheduled.
  static double? ofDay(Iterable<TrackerScorer> scorers, LogicalDate day) =>
      dayOf(scorers, day).value;

  /// [ofDay] together with the number of trackers scheduled.
  static DayAdherence dayOf(Iterable<TrackerScorer> scorers, LogicalDate day) {
    var sum = 0.0;
    var count = 0;
    for (final scorer in scorers) {
      final score = scorer.on(day).score;
      if (score == null) continue;
      sum += score;
      count++;
    }
    return DayAdherence(day: day, value: count == 0 ? null : sum / count, scheduledCount: count);
  }

  /// One [DayAdherence] per day from [first] to [last], both included: the
  /// series the adherence chart draws.
  static List<DayAdherence> series(
    Iterable<TrackerScorer> scorers,
    LogicalDate first,
    LogicalDate last,
  ) {
    final list = scorers.toList();
    return <DayAdherence>[
      for (var day = first; !day.isAfter(last); day = day.next) dayOf(list, day),
    ];
  }

  /// The adherence of a period: the mean of [ofDay] over the days from
  /// [first] to [last] that have at least one scheduled tracker. `null` when
  /// no day has one.
  static double? ofPeriod(Iterable<TrackerScorer> scorers, LogicalDate first, LogicalDate last) {
    var sum = 0.0;
    var count = 0;
    for (final day in series(scorers, first, last)) {
      final value = day.value;
      if (value == null) continue;
      sum += value;
      count++;
    }
    return count == 0 ? null : sum / count;
  }

  /// [ofPeriod] for each category, keyed by category id; the key `null`
  /// holds the trackers without a category. A category with no scheduled
  /// day in the period is left out.
  ///
  /// When [knownCategoryIds] is given, trackers pointing at any other id
  /// (a deleted category) are counted as having no category.
  static Map<String?, double> byCategory(
    Iterable<TrackerScorer> scorers,
    LogicalDate first,
    LogicalDate last, {
    Set<String>? knownCategoryIds,
  }) {
    final groups = <String?, List<TrackerScorer>>{};
    for (final scorer in scorers) {
      var id = scorer.tracker.categoryId;
      if (id != null && knownCategoryIds != null && !knownCategoryIds.contains(id)) id = null;
      (groups[id] ??= <TrackerScorer>[]).add(scorer);
    }
    final result = <String?, double>{};
    for (final group in groups.entries) {
      final value = ofPeriod(group.value, first, last);
      if (value != null) result[group.key] = value;
    }
    return result;
  }
}
