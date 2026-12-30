import '../models/models.dart';
import '../scoring/scoring.dart';
import 'date_span.dart';
import 'runs.dart';
import 'stats.dart';
import 'tracker_history.dart';

/// What a personal record is about.
enum RecordKind {
  /// The day with the largest total.
  bestDay,

  /// The logged day with the smallest total, for a tracker with a limit.
  lowestDay,

  /// The best week: a total, days done, a mean rating, or the adherence of
  /// all goals together.
  bestWeek,

  /// The longest run of met days.
  longestRun,

  /// The longest single session.
  longestSession,
}

/// The best the user has done at something.
class PersonalRecord {
  /// Creates a record.
  const PersonalRecord({
    required this.kind,
    required this.trackerId,
    required this.value,
    required this.span,
    this.entryId,
  });

  /// What it is about.
  final RecordKind kind;

  /// The tracker, or `null` when it is about all goals together.
  final String? trackerId;

  /// In the tracker's own measure: seconds, its unit, points or days. A
  /// session is in seconds, a run in days, overall adherence from 0 to 1.
  final double value;

  /// The days behind it.
  final DateSpan span;

  /// The entry behind it, for a session.
  final String? entryId;
}

/// Finds personal records. A record needs something to be compared with, so
/// each kind asks for a minimum of data. Of equal days the first one holds it.
abstract final class PersonalRecords {
  /// Logged days needed before one of them is the best.
  static const int minDays = 7;

  /// Weeks with data needed before one of them is the best.
  static const int minWeeks = 3;

  /// The shortest run worth keeping.
  static const int minRun = 3;

  /// Sessions needed before one of them is the longest.
  static const int minSessions = 5;

  /// The records of one tracker up to [today].
  static List<PersonalRecord> of(TrackerHistory history, LogicalDate today) {
    final first = history.scorer.firstDay;
    if (first == null || first.isAfter(today)) return const <PersonalRecord>[];
    final totals = history.totals(first, today);
    PersonalRecord record(RecordKind kind, double value, DateSpan span, {String? entryId}) =>
        PersonalRecord(
          kind: kind,
          trackerId: history.id,
          value: value,
          span: span,
          entryId: entryId,
        );
    return <PersonalRecord>[
      if (_day(history, totals, today) case (final kind, final day, final value)?)
        record(kind, value, DateSpan.day(day)),
      if (_week(history, totals) case (final span, final value)?)
        record(RecordKind.bestWeek, value, span),
      if (RunHistory.of(history.scorer, today).longest case final run? when run.length >= minRun)
        record(RecordKind.longestRun, run.length.toDouble(), run.span),
      if (_session(history, today) case (final entry, final seconds)?)
        record(RecordKind.longestSession, seconds, DateSpan.day(entry.day), entryId: entry.id),
    ];
  }

  /// The records of all goals together: the best week, and the longest run
  /// of days on which every goal was met.
  static List<PersonalRecord> overall(
    List<TrackerHistory> histories,
    LogicalDate today, {
    TrackerScorer? also,
  }) {
    final scorers = <TrackerScorer>[for (final history in histories) history.scorer, ?also];
    var span = spanOf(histories, today);
    final from = also?.firstDay;
    if (from != null && !from.isAfter(today) && (span == null || from.isBefore(span.first))) {
      span = DateSpan(from, today);
    }
    if (span == null) return const <PersonalRecord>[];
    DateSpan? best;
    var bestValue = 0.0;
    var weeks = 0;
    for (var week = DateSpan.weekOf(span.first); week.last.isBefore(today);) {
      final days = <double>[
        for (final day in Adherence.series(scorers, week.first, week.last)) ?day.value,
      ];
      if (days.length >= 4) {
        weeks++;
        final value = meanOf(days);
        if (value > bestValue) {
          best = week;
          bestValue = value;
        }
      }
      week = DateSpan(week.last.next, week.last.addDays(7));
    }
    final run = RunHistory.ofAll(scorers, span, today).longest;
    return <PersonalRecord>[
      if (best != null && weeks >= minWeeks)
        PersonalRecord(kind: RecordKind.bestWeek, trackerId: null, value: bestValue, span: best),
      if (run != null && run.length >= minRun)
        PersonalRecord(
          kind: RecordKind.longestRun,
          trackerId: null,
          value: run.length.toDouble(),
          span: run.span,
        ),
    ];
  }

  /// From the first day any of [histories] knows of to [today].
  static DateSpan? spanOf(Iterable<TrackerHistory> histories, LogicalDate today) {
    LogicalDate? first;
    for (final history in histories) {
      final day = history.scorer.firstDay;
      if (day != null && (first == null || day.isBefore(first))) first = day;
    }
    return first == null || first.isAfter(today) ? null : DateSpan(first, today);
  }

  static (RecordKind, LogicalDate, double)? _day(
    TrackerHistory history,
    Map<LogicalDate, double> totals,
    LogicalDate today,
  ) {
    if (history.measure != MeasureKind.sum || totals.length < minDays) return null;
    if (!history.wantsMore && !history.isLimit) return null;
    LogicalDate? best;
    for (final MapEntry(key: day, value: total) in totals.entries) {
      // Today's total can still grow past a low.
      if (history.isLimit && day == today) continue;
      if (best == null || (history.isLimit ? total < totals[best]! : total > totals[best]!)) {
        best = day;
      }
    }
    if (best == null || (!history.isLimit && totals[best]! <= 0)) return null;
    return (history.isLimit ? RecordKind.lowestDay : RecordKind.bestDay, best, totals[best]!);
  }

  static (DateSpan, double)? _week(TrackerHistory history, Map<LogicalDate, double> totals) {
    // A low week under a limit may only be a week without logging.
    if (!history.wantsMore && history.measure != MeasureKind.done) return null;
    final weeks = <DateSpan, List<double>>{};
    for (final MapEntry(key: day, value: total) in totals.entries) {
      (weeks[DateSpan.weekOf(day)] ??= <double>[]).add(total);
    }
    final isRating = history.measure == MeasureKind.rating;
    if (isRating) weeks.removeWhere((_, days) => days.length < 3);
    if (weeks.length < minWeeks) return null;
    (DateSpan, double)? best;
    for (final MapEntry(key: week, value: days) in weeks.entries) {
      final value = isRating ? meanOf(days) : days.fold<double>(0, (sum, day) => sum + day);
      if (value > 0 && (best == null || value > best.$2 + 1e-9)) best = (week, value);
    }
    return best;
  }

  static (Entry, double)? _session(TrackerHistory history, LogicalDate today) {
    if (!(history.type?.isTimed ?? false) || !history.wantsMore) return null;
    Entry? best;
    var longest = 0.0;
    var sessions = 0;
    for (final entry in history.entries) {
      if (entry.isSkip || entry.day.isAfter(today)) continue;
      final seconds = sessionSeconds(entry, history.tracker.primaryFieldId);
      if (seconds == null || seconds <= 0) continue;
      sessions++;
      if (seconds > longest || (seconds == longest && entry.day.isBefore(best!.day))) {
        best = entry;
        longest = seconds;
      }
    }
    return sessions < minSessions || best == null ? null : (best, longest);
  }

  /// The length of the session in [entry]'s field [fieldId], in seconds.
  static double? sessionSeconds(Entry entry, String fieldId) => switch (entry.values[fieldId]) {
    TimeRangeValue(:final duration) ||
    DurationValue(:final duration) => duration.inSeconds.toDouble(),
    _ => null,
  };
}
