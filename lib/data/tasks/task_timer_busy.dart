import '../../domain/tasks/tasks.dart';

/// Thrown when a timer is started while a task is being timed, whether the new
/// one is for another task or for a tracker: one timer runs at a time.
class TaskTimerBusyException implements Exception {
  /// Creates the error; [live] is the timer in the way.
  const TaskTimerBusyException(this.live);

  /// The timer that is already running or paused.
  final TaskTimer live;

  @override
  String toString() => 'TaskTimerBusyException: a timer is live for task ${live.taskId}';
}
