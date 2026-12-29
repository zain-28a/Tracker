import '../../core/time/logical_day.dart';
import '../models/stored_record.dart';
import '../tasks/tasks.dart';
import 'date_span.dart';

/// A finished task with what it was thought to take and what it took.
class EstimatedTask {
  /// Creates one.
  const EstimatedTask({required this.task, required this.estimate, required this.actual});

  /// The task.
  final Task task;

  /// What it was thought to take.
  final Duration estimate;

  /// The time logged on it.
  final Duration actual;

  /// Actual over estimated: above 1, it took longer.
  double get ratio => actual.inSeconds / estimate.inSeconds;
}

/// The tasks of some days: the plan against what happened.
class TaskInsight {
  const TaskInsight._({
    required this.span,
    required this.days,
    required this.finished,
    required this.slipped,
    required this.deadlinesKept,
    required this.deadlinesMissed,
    required this.estimated,
    required this.accuracy,
  });

  /// Reads [tasks] and [sessions] over [span] as things stand at [now];
  /// `null` when the span is still ahead.
  static TaskInsight? of(
    Iterable<Task> tasks,
    Iterable<TaskSession> sessions,
    DateSpan span, {
    required DateTime now,
    required LogicalDay rule,
  }) {
    final today = rule.dateOf(now);
    final past = span.upTo(today);
    if (past == null) return null;
    final live = tasks.where((task) => !task.isDeleted).toList();
    final spent = EstimateAccuracy.actualByTask(sessions);
    final finished = <Task>[];
    final slipped = <Task>[];
    final kept = <Task>[];
    final missed = <Task>[];
    final estimated = <EstimatedTask>[];
    for (final task in live) {
      final doneOn = task.completion?.day;
      if (doneOn != null && past.contains(doneOn)) {
        finished.add(task);
        final estimate = task.estimate;
        final actual = spent[task.id];
        if (estimate != null && estimate.inSeconds > 0 && actual != null && actual.inSeconds > 0) {
          estimated.add(EstimatedTask(task: task, estimate: estimate, actual: actual));
        }
      }
      if (TaskAdherence.plannedDays(task).any(
        (day) =>
            past.contains(day) && day.isBefore(today) && (doneOn == null || doneOn.isAfter(day)),
      )) {
        slipped.add(task);
      }
      final deadline = task.deadline;
      if (deadline == null || !past.contains(deadline.date)) continue;
      final end = deadline.endIn(rule);
      if (task.completion case final completion?) {
        (completion.at.isAfter(end) ? missed : kept).add(task);
      } else if (now.isAfter(end)) {
        missed.add(task);
      }
    }
    finished.sort((a, b) => a.completion!.at.compareTo(b.completion!.at));
    return TaskInsight._(
      span: past,
      days: TaskAdherence.series(live, past.first, past.last),
      finished: finished,
      slipped: slipped,
      deadlinesKept: kept,
      deadlinesMissed: missed,
      estimated: estimated,
      accuracy: EstimateAccuracy.of(estimated.map((e) => e.task), sessions),
    );
  }

  /// The days, up to today.
  final DateSpan span;

  /// The plan of each day.
  final List<TaskDayAdherence> days;

  /// Tasks finished in these days, planned or not, in the order they were.
  final List<Task> finished;

  /// Tasks that were not finished by the end of a day they were planned for.
  final List<Task> slipped;

  /// Tasks whose deadline fell in these days and was kept.
  final List<Task> deadlinesKept;

  /// Tasks whose deadline fell in these days and passed first.
  final List<Task> deadlinesMissed;

  /// Finished tasks with both an estimate and time logged on them.
  final List<EstimatedTask> estimated;

  /// The median of actual over estimated among [estimated].
  final EstimateAccuracy? accuracy;

  /// Tasks planned, once for each day they were planned for.
  int get planned => days.fold(0, (sum, day) => sum + day.planned);

  /// Planned tasks finished by the end of their day.
  int get finishedOnDay => days.fold(0, (sum, day) => sum + day.finished);

  /// The mean over the days that had a plan, or `null` without one.
  double? get adherence {
    final values = <double>[for (final day in days) ?day.value];
    return values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;
  }

  /// Deadlines that fell in these days and are settled.
  int get deadlines => deadlinesKept.length + deadlinesMissed.length;

  /// Whether there is anything to tell.
  bool get isEmpty => planned == 0 && finished.isEmpty && deadlines == 0;
}
