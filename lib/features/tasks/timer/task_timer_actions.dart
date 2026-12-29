import '../../../app/app_scope.dart';
import '../../../data/services/service_lanes.dart';
import '../../../data/services/services.dart';
import '../../../domain/models/models.dart';
import '../../../domain/tasks/tasks.dart';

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

/// Finishing and discarding the live task timer, both with undo, as
/// `TimerActions` does for trackers.
class TaskTimerActions {
  /// Creates the actions over [_services].
  const TaskTimerActions(this._services);

  final AppServices _services;

  /// Ends the live timer and keeps its time. `null` when there was none, or
  /// when it ran for less than a second.
  Future<TaskTimerFinish?> finish() async {
    final repositories = _services.repositories;
    final timer = await repositories.tasks.timer.get();
    if (timer == null) return null;
    final task = await repositories.tasks.tasks.get(timer.taskId);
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
    final session = await _services.tasks.timers.finish();
    if (session == null || task == null) return null;
    return TaskTimerFinish(
      session: session,
      task: task,
      undo: UndoToken(() async {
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
        await _restore(timer);
      }),
    );
  }

  /// Throws the live timer away. `null` when there was none. Undoing brings it
  /// back; if another timer has started meanwhile, the time is kept as a
  /// session instead, so it is never lost.
  Future<UndoToken?> discard() async {
    final timer = await _services.repositories.tasks.timer.get();
    if (timer == null) return null;
    await _services.tasks.timers.discard();
    final session = timer.finish(_services.clock.now().toUtc());
    return UndoToken(() async {
      if (await _restore(timer)) return;
      await _services.repositories.tasks.sessions.save(session);
    });
  }

  Future<bool> _restore(TaskTimer timer) =>
      runInLane(_services.repositories, ServiceLane.timer, () async {
        final repositories = _services.repositories;
        if (await repositories.timer.get() != null) return false;
        if (await repositories.tasks.timer.get() != null) return false;
        await repositories.tasks.timer.save(timer);
        return true;
      });
}
