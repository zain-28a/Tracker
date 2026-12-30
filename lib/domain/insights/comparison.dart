import '../../core/time/logical_day.dart';
import '../scoring/scoring.dart';
import '../tasks/tasks.dart';
import 'date_span.dart';
import 'stats.dart';
import 'tracker_history.dart';

/// One tracker over some days.
class TrackerSpan {
  const TrackerSpan._({
    required this.adherence,
    required this.met,
    required this.scheduled,
    required this.skipped,
    required this.entryCount,
    required this.total,
    required this.daily,
    required this.loggedDays,
    required this.goals,
  });

  /// Reads [history] over [span], which must not run past today.
  factory TrackerSpan.of(TrackerHistory history, DateSpan span) {
    final values = <double>[];
    final goals = <ScoringRule>{};
    var met = 0;
    var scheduled = 0;
    var skipped = 0;
    var entries = 0;
    for (final day in history.scorer.between(span.first, span.last)) {
      entries += day.entryCount;
      if (day.state == DayState.skipped) skipped++;
      if (day.isScheduled) {
        scheduled++;
        if (day.isMet) met++;
        goals.add((day.config!.effectiveGoal, day.config!.effectiveSchedule));
      }
      if (history.totalOn(day.day) case final total?) values.add(total);
    }
    final adds = history.measure == MeasureKind.sum || history.measure == MeasureKind.done;
    return TrackerSpan._(
      adherence: history.scorer.adherence(span.first, span.last),
      met: met,
      scheduled: scheduled,
      skipped: skipped,
      entryCount: entries,
      total: adds && values.isNotEmpty ? values.fold<double>(0, (a, b) => a + b) : null,
      daily: values.isEmpty ? null : meanOf(values),
      loggedDays: values.length,
      goals: goals,
    );
  }

  /// Mean score of the scheduled days, or `null` when there was none.
  final double? adherence;

  /// Scheduled days on which the goal was met.
  final int met;

  /// Scheduled days.
  final int scheduled;

  /// Days the user marked as skipped.
  final int skipped;

  /// Entries logged.
  final int entryCount;

  /// The sum, for amounts that add up and for days done; else `null`.
  final double? total;

  /// The mean of the days with a value, or `null` when there was none.
  final double? daily;

  /// How many days had a value.
  final int loggedDays;

  /// The goals and schedules that were in force.
  final Set<ScoringRule> goals;
}

/// A goal and the days it was due.
typedef ScoringRule = (Object goal, Object schedule);

/// Everything over some days.
class SpanSummary {
  const SpanSummary._({
    required this.span,
    required this.adherence,
    required this.scoredDays,
    required this.trackers,
    required this.tasks,
  });

  /// Reads [histories] and [tasks] over [span], cut off at [today]; `null`
  /// when all of it is still ahead.
  static SpanSummary? of(
    List<TrackerHistory> histories,
    DateSpan span,
    LogicalDate today, {
    Iterable<Task> tasks = const <Task>[],
    TrackerScorer? also,
  }) {
    final past = span.upTo(today);
    if (past == null) return null;
    final days = Adherence.series(
      <TrackerScorer>[for (final h in histories) h.scorer, ?also],
      past.first,
      past.last,
    ).where((day) => day.value != null);
    return SpanSummary._(
      span: past,
      adherence: days.isEmpty ? null : meanOf(days.map((day) => day.value!)),
      scoredDays: days.length,
      trackers: <String, TrackerSpan>{
        for (final history in histories) history.id: TrackerSpan.of(history, past),
      },
      tasks: TaskAdherence.series(tasks, past.first, past.last),
    );
  }

  /// The days, up to today.
  final DateSpan span;

  /// Overall adherence, or `null` when nothing was due.
  final double? adherence;

  /// Days on which something was due.
  final int scoredDays;

  /// Each tracker by its id.
  final Map<String, TrackerSpan> trackers;

  /// The plan of each day.
  final List<TaskDayAdherence> tasks;

  /// Tasks planned, counted once for each day they were planned for.
  int get plannedTasks => tasks.fold(0, (sum, day) => sum + day.planned);

  /// Planned tasks finished on their day.
  int get finishedTasks => tasks.fold(0, (sum, day) => sum + day.finished);
}

/// One tracker in two periods.
class TrackerChange {
  /// Creates a change.
  const TrackerChange({required this.history, required this.from, required this.to});

  /// The tracker.
  final TrackerHistory history;

  /// The earlier or first chosen period.
  final TrackerSpan from;

  /// The other one.
  final TrackerSpan to;

  /// How far adherence moved, or `null` when one side has none.
  double? get adherence =>
      from.adherence == null || to.adherence == null ? null : to.adherence! - from.adherence!;

  /// How far the mean of a logged day moved, or `null`.
  double? get daily => from.daily == null || to.daily == null ? null : to.daily! - from.daily!;

  /// Whether the goal or its days differ between the two, so that a change in
  /// adherence may come from the goal itself.
  bool get goalChanged =>
      from.goals.isNotEmpty &&
      to.goals.isNotEmpty &&
      (from.goals.length != to.goals.length || !from.goals.containsAll(to.goals));
}

/// Any two periods beside each other.
class PeriodComparison {
  const PeriodComparison._(this.from, this.to, this.trackers);

  /// Compares [from] with [to]; `null` when either is still ahead.
  static PeriodComparison? of(
    List<TrackerHistory> histories, {
    required DateSpan from,
    required DateSpan to,
    required LogicalDate today,
    Iterable<Task> tasks = const <Task>[],
    TrackerScorer? also,
  }) {
    final a = SpanSummary.of(histories, from, today, tasks: tasks, also: also);
    final b = SpanSummary.of(histories, to, today, tasks: tasks, also: also);
    if (a == null || b == null) return null;
    final changes = <TrackerChange>[
      for (final history in histories)
        if (TrackerChange(
              history: history,
              from: a.trackers[history.id]!,
              to: b.trackers[history.id]!,
            )
            case final change
            when change.from.entryCount + change.to.entryCount > 0 ||
                change.from.scheduled + change.to.scheduled > 0)
          change,
    ]..sort((x, y) => (y.adherence?.abs() ?? -1).compareTo(x.adherence?.abs() ?? -1));
    return PeriodComparison._(a, b, changes);
  }

  /// The first period.
  final SpanSummary from;

  /// The second period.
  final SpanSummary to;

  /// The trackers seen in either, the largest change in adherence first.
  final List<TrackerChange> trackers;

  /// How far overall adherence moved, or `null` when one side has none.
  double? get adherence =>
      from.adherence == null || to.adherence == null ? null : to.adherence! - from.adherence!;

  /// Whether both hold as many days, so that totals can be compared too.
  bool get sameLength => from.span.length == to.span.length;
}
