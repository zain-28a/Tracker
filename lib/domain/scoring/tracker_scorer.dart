import '../../core/time/logical_day.dart';
import '../models/entry.dart';
import '../models/field.dart';
import '../models/goal.dart';
import '../models/schedule.dart';
import '../models/scoring_config.dart';
import '../models/tracker.dart';
import 'daily_total.dart';
import 'day_result.dart';
import 'goal_score.dart';

/// Scores the days of one tracker from its entries.
///
/// Build one per tracker from the tracker and its entries (deleted entries
/// are ignored), then ask it about days. Results are cached, so one scorer
/// can serve a whole screen.
///
/// **Which rules score a day.** A day that has entries is scored by the
/// snapshot of its most recently logged entry. A day with no entry is scored
/// by the tracker's revision in force that day (`Tracker.configOn`). The
/// tracker's present goal and schedule are never applied to the past.
///
/// **A scheduled day with nothing logged scores 0**, for every goal type,
/// including "at most": an unlogged day is unknown, not a success. To claim
/// a clean day on an inverse goal, log a zero.
///
/// **Days that are never scored:** days before the tracker's first revision,
/// days inside a pause (the tracker was archived), and days on which the
/// tracker had no goal.
///
/// **Schedules with fixed days** (daily, weekdays, every N days): a day is
/// scheduled when the schedule includes it.
///
/// **N times per week.** The user picks the days, so the rule decides
/// afterwards which days count:
///
/// 1. A week is seven logical days starting on [weekStart] (Sunday unless
///    told otherwise).
/// 2. The *candidate* days are the week's days on which the tracker was
///    scored with this schedule and that are not marked skipped.
/// 3. The week's *target* is N, pro-rated when fewer than seven days are
///    candidates (the tracker began mid-week, or days were skipped):
///    `round(N × candidates / 7)`, at most the number of candidates.
/// 4. Days with something logged are ranked by score, best first (earlier
///    day first on a tie). The best *target* of them are **scheduled** and
///    keep their scores. Further logged days are a bonus: unscheduled.
/// 5. If fewer than *target* days have something logged, the shortfall is
///    placed on the **last** empty candidate days of the week, which become
///    scheduled with score 0. Early in the week nothing is missed yet; a day
///    becomes a miss only when the target can no longer be reached without it.
/// 6. Every other day is unscheduled.
///
/// The **week's score** is the sum of the scheduled days' scores divided by
/// the target, which is exactly the mean that adherence takes over the
/// week's scheduled days. See [weekProgress].
class TrackerScorer {
  /// Creates a scorer for [tracker] over [entries] (other trackers' entries
  /// and deleted entries are ignored).
  TrackerScorer({
    required this.tracker,
    required Iterable<Entry> entries,
    this.weekStart = kWeekStart,
  }) : assert(weekStart >= DateTime.monday && weekStart <= DateTime.sunday) {
    for (final entry in entries) {
      if (entry.trackerId != tracker.id || entry.deletedAt != null) continue;
      if (entry.isSkip) {
        _skips.add(entry.day);
      } else {
        (_logs[entry.day] ??= <Entry>[]).add(entry);
      }
      if (_firstEntryDay == null || entry.day.isBefore(_firstEntryDay!)) {
        _firstEntryDay = entry.day;
      }
    }
  }

  /// The tracker being scored.
  final Tracker tracker;

  /// The weekday a week starts on, for `timesPerWeek`: 1 = Monday to
  /// 7 = Sunday.
  final int weekStart;

  final Map<LogicalDate, List<Entry>> _logs = <LogicalDate, List<Entry>>{};
  final Set<LogicalDate> _skips = <LogicalDate>{};
  final Map<LogicalDate, _Base> _bases = <LogicalDate, _Base>{};
  final Map<LogicalDate, DayResult> _results = <LogicalDate, DayResult>{};
  final Map<int, _Week> _weeks = <int, _Week>{};
  LogicalDate? _firstEntryDay;

  /// The first day the tracker can have a result for: the earlier of its
  /// first revision and its first entry. `null` when it has neither.
  LogicalDate? get firstDay {
    final first = tracker.history.isEmpty ? null : tracker.history.first.effectiveFrom;
    final entry = _firstEntryDay;
    if (first == null) return entry;
    if (entry == null) return first;
    return entry.isBefore(first) ? entry : first;
  }

  /// The log entries of [day], in the order they were logged.
  List<Entry> entriesOn(LogicalDate day) =>
      <Entry>[...?_logs[day]]..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));

  /// Whether [day] is marked skipped.
  bool isSkipped(LogicalDate day) => _skips.contains(day);

  /// The daily total of the primary field on [day], or `null` when nothing
  /// was logged for it.
  double? totalOn(LogicalDate day) => _base(day).total;

  /// How [day] stands: its state, total and score.
  DayResult on(LogicalDate day) => _results[day] ??= _resolve(day);

  /// The score of a scheduled [day] as if only the entries that pass
  /// [counted] had been logged, under the rules that score the whole day.
  /// With all of them it equals the day's score. See `dayCurve`.
  double scoreOf(LogicalDate day, bool Function(Entry entry) counted) {
    final base = _base(day);
    final config = base.config;
    // A day with nothing logged scores 0 from beginning to end.
    if (config == null || base.total == null) return 0;
    final total = dailyTotal(
      (_logs[day] ?? const <Entry>[]).where(counted),
      fieldId: config.primaryFieldId,
      type: config.primaryFieldType,
      dayStartHour: config.dayStartHour,
    );
    if (total != null) return configScore(config, total) ?? 0;
    final quantity = switch (config.primaryFieldType) {
      FieldType.timeRange || FieldType.duration || FieldType.number || FieldType.yesNo => true,
      _ => false,
    };
    return quantity && config.effectiveGoal.type == GoalType.atMost ? 1 : 0;
  }

  /// The results of every day from [first] to [last], both included.
  Iterable<DayResult> between(LogicalDate first, LogicalDate last) sync* {
    for (var day = first; !day.isAfter(last); day = day.next) {
      yield on(day);
    }
  }

  /// The tracker's own adherence over a period: the mean score of its
  /// scheduled days from [first] to [last]. `null` when none was scheduled.
  double? adherence(LogicalDate first, LogicalDate last) {
    var sum = 0.0;
    var count = 0;
    for (final result in between(first, last)) {
      final score = result.score;
      if (score == null) continue;
      sum += score;
      count++;
    }
    return count == 0 ? null : sum / count;
  }

  /// Whether the tracker still asks for something on [day]: a scheduled day
  /// not yet met, or any free day of a `timesPerWeek` week that still needs
  /// more days. The Today screen lists the trackers for which this is true
  /// (plus those already logged today).
  bool isDueOn(LogicalDate day) {
    final result = on(day);
    if (result.state == DayState.untracked || result.state == DayState.skipped) return false;
    if (result.isScheduled) return !result.isMet;
    final week = weekProgress(day);
    final raw = result.rawScore;
    return week != null && week.isOpen && !(raw != null && isMetScore(raw));
  }

  /// Where the week of [day] stands, for a tracker scheduled N times per
  /// week on that day. `null` for any other schedule.
  WeekProgress? weekProgress(LogicalDate day) {
    final base = _base(day);
    final times = base.timesPerWeek;
    if (times == null) return null;
    final week = _week(weekStartOf(day), times);
    return WeekProgress(
      firstDay: week.firstDay,
      target: week.target,
      done: week.done,
      score: week.target == 0 ? null : week.scoreSum / week.target,
    );
  }

  /// The first day of the week that holds [day].
  LogicalDate weekStartOf(LogicalDate day) => day.addDays(-((day.weekday - weekStart) % 7));

  /// The streak as of [today]: consecutive scheduled days fully met.
  /// Skipped and unscheduled days are bridged. Today does not break the
  /// streak while it is unmet, because the day is not over.
  StreakResult streak(LogicalDate today) {
    final first = firstDay;
    if (first == null || first.isAfter(today)) return const StreakResult(current: 0, longest: 0);
    var run = 0;
    var longest = 0;
    for (final result in between(first, today)) {
      if (!result.isScheduled) continue;
      if (result.isMet) {
        run++;
        if (run > longest) longest = run;
      } else if (result.day != today) {
        run = 0;
      }
    }
    return StreakResult(current: run, longest: longest);
  }

  /// How many of the scheduled days in the [days] days ending [today] were
  /// fully met: "26 of the last 30 days".
  RateResult rate(LogicalDate today, {int days = 30}) {
    var met = 0;
    var scheduled = 0;
    for (final result in between(today.addDays(1 - days), today)) {
      if (!result.isScheduled) continue;
      scheduled++;
      if (result.isMet) met++;
    }
    return RateResult(met: met, scheduled: scheduled, windowDays: days);
  }

  _Base _base(LogicalDate day) => _bases[day] ??= _computeBase(day);

  _Base _computeBase(LogicalDate day) {
    final logs = _logs[day] ?? const <Entry>[];
    ScoringConfig? config;
    Entry? latest;
    for (final entry in logs) {
      if (entry.snapshot == null) continue;
      if (latest == null || entry.loggedAt.isAfter(latest.loggedAt)) latest = entry;
    }
    if (latest != null) {
      config = latest.snapshot;
    } else {
      config = tracker.configOn(day);
    }
    if (config == null) return _Base(count: logs.length);
    final total = dailyTotal(
      logs,
      fieldId: config.primaryFieldId,
      type: config.primaryFieldType,
      dayStartHour: config.dayStartHour,
    );
    return _Base(
      config: config,
      total: total,
      raw: config.hasGoal ? (total == null ? 0 : configScore(config, total)) : null,
      skipped: _skips.contains(day),
      count: logs.length,
    );
  }

  DayResult _resolve(LogicalDate day) {
    final base = _base(day);
    DayResult result(DayState state) => DayResult(
      day: day,
      state: state,
      config: base.config,
      total: base.total,
      rawScore: base.raw,
      entryCount: base.count,
    );
    if (!base.isTracked) return result(DayState.untracked);
    if (base.skipped) return result(DayState.skipped);
    final schedule = base.config!.effectiveSchedule;
    final bool scheduled;
    if (schedule.type == ScheduleType.timesPerWeek) {
      scheduled = _week(weekStartOf(day), schedule.count).scheduled.contains(day);
    } else {
      scheduled = schedule.includes(day);
    }
    return result(scheduled ? DayState.scheduled : DayState.unscheduled);
  }

  _Week _week(LogicalDate firstDay, int times) =>
      _weeks[firstDay.key * 10 + times] ??= _allocate(firstDay, times);

  _Week _allocate(LogicalDate firstDay, int times) {
    final candidates = <LogicalDate>[
      for (var i = 0; i < 7; i++)
        if (_base(firstDay.addDays(i)).isCandidateFor(times)) firstDay.addDays(i),
    ];
    final target = (times * candidates.length / 7).round().clamp(0, candidates.length);
    final logged = <LogicalDate>[
      for (final day in candidates)
        if (_base(day).total != null) day,
    ];
    final empty = <LogicalDate>[
      for (final day in candidates)
        if (_base(day).total == null) day,
    ];
    logged.sort((a, b) {
      final byScore = _base(b).raw!.compareTo(_base(a).raw!);
      return byScore != 0 ? byScore : a.compareTo(b);
    });
    final counted = logged.take(target).toList();
    final shortfall = target - counted.length;
    final missed = shortfall > 0 ? empty.sublist(empty.length - shortfall) : const <LogicalDate>[];
    return _Week(
      firstDay: firstDay,
      target: target,
      scheduled: <LogicalDate>{...counted, ...missed},
      done: logged.where((day) => isMetScore(_base(day).raw!)).length,
      scoreSum: counted.fold<double>(0, (sum, day) => sum + _base(day).raw!),
    );
  }
}

/// A day before its schedule is applied.
class _Base {
  const _Base({this.config, this.total, this.raw, this.skipped = false, this.count = 0});

  final ScoringConfig? config;
  final double? total;
  final double? raw;
  final bool skipped;
  final int count;

  bool get isTracked => config != null && config!.hasGoal;

  int? get timesPerWeek {
    if (!isTracked) return null;
    final schedule = config!.effectiveSchedule;
    return schedule.type == ScheduleType.timesPerWeek ? schedule.count : null;
  }

  bool isCandidateFor(int times) => !skipped && timesPerWeek == times;
}

/// One allocated `timesPerWeek` week.
class _Week {
  const _Week({
    required this.firstDay,
    required this.target,
    required this.scheduled,
    required this.done,
    required this.scoreSum,
  });

  final LogicalDate firstDay;
  final int target;
  final Set<LogicalDate> scheduled;
  final int done;
  final double scoreSum;
}
