import '../../../app/app_scope.dart';
import '../../../data/services/service_lanes.dart';
import '../../../data/services/services.dart';
import '../../../domain/models/models.dart';
import '../../../domain/tasks/tasks.dart';
import 'live_timer.dart';

/// What finishing a task's timer produced.
class TaskTimerFinish {
  /// Bundles the outcome.
  const TaskTimerFinish({required this.session, required this.task, required this.undo});

  /// The time kept.
  final TaskSession session;

  /// The task it was spent on.
  final Task task;

  /// Takes the time back, in the linked tracker too, and lets the timer go on
  /// as if it had never been finished.
  final UndoToken undo;
}

/// Finishing and discarding the live timer of a task, both with undo, as
/// `TimerActions` does for trackers.
class TaskTimerActions {
  /// Creates the actions over [_services].
  const TaskTimerActions(this._services);

  final AppServices _services;

  /// Ends the timer of the task and keeps its time. `null` when there was none,
  /// or when it ran for less than a second.
  Future<TaskTimerFinish?> finish(String taskId) async {
    final repositories = _services.repositories;
    final timer = await repositories.tasks.timers.of(taskId);
    if (timer == null) return null;
    final task = await repositories.tasks.tasks.get(taskId);
    // A "once a day" tracker has the time added to its one entry, and a
    // skipped day loses its mark: keep both for the undo.
    final trackerId = task?.trackerId;
    final before = <String, Entry>{
      if (trackerId != null)
        for (final entry in await repositories.entries.inRange(
          timer.day,
          timer.day,
          trackerId: trackerId,
        ))
          entry.id: entry,
    };
    final session = await _services.tasks.timers.finish(taskId);
    if (session == null || task == null) return null;
    return TaskTimerFinish(
      session: session,
      task: task,
      undo: UndoToken(() async {
        // The task is being timed anew: its earlier time stays, not to be lost.
        if (!await _restore(timer)) return;
        await _services.tasks.timers.deleteSession(session.id);
        final entryId = session.entryId;
        if (entryId != null) {
          if (!session.ownsEntry) {
            final shared = before[entryId];
            await (shared == null
                ? _services.entryService.delete(entryId)
                : _services.entryService.revert(shared));
          }
          for (final entry in before.values) {
            if (entry.isSkip) await _services.entryService.restore(entry.id);
          }
        }
      }),
    );
  }

  /// Throws the timer of the task away. `null` when there was none. Undoing
  /// brings it back; if the task is being timed anew by then, the time is kept
  /// as a session instead, so it is never lost.
  Future<UndoToken?> discard(String taskId) async {
    final timer = await _services.repositories.tasks.timers.of(taskId);
    if (timer == null) return null;
    await _services.tasks.timers.discard(taskId);
    final session = timer.finish(_services.clock.now().toUtc());
    return UndoToken(() async {
      if (await _restore(timer)) return;
      await _services.repositories.tasks.sessions.save(session);
    });
  }

  Future<bool> _restore(TaskTimer timer) =>
      runInLane(_services.repositories, ServiceLane.timer, () async {
        final repo = _services.repositories.tasks.timers;
        if (await repo.of(timer.taskId) != null) return false;
        _services.frontTimer.show(LiveTaskTimer.idOf(timer.taskId));
        await repo.save(timer);
        return true;
      });
}
