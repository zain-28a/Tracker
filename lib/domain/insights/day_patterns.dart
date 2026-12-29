import '../../core/time/logical_day.dart';
import '../models/models.dart';
import '../scoring/scoring.dart';
import 'date_span.dart';
import 'stats.dart';
import 'tracker_history.dart';

/// The days of one weekday.
class WeekdayBucket {
  /// Creates a bucket.
  const WeekdayBucket({required this.weekday, required this.values});

  /// 1 for Monday to 7 for Sunday, as in `DateTime`.
  final int weekday;

  /// The value of each day that had one.
  final Map<LogicalDate, double> values;

  /// Their mean, or `null` when there are too few to show one.
  double? get mean => values.length < WeekdayProfile.minDays ? null : meanOf(values.values);
}

/// A weekday that truly stands out from the others.
class WeekdayFinding {
  /// Creates a finding.
  const WeekdayFinding({required this.weekday, required this.mean, required this.rest});

  /// The weekday, 1 for Monday.
  final int weekday;

  /// The mean of its days.
  final double mean;

  /// The mean of all other days.
  final double rest;
}

/// How the days of the week compare.
class WeekdayProfile {
  WeekdayProfile._(this.buckets, this.strongest, this.weakest);

  /// Groups [values] by weekday. A weekday is named strongest or weakest only
  /// when it has [minForFinding] days, differs from the rest by at least
  /// [minDifference], and a rank-sum test, corrected for trying every
  /// weekday, finds the difference unlikely to be chance.
  factory WeekdayProfile.of(Map<LogicalDate, double> values, {double minDifference = 0.1}) {
    final groups = <int, Map<LogicalDate, double>>{
      for (var i = 0; i < 7; i++) (kWeekStart - 1 + i) % 7 + 1: <LogicalDate, double>{},
    };
    for (final MapEntry(key: day, :value) in values.entries) {
      groups[day.weekday]![day] = value;
    }
    final buckets = <WeekdayBucket>[
      for (final MapEntry(key: weekday, value: days) in groups.entries)
        WeekdayBucket(weekday: weekday, values: days),
    ];
    final tested = buckets.where((b) => b.values.length >= minForFinding).toList();
    WeekdayFinding? strongest;
    WeekdayFinding? weakest;
    if (tested.length >= 2) {
      for (final bucket in tested) {
        final own = bucket.values.values.toList();
        final rest = <double>[
          for (final other in buckets)
            if (other.weekday != bucket.weekday) ...other.values.values,
        ];
        final finding = WeekdayFinding(
          weekday: bucket.weekday,
          mean: meanOf(own),
          rest: meanOf(rest),
        );
        if ((finding.mean - finding.rest).abs() < minDifference) continue;
        if (rankSumP(own, rest) * tested.length >= 0.05) continue;
        if (finding.mean > finding.rest) {
          if (strongest == null || finding.mean > strongest.mean) strongest = finding;
        } else if (weakest == null || finding.mean < weakest.mean) {
          weakest = finding;
        }
      }
    }
    return WeekdayProfile._(buckets, strongest, weakest);
  }

  /// The adherence of each day of [span] to all goals, or to one.
  factory WeekdayProfile.ofAdherence(Iterable<TrackerScorer> scorers, DateSpan span) =>
      WeekdayProfile.of(<LogicalDate, double>{
        for (final day in Adherence.series(scorers, span.first, span.last)) day.day: ?day.value,
      });

  /// How many days back the habits of the week are read from: 26 weeks.
  static const int windowDays = 182;

  /// Days a weekday needs before its mean is shown.
  static const int minDays = 3;

  /// Days a weekday needs before it can be said to stand out.
  static const int minForFinding = 4;

  /// Seven buckets, in the order of the week.
  final List<WeekdayBucket> buckets;

  /// The weekday that is truly better than the rest, or `null`.
  final WeekdayFinding? strongest;

  /// The weekday that is truly worse than the rest, or `null`.
  final WeekdayFinding? weakest;

  /// Whether enough weekdays have a mean to be compared.
  bool get isReady => buckets.where((bucket) => bucket.mean != null).length >= 3;
}

/// What the hours of a profile are read from.
enum HourSource {
  /// The time of the sessions themselves, shared among the hours they cover.
  sessions,

  /// The time at which entries were logged, on the day itself. It says when
  /// the user logs, which is not always when it was done.
  logged,
}

/// A few hours in a row that hold most of the day.
class HourWindow {
  /// Creates a window.
  const HourWindow({required this.from, required this.to, required this.share});

  /// The hour it starts at, 0 to 23.
  final int from;

  /// The hour it ends at, exclusive, 0 to 23.
  final int to;

  /// How much of everything falls inside, 0 to 1.
  final double share;
}

/// When during the day something happens, by the clock on the wall.
class HourProfile {
  const HourProfile._(this.source, this.weights, this.count, this.days);

  /// Reads the entries of [histories] in [span]. Sessions are used when the
  /// single tracker logs them; otherwise the times of logging.
  factory HourProfile.of(Iterable<TrackerHistory> histories, DateSpan span, LogicalDay rule) {
    final list = histories.toList();
    final source = list.length == 1 && list.single.type == FieldType.timeRange
        ? HourSource.sessions
        : HourSource.logged;
    final weights = List<double>.filled(24, 0);
    final days = <LogicalDate>{};
    var count = 0;
    for (final history in list) {
      for (final entry in history.entries) {
        if (entry.isSkip || !span.contains(entry.day)) continue;
        if (source == HourSource.sessions) {
          final value = entry.values[history.tracker.primaryFieldId];
          if (value is! TimeRangeValue || !value.end.isAfter(value.start)) continue;
          _share(value.start.toLocal(), value.end.toLocal(), weights);
        } else {
          final at = entry.loggedAt.toLocal();
          // An entry filled in later says nothing about its own day.
          if (rule.dateOf(at) != entry.day) continue;
          weights[at.hour]++;
        }
        count++;
        days.add(entry.day);
      }
    }
    return HourProfile._(source, weights, count, days.length);
  }

  /// Adds the minutes between [start] and [end] to the hours they fall in.
  static void _share(DateTime start, DateTime end, List<double> weights) {
    var at = start;
    while (at.isBefore(end)) {
      var next = DateTime(at.year, at.month, at.day, at.hour + 1);
      // Where the clock is set back an hour, the next full hour may lie behind.
      if (!next.isAfter(at)) next = at.add(Duration(minutes: 60 - at.minute));
      if (next.isAfter(end)) next = end;
      weights[at.hour] += next.difference(at).inSeconds / 60;
      at = next;
    }
  }

  /// How many days back the habits of the day are read from: 12 weeks.
  static const int windowDays = 84;

  /// Entries needed before the profile is shown.
  static const int minEntries = 10;

  /// Different days those entries must come from.
  static const int minDays = 7;

  /// How long a [peak] is.
  static const int windowHours = 3;

  /// The share a window must hold to be called a peak: more than three times
  /// what an even day would give it.
  static const double minShare = 0.4;

  /// Where the hours come from.
  final HourSource source;

  /// Minutes of sessions, or entries, in each hour from midnight.
  final List<double> weights;

  /// How many entries were read.
  final int count;

  /// How many days they come from.
  final int days;

  /// Whether there is enough to show.
  bool get isReady => count >= minEntries && days >= minDays;

  /// The [windowHours] that hold the most, or `null` when nothing stands out.
  HourWindow? get peak {
    if (!isReady) return null;
    final total = weights.fold<double>(0, (sum, w) => sum + w);
    HourWindow? best;
    for (var from = 0; from < 24; from++) {
      var sum = 0.0;
      for (var i = 0; i < windowHours; i++) {
        sum += weights[(from + i) % 24];
      }
      final share = sum / total;
      if (share >= minShare && (best == null || share > best.share + 1e-9)) {
        best = HourWindow(from: from, to: (from + windowHours) % 24, share: share);
      }
    }
    return best;
  }
}
