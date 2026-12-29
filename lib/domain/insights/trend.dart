import '../../core/time/logical_day.dart';
import '../scoring/scoring.dart';
import 'date_span.dart';
import 'stats.dart';

/// Where adherence is heading.
enum TrendDirection {
  /// Rising.
  up,

  /// Falling.
  down,

  /// Neither, as far as can be told.
  steady,
}

/// The adherence of a whole week.
class WeekPoint {
  /// Creates a point.
  const WeekPoint({required this.week, required this.value});

  /// The week.
  final DateSpan week;

  /// Its adherence, or `null` with too few days to tell.
  final double? value;
}

/// The run of the last weeks: whole weeks only, so that a week in progress
/// is never held against the finished ones.
class Trend {
  const Trend._(this.weeks, this.direction, this.change);

  /// Reads the last [count] whole weeks before [today].
  factory Trend.of(Iterable<TrackerScorer> scorers, LogicalDate today, {int count = 12}) {
    final list = scorers.toList();
    final thisWeek = DateSpan.weekOf(today).first;
    final weeks = <WeekPoint>[];
    for (var i = count; i >= 1; i--) {
      final week = DateSpan.weekOf(thisWeek.addDays(-7 * i));
      final days = <double>[
        for (final day in Adherence.series(list, week.first, week.last)) ?day.value,
      ];
      weeks.add(WeekPoint(week: week, value: days.length < minDays ? null : meanOf(days)));
    }
    return Trend.ofWeeks(weeks);
  }

  /// Judges [weeks], oldest first.
  factory Trend.ofWeeks(List<WeekPoint> weeks) {
    final x = <double>[];
    final y = <double>[];
    for (final (i, point) in weeks.indexed) {
      if (point.value case final value?) {
        x.add(i.toDouble());
        y.add(value);
      }
    }
    if (y.length < minWeeks) return Trend._(weeks, null, null);
    final change = medianSlope(x, y) * (x.last - x.first);
    final direction = change.abs() < minChange || trendP(y) > 0.05
        ? TrendDirection.steady
        : change > 0
        ? TrendDirection.up
        : TrendDirection.down;
    return Trend._(weeks, direction, change);
  }

  /// Days with something due that a week needs.
  static const int minDays = 3;

  /// Weeks needed before a direction is named.
  static const int minWeeks = 6;

  /// The smallest change over the whole run worth calling one.
  static const double minChange = 0.08;

  /// The weeks, oldest first.
  final List<WeekPoint> weeks;

  /// Where they are heading, or `null` with too few of them.
  final TrendDirection? direction;

  /// How far they moved from the first to the last along the median slope, or
  /// `null` with too few of them.
  final double? change;

  /// The weeks that have a value.
  int get known => weeks.where((week) => week.value != null).length;
}
