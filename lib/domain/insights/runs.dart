import '../../core/time/logical_day.dart';
import '../scoring/scoring.dart';
import 'date_span.dart';
import 'stats.dart';

/// Scheduled days in a row on which the goal was met.
class Run {
  /// Creates a run.
  const Run({required this.span, required this.length});

  /// From its first met day to its last.
  final DateSpan span;

  /// How many days were met. Days that were skipped or not scheduled lie
  /// inside [span] without being counted.
  final int length;
}

/// Scheduled days in a row on which the goal was not met, after it had been.
class Miss {
  /// Creates a miss.
  const Miss({required this.span, required this.length, required this.returnedOn});

  /// From the first missed day to the last.
  final DateSpan span;

  /// How many scheduled days were missed.
  final int length;

  /// The day the goal was met again, or `null` while it has not been.
  final LogicalDate? returnedOn;
}

/// How soon the user comes back after missing a day.
class Recovery {
  /// Creates the figures.
  const Recovery({required this.misses, required this.atNextChance, required this.medianMissed});

  /// How many misses were followed by a return.
  final int misses;

  /// How many of them lasted one scheduled day only.
  final int atNextChance;

  /// The median number of scheduled days missed before returning.
  final double medianMissed;

  /// The share that lasted one day only.
  double get share => atNextChance / misses;
}

/// The runs and misses of one tracker, or of all goals together.
class RunHistory {
  const RunHistory._(this.runs, this.misses, this.isRunning, this._fixedDays);

  /// Reads the scheduled days of [scorer] up to [today]. Today is not a miss
  /// while it can still be met.
  factory RunHistory.of(TrackerScorer scorer, LogicalDate today) {
    final first = scorer.firstDay;
    if (first == null || first.isAfter(today)) {
      return const RunHistory._(<Run>[], <Miss>[], false, true);
    }
    final results = scorer.between(first, today).toList();
    return RunHistory._read(
      <(LogicalDate, bool)>[
        for (final result in results)
          if (result.isScheduled) (result.day, result.isMet),
      ],
      today,
      // With "N times a week" the missed days are assigned afterwards, so how
      // soon the user came back cannot be read from them.
      fixedDays: scorer.tracker.schedule?.hasFixedDays ?? true,
    );
  }

  /// Reads the days on which every scheduled goal was met.
  factory RunHistory.ofAll(Iterable<TrackerScorer> scorers, DateSpan span, LogicalDate today) =>
      RunHistory._read(<(LogicalDate, bool)>[
        for (final day in Adherence.series(scorers, span.first, span.last))
          if (day.value case final value?) (day.day, isMetScore(value)),
      ], today);

  factory RunHistory._read(
    List<(LogicalDate, bool)> days,
    LogicalDate today, {
    bool fixedDays = true,
  }) {
    final runs = <Run>[];
    final misses = <Miss>[];
    LogicalDate? start;
    LogicalDate? end;
    var length = 0;
    var met = false;
    void close({LogicalDate? returnedOn}) {
      if (length == 0) return;
      final span = DateSpan(start!, end!);
      if (met) {
        runs.add(Run(span: span, length: length));
      } else if (runs.isNotEmpty) {
        misses.add(Miss(span: span, length: length, returnedOn: returnedOn));
      }
      length = 0;
    }

    for (final (day, isMet) in days) {
      if (!isMet && day == today) continue;
      if (length > 0 && isMet != met) close(returnedOn: isMet ? day : null);
      if (length == 0) start = day;
      met = isMet;
      end = day;
      length++;
    }
    final isRunning = met && length > 0;
    close();
    return RunHistory._(runs, misses, isRunning, fixedDays);
  }

  /// Every run, oldest first.
  final List<Run> runs;

  /// Every miss, oldest first.
  final List<Miss> misses;

  /// Whether the last run is still going.
  final bool isRunning;

  final bool _fixedDays;

  /// Fewer returns than this say nothing about a habit.
  static const int minMisses = 3;

  /// The run that is still going, or `null`.
  Run? get current => isRunning ? runs.last : null;

  /// The longest run; the earliest of equal ones.
  Run? get longest {
    Run? best;
    for (final run in runs) {
      if (best == null || run.length > best.length) best = run;
    }
    return best;
  }

  /// How soon the user returns after a miss, or `null` without enough of them.
  Recovery? get recovery {
    if (!_fixedDays) return null;
    final closed = misses.where((miss) => miss.returnedOn != null).toList();
    if (closed.length < minMisses) return null;
    return Recovery(
      misses: closed.length,
      atNextChance: closed.where((miss) => miss.length == 1).length,
      medianMissed: medianOf(closed.map((miss) => miss.length.toDouble())),
    );
  }
}
