import 'dart:math' as math;

import '../models/models.dart';
import '../scoring/scoring.dart';
import 'date_span.dart';
import 'stats.dart';
import 'tracker_history.dart';

/// How two trackers are paired.
enum RelationLag {
  /// Both on the same day.
  sameDay,

  /// The first on one day, the second on the day after.
  nextDay,
}

/// How closely two trackers move together, in a plain word.
enum RelationStrength {
  /// There, but loose.
  slight,

  /// Easy to see.
  clear,

  /// Close.
  strong,
}

/// The second tracker on days with more of the first and on the other days:
/// the relation in figures anyone can check.
class RelationSplit {
  /// Creates a split.
  const RelationSplit({
    required this.isDone,
    required this.high,
    required this.low,
    required this.highDays,
    required this.lowDays,
  });

  /// Whether the first tracker is done or not done, rather than more or less.
  final bool isDone;

  /// What the second tracker comes to on the days of [highDays]: a share for
  /// done or not done, a mean for ratings and clock times, else a median.
  final double high;

  /// The same for [lowDays].
  final double low;

  /// The days of the second tracker that belong to more of the first.
  final List<LogicalDate> highDays;

  /// The days that belong to less of it.
  final List<LogicalDate> lowDays;
}

/// Two trackers that move together. It is never a cause: something else may
/// move them both.
class Relation {
  /// Creates a relation.
  const Relation({
    required this.firstId,
    required this.secondId,
    required this.lag,
    required this.coefficient,
    required this.pairs,
    required this.split,
  });

  /// The tracker the days are divided by.
  final String firstId;

  /// The tracker that is looked at on those days.
  final String secondId;

  /// Same day, or the day after.
  final RelationLag lag;

  /// The rank correlation without what both owe to the passing of time.
  final double coefficient;

  /// How many days were paired.
  final int pairs;

  /// The figures behind it.
  final RelationSplit split;

  /// Whether more of one goes with more of the other.
  bool get isPositive => coefficient > 0;

  /// The plain word for how close it is.
  RelationStrength get strength => switch (coefficient.abs()) {
    >= 0.65 => RelationStrength.strong,
    >= 0.45 => RelationStrength.clear,
    _ => RelationStrength.slight,
  };
}

/// Looks for trackers that move together, carefully:
///
/// - Only days on which **both** have a value are paired. On a day with a
///   goal due and nothing logged, a tracker that counts up or is ticked off
///   stands at zero, as in scoring. A limit, a rating and a clock time are
///   unknown then. A day on which nothing at all was logged is unknown for
///   every tracker: otherwise a week away would tie them all together.
/// - The measure is Spearman's, which one wild day cannot sway, and what both
///   owe to a slow rise or fall over the months is taken out.
/// - At least [minPairs] days, and each side must vary.
/// - Days next to each other resemble each other, so they count for less.
/// - Every pair tried counts: the Benjamini-Hochberg rule keeps about one in
///   twenty of the relations found, at most, from being chance.
abstract final class Relations {
  /// Paired days needed.
  static const int minPairs = 21;

  /// The weakest coefficient worth telling.
  static const double minStrength = 0.3;

  /// How far back is looked.
  static const int windowDays = 180;

  /// Days that must differ from the most common value.
  static const int _minVaried = 5;

  /// The relations among [histories] over the days before [today], closest
  /// first, at most one for each two trackers.
  static List<Relation> find(List<TrackerHistory> histories, LogicalDate today) {
    final span = DateSpan(today.addDays(-windowDays), today.previous);
    final active = <LogicalDate>{
      for (final history in histories)
        for (final entry in history.entries)
          if (!entry.isSkip && span.contains(entry.day)) entry.day,
    };
    final series = <String, Map<LogicalDate, double>>{
      for (final history in histories)
        if (history.measure != MeasureKind.none)
          history.id: _series(history, active.toList()..sort()),
    };
    final kinds = <String, MeasureKind>{for (final h in histories) h.id: h.measure};
    final ids = series.keys.toList();
    final candidates = <Relation>[];
    final pValues = <double>[];
    void tryPair(String a, String b, RelationLag lag) {
      final tested = _test(a, b, lag, series[a]!, series[b]!, kinds[a]!, kinds[b]!, span.first);
      if (tested == null) return;
      candidates.add(tested.$1);
      pValues.add(tested.$2);
    }

    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        tryPair(ids[i], ids[j], RelationLag.sameDay);
        tryPair(ids[i], ids[j], RelationLag.nextDay);
        tryPair(ids[j], ids[i], RelationLag.nextDay);
      }
    }
    final kept = survivors(pValues);
    final best = <String, Relation>{};
    for (final (i, relation) in candidates.indexed) {
      if (!kept[i] || relation.coefficient.abs() < minStrength) continue;
      final split = relation.split;
      // The figures shown must say what the coefficient says.
      if ((split.high - split.low).sign != relation.coefficient.sign) continue;
      final ends = <String>[relation.firstId, relation.secondId]..sort();
      final key = ends.join(' ');
      final other = best[key];
      if (other == null || relation.coefficient.abs() > other.coefficient.abs()) {
        best[key] = relation;
      }
    }
    return best.values.toList()..sort((a, b) => b.coefficient.abs().compareTo(a.coefficient.abs()));
  }

  static Map<LogicalDate, double> _series(TrackerHistory history, List<LogicalDate> active) {
    final countsUp =
        history.measure == MeasureKind.done ||
        (history.measure == MeasureKind.sum && history.tracker.goal.type == GoalType.atLeast);
    return <LogicalDate, double>{
      for (final day in active)
        if (history.totalOn(day) case final total?)
          day: total
        else if (countsUp && _isMissing(history.scorer.on(day)))
          day: 0,
    };
  }

  static bool _isMissing(DayResult result) => result.isScheduled && result.total == null;

  static bool _varies(List<double> values) {
    final counts = <double, int>{};
    for (final value in values) {
      counts[value] = (counts[value] ?? 0) + 1;
    }
    return values.length - counts.values.reduce(math.max) >= _minVaried;
  }

  static (Relation, double)? _test(
    String firstId,
    String secondId,
    RelationLag lag,
    Map<LogicalDate, double> first,
    Map<LogicalDate, double> second,
    MeasureKind firstKind,
    MeasureKind secondKind,
    LogicalDate origin,
  ) {
    final days = <LogicalDate>[];
    final a = <double>[];
    final b = <double>[];
    final time = <double>[];
    for (final MapEntry(key: day, value: x) in first.entries) {
      final paired = lag == RelationLag.sameDay ? day : day.next;
      final y = second[paired];
      if (y == null) continue;
      days.add(paired);
      a.add(x);
      b.add(y);
      time.add(day.differenceInDays(origin).toDouble());
    }
    if (a.length < minPairs || !_varies(a) || !_varies(b)) return null;
    final ranksA = ranksOf(a);
    final ranksB = ranksOf(b);
    final raw = correlation(ranksA, ranksB);
    final withTimeA = correlation(ranksA, time);
    final withTimeB = correlation(ranksB, time);
    final room = (1 - withTimeA * withTimeA) * (1 - withTimeB * withTimeB);
    if (room < 1e-6) return null;
    final partial = ((raw - withTimeA * withTimeB) / math.sqrt(room)).clamp(-0.9999, 0.9999);
    final overlap = _persistence(ranksA) * _persistence(ranksB);
    final effective = a.length * (1 - overlap) / (1 + overlap);
    if (effective <= 5) return null;
    // Spearman's coefficient, one variable taken out.
    final z = 0.5 * math.log((1 + partial) / (1 - partial)) * math.sqrt((effective - 4) / 1.06);
    final split = _split(days, a, b, firstKind, secondKind);
    if (split == null) return null;
    return (
      Relation(
        firstId: firstId,
        secondId: secondId,
        lag: lag,
        coefficient: partial,
        pairs: a.length,
        split: split,
      ),
      twoSidedP(z),
    );
  }

  /// How much a day resembles the one before it, never below zero.
  static double _persistence(List<double> values) =>
      math.max(0, correlation(values.sublist(0, values.length - 1), values.sublist(1)));

  static RelationSplit? _split(
    List<LogicalDate> days,
    List<double> a,
    List<double> b,
    MeasureKind firstKind,
    MeasureKind secondKind,
  ) {
    final middle = medianOf(a);
    final top = a.reduce(math.max);
    // With many days at the very top, "more" is the top itself.
    bool isHigh(double value) => middle < top ? value > middle : value >= top;
    final high = <LogicalDate>[];
    final low = <LogicalDate>[];
    final highValues = <double>[];
    final lowValues = <double>[];
    for (var i = 0; i < a.length; i++) {
      (isHigh(a[i]) ? high : low).add(days[i]);
      (isHigh(a[i]) ? highValues : lowValues).add(b[i]);
    }
    if (high.length < _minVaried || low.length < _minVaried) return null;
    double centre(List<double> values) =>
        secondKind == MeasureKind.sum ? medianOf(values) : meanOf(values);
    return RelationSplit(
      isDone: firstKind == MeasureKind.done,
      high: centre(highValues),
      low: centre(lowValues),
      highDays: high,
      lowDays: low,
    );
  }
}
