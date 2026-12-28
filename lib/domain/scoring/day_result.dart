import '../../core/time/logical_day.dart';
import '../models/scoring_config.dart';
import 'goal_score.dart';

/// How one day of one tracker stands.
enum DayState {
  /// The tracker has no goal on this day, or did not exist yet, or was
  /// archived: the day is never scored.
  untracked,

  /// The tracker has a goal but this day is not one of its scheduled days.
  /// Anything logged is kept and shown, but does not enter adherence.
  unscheduled,

  /// The user marked the day skipped: left out of every average, and a
  /// streak passes over it.
  skipped,

  /// A scheduled day: its [DayResult.score] enters adherence.
  scheduled,
}

/// The outcome of one logical day for one tracker.
class DayResult {
  /// Creates a result.
  const DayResult({
    required this.day,
    required this.state,
    this.config,
    this.total,
    this.rawScore,
    this.entryCount = 0,
  });

  /// The day.
  final LogicalDate day;

  /// How the day stands.
  final DayState state;

  /// The rules the day was scored with: the snapshot of its latest entry,
  /// or the tracker's revision for that day. `null` when untracked for lack
  /// of any configuration.
  final ScoringConfig? config;

  /// The daily total of the primary field, or `null` when nothing was
  /// logged for it.
  final double? total;

  /// The goal score of [total] whatever the day's state, or `null` when
  /// there is no goal. A day with nothing logged has `0`.
  final double? rawScore;

  /// How many log entries the day has.
  final int entryCount;

  /// Whether the day is a scheduled day.
  bool get isScheduled => state == DayState.scheduled;

  /// The score that enters adherence: [rawScore] on a scheduled day,
  /// otherwise `null`.
  double? get score => isScheduled ? rawScore : null;

  /// Whether the day is scheduled and fully met.
  bool get isMet => isScheduled && rawScore != null && isMetScore(rawScore!);

  /// Whether anything was logged for the primary field.
  bool get hasData => total != null;
}

/// Where a `timesPerWeek` tracker stands in one week.
class WeekProgress {
  /// Creates the progress.
  const WeekProgress({
    required this.firstDay,
    required this.target,
    required this.done,
    required this.score,
  });

  /// The first day of the week.
  final LogicalDate firstDay;

  /// How many times the week asks for, after pro-rating (see `TrackerScorer`).
  final int target;

  /// How many days of the week fully met the goal. It may exceed [target].
  final int done;

  /// The week's score, 0 to 1: the scores of the best [target] days, summed
  /// and divided by [target]. `null` when [target] is zero.
  final double? score;

  /// Whether the week still needs more days.
  bool get isOpen => done < target;
}

/// A streak of met days.
class StreakResult {
  /// Creates a streak result.
  const StreakResult({required this.current, required this.longest});

  /// Consecutive scheduled days fully met, counting back from today.
  /// Skipped and unscheduled days are passed over, and today does not break
  /// the streak while it is still unmet.
  final int current;

  /// The longest such run so far.
  final int longest;
}

/// "26 of the last 30 days".
class RateResult {
  /// Creates a rate result.
  const RateResult({required this.met, required this.scheduled, required this.windowDays});

  /// Scheduled days in the window that were fully met.
  final int met;

  /// Scheduled days in the window (skipped and unscheduled days left out).
  final int scheduled;

  /// The length of the window in days.
  final int windowDays;

  /// [met] over [scheduled], or `null` when no day was scheduled.
  double? get fraction => scheduled == 0 ? null : met / scheduled;
}
