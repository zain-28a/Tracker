import '../../core/time/logical_day.dart';
import 'tracker_scorer.dart';

/// The overall adherence at one moment of a day.
class DayCurvePoint {
  /// Creates a point.
  const DayCurvePoint(this.at, this.value);

  /// The moment, in local time.
  final DateTime at;

  /// The adherence then, 0 to 1.
  final double value;
}

/// How the overall adherence of [day] built up, from the start of the day to
/// [now], or to its end once it is over. `null` when no tracker was scheduled.
///
/// The first point is the start of the day, the last one the end (or [now]),
/// and those between are the moments at which an entry changed the figure.
/// The last value is exactly `Adherence.ofDay`.
///
/// The score at a moment is the day's own scoring (the same trackers, the
/// same rules) applied to what had been logged by then:
///
/// * An entry counts from its `loggedAt`: the chosen time, or the end of a
///   time range.
/// * An **untimed** entry, whose `loggedAt` lies outside its day (logged for
///   another day without a time), is known to belong to the day but not when,
///   so it counts from the start. It draws no rise at a made up hour.
/// * An entry timed later than [now] counts at [now].
/// * A quantity with an upper limit is within it until the entries say
///   otherwise, so it starts at 100% and may fall. This holds only for a
///   tracker that did log that day: with nothing logged at all the day scores
///   0, and so does the whole line.
List<DayCurvePoint>? dayCurve(
  Iterable<TrackerScorer> scorers,
  LogicalDate day, {
  required LogicalDay logicalDay,
  required DateTime now,
}) {
  final scheduled = <TrackerScorer>[
    for (final scorer in scorers)
      if (scorer.on(day).isScheduled) scorer,
  ];
  if (scheduled.isEmpty) return null;
  final start = logicalDay.startOf(day);
  final dayEnd = logicalDay.endOf(day);
  var end = now.isBefore(dayEnd) ? now.toLocal() : dayEnd;
  if (end.isBefore(start)) end = start;

  DateTime momentOf(DateTime loggedAt) {
    if (loggedAt.isBefore(start) || loggedAt.isAfter(dayEnd)) return start;
    return loggedAt.isAfter(end) ? end : loggedAt.toLocal();
  }

  final moments = <DateTime>{
    start,
    for (final scorer in scheduled)
      for (final entry in scorer.entriesOn(day)) momentOf(entry.loggedAt),
    end,
  }.toList()..sort();

  double valueAt(DateTime moment) {
    var sum = 0.0;
    for (final scorer in scheduled) {
      sum += scorer.scoreOf(day, (entry) => !momentOf(entry.loggedAt).isAfter(moment));
    }
    return sum / scheduled.length;
  }

  final points = <DayCurvePoint>[DayCurvePoint(start, valueAt(start))];
  for (final moment in moments.skip(1)) {
    final value = valueAt(moment);
    final moved = (value - points.last.value).abs() > 1e-9;
    final last = moment == end;
    if (moved || last) points.add(DayCurvePoint(moment, value));
  }
  return points;
}
