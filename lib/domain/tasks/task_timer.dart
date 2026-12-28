import '../../core/time/logical_day.dart';
import '../models/json.dart';
import 'task_session.dart';

/// The live timer of a task: stored instants, not a counting process, so it
/// survives an app restart. It works as `TimerState` does for trackers: it
/// is running or paused, pausing twice is harmless, and the session belongs
/// to the logical day it **started** in.
class TaskTimer {
  /// Creates a timer from stored values. Use [TaskTimer.start] to begin.
  const TaskTimer({
    required this.id,
    required this.taskId,
    required this.day,
    required this.startedAt,
    this.accumulated = Duration.zero,
    this.runningSince,
    this.pausedAt,
  });

  /// Starts a timer at [now] for the task [taskId]. [id] becomes the id of
  /// the finished session.
  factory TaskTimer.start({
    required String id,
    required String taskId,
    required DateTime now,
    required LogicalDay logicalDay,
  }) => TaskTimer(
    id: id,
    taskId: taskId,
    day: logicalDay.dateOf(now),
    startedAt: now,
    runningSince: now,
  );

  /// Reads a timer written by [toJson].
  factory TaskTimer.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return TaskTimer(
      id: json.string('id'),
      taskId: json.string('taskId'),
      day: json.date('day'),
      startedAt: json.instant('startedAt'),
      accumulated: Duration(milliseconds: json.optInteger('accumulatedMs') ?? 0),
      runningSince: json.optInstant('runningSince'),
      pausedAt: json.optInstant('pausedAt'),
    );
  }

  /// A UUID; the session takes it over.
  final String id;

  /// The task being timed.
  final String taskId;

  /// The logical day the timer started in.
  final LogicalDate day;

  /// When the timer first started.
  final DateTime startedAt;

  /// Time counted in earlier runs, before the current one.
  final Duration accumulated;

  /// When the current run started, or `null` while paused.
  final DateTime? runningSince;

  /// When the timer was paused, or `null` while running.
  final DateTime? pausedAt;

  /// Whether time is being counted.
  bool get isRunning => runningSince != null;

  /// The time counted up to [now]; never negative, even when the device
  /// clock was set back.
  Duration elapsed(DateTime now) {
    final since = runningSince;
    if (since == null) return accumulated;
    final run = now.difference(since);
    return run.isNegative ? accumulated : accumulated + run;
  }

  /// Pauses at [now]. A paused timer is returned unchanged.
  TaskTimer pause(DateTime now) => isRunning
      ? TaskTimer(
          id: id,
          taskId: taskId,
          day: day,
          startedAt: startedAt,
          accumulated: elapsed(now),
          pausedAt: now,
        )
      : this;

  /// Resumes at [now]. A running timer is returned unchanged.
  TaskTimer resume(DateTime now) => isRunning
      ? this
      : TaskTimer(
          id: id,
          taskId: taskId,
          day: day,
          startedAt: startedAt,
          accumulated: accumulated,
          runningSince: now,
        );

  /// The session the timer amounts to when finished at [now]. A paused
  /// timer ended when it was paused.
  TaskSession finish(DateTime now) {
    var end = isRunning ? now : pausedAt ?? now;
    if (end.isBefore(startedAt)) end = startedAt;
    return TaskSession(
      id: id,
      taskId: taskId,
      day: day,
      startedAt: startedAt,
      endedAt: end,
      elapsed: Duration(seconds: elapsed(now).inSeconds),
      createdAt: now,
      updatedAt: now,
    );
  }

  /// The timer as JSON.
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'taskId': taskId,
    'day': day.toString(),
    'startedAt': instantToJson(startedAt),
    'accumulatedMs': accumulated.inMilliseconds,
    if (runningSince != null) 'runningSince': instantToJson(runningSince),
    if (pausedAt != null) 'pausedAt': instantToJson(pausedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is TaskTimer &&
      other.id == id &&
      other.taskId == taskId &&
      other.day == day &&
      other.accumulated == accumulated &&
      sameInstant(other.startedAt, startedAt) &&
      sameInstant(other.runningSince, runningSince) &&
      sameInstant(other.pausedAt, pausedAt);

  @override
  int get hashCode => Object.hash(id, taskId, accumulated, instantHash(runningSince));
}
