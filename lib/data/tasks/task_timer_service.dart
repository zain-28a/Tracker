import '../../domain/models/entry.dart';
import '../../domain/models/field_value.dart';
import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/models/tracker.dart';
import '../../domain/tasks/tasks.dart';
import '../../domain/timer/timer_state.dart';
import '../services/entry_service.dart';
import '../services/service_context.dart';
import '../services/service_lanes.dart';
import '../services/timer_service.dart';
import '../services/undo_token.dart';
import 'task_lane.dart';
import 'task_repositories.dart';

/// Thrown by [TaskTimerService.start] when another task is being timed.
class TaskTimerBusyException implements Exception {
  /// Creates the error; [live] is the timer in the way.
  const TaskTimerBusyException(this.live);

  /// The timer that is already running or paused.
  final TaskTimer live;

  @override
  String toString() => 'TaskTimerBusyException: a timer is live for task ${live.taskId}';
}

/// The use cases on the live task timer and on the sessions it leaves.
/// Watch it with `TaskRepositories.timer.watch()` and show
/// `timer.elapsed(clock.now())`.
class TaskTimerService {
  /// Creates the service.
  const TaskTimerService(this._context, this._tasks, this._entries);

  final ServiceContext _context;
  final TaskRepositories _tasks;
  final EntryService _entries;

  /// Starts timing the task [taskId], or resumes its timer when it is
  /// already the live one.
  ///
  /// One timer runs at a time in the whole app: throws a
  /// [TimerBusyException] when a tracker is being timed, and a
  /// [TaskTimerBusyException] when another task is. Throws a
  /// [RecordNotFoundException] when there is no such open task.
  Future<TaskTimer> start(String taskId) => runInTaskLane(_tasks, () async {
    final task = await _tasks.tasks.get(taskId);
    if (task == null || !task.isOpen) throw RecordNotFoundException('open task', taskId);
    return _context.inLane(ServiceLane.timer, () async {
      final tracked = await _context.repositories.timer.get();
      if (tracked != null) throw TimerBusyException(tracked);
      final live = await _tasks.timer.get();
      if (live != null && live.taskId != taskId) throw TaskTimerBusyException(live);
      final now = _context.now();
      final timer =
          live?.resume(now) ??
          TaskTimer.start(
            id: _context.ids.newId(),
            taskId: taskId,
            now: now,
            logicalDay: _context.logicalDay,
          );
      if (!identical(timer, live)) await _tasks.timer.save(timer);
      return timer;
    });
  });

  /// Pauses the live timer. Does nothing when there is none or it is paused.
  Future<void> pause() => _change((timer) => timer.pause(_context.now()));

  /// Resumes the live timer. Does nothing when there is none or it runs.
  Future<void> resume() => _change((timer) => timer.resume(_context.now()));

  /// Throws the live timer away without keeping its time.
  Future<void> discard() => _context.inLane(ServiceLane.timer, _tasks.timer.clear);

  /// Ends the live timer and returns the stored session, or `null` when
  /// there was none or it ran for less than a second.
  ///
  /// When the task is linked to a tracker with a duration or time-range
  /// field, the session is logged there too, for the day it started in:
  /// as an entry of its own, or, in a "once a day" tracker, added to the
  /// day's entry. If the tracker is gone or archived only the session is
  /// kept.
  Future<TaskSession?> finish() => _context.inLane(ServiceLane.timer, () => _finish(null));

  /// [finish], but only when the live timer belongs to one of [taskIds].
  Future<TaskSession?> finishFor(Set<String> taskIds) =>
      _context.inLane(ServiceLane.timer, () => _finish(taskIds));

  Future<TaskSession?> _finish(Set<String>? only) async {
    final live = await _tasks.timer.get();
    if (live == null || (only != null && !only.contains(live.taskId))) return null;
    final now = _context.now();
    // Stop the count first. If the app is killed before the timer is
    // cleared, finishing again then yields the very same session.
    final stopped = live.pause(now);
    if (!identical(stopped, live)) await _tasks.timer.save(stopped);
    var session = stopped.finish(now);
    final task = await _tasks.tasks.get(live.taskId);
    if (task == null || session.elapsed == Duration.zero) {
      await _tasks.timer.clear();
      return null;
    }
    await _tasks.sessions.save(session);
    final entry = await _log(task, session);
    if (entry != null) {
      session = session.copyWith(entryId: entry.id);
      await _tasks.sessions.save(session);
    }
    await _tasks.timer.clear();
    return session;
  }

  Future<Entry?> _log(Task task, TaskSession session) async {
    final trackerId = task.trackerId;
    if (trackerId == null) return null;
    final tracker = await _context.repositories.trackers.get(trackerId);
    final field = tracker?.timerField;
    if (tracker == null || tracker.isDeleted || tracker.isArchived || field == null) return null;

    final value = TimerSession(
      trackerId: trackerId,
      fieldId: field.id,
      day: session.day,
      startedAt: session.startedAt,
      endedAt: session.endedAt,
      elapsed: session.elapsed,
    ).toValue(field.type);
    if (tracker.entryMode == EntryMode.many) {
      return _entries.log(
        id: session.id,
        trackerId: trackerId,
        values: <String, FieldValue>{field.id: value},
        at: session.endedAt,
        day: session.day,
      );
    }

    final logged = await _context.repositories.entries.inRange(
      session.day,
      session.day,
      trackerId: trackerId,
    );
    final sameDay = logged.where((entry) => !entry.isSkip).lastOrNull;
    // Already added by an earlier, interrupted finish.
    if (sameDay != null && sameInstant(sameDay.loggedAt, session.endedAt)) return sameDay;
    return _entries.log(
      trackerId: trackerId,
      values: <String, FieldValue>{field.id: addSession(sameDay?.values[field.id], value)},
      at: session.endedAt,
      day: session.day,
    );
  }

  /// [session] added to what a day already holds in the same field. Two
  /// durations add up. Two ranges become one from the earlier start to the
  /// later end, with the time between them counted as paused, so the total
  /// is right. Without a value of the same type the session stands alone.
  static FieldValue addSession(FieldValue? existing, FieldValue session) {
    switch ((existing, session)) {
      case (DurationValue(duration: final a), DurationValue(duration: final b)):
        return DurationValue(a + b);
      case (final TimeRangeValue a, final TimeRangeValue b):
        final start = a.start.isBefore(b.start) ? a.start : b.start;
        final end = a.end.isAfter(b.end) ? a.end : b.end;
        final gap = end.difference(start) - a.duration - b.duration;
        return TimeRangeValue(start: start, end: end, paused: gap.isNegative ? Duration.zero : gap);
      default:
        return session;
    }
  }

  /// Soft-deletes the session [sessionId] and returns the token that undoes
  /// it. The entry it was logged as goes and comes back with it; time added
  /// to a shared entry of a "once a day" tracker is left for the user to
  /// correct there.
  Future<UndoToken> deleteSession(String sessionId) async {
    final session = await _tasks.sessions.get(sessionId);
    if (session == null || session.isDeleted) {
      throw RecordNotFoundException('task session', sessionId);
    }
    await _tasks.sessions.softDelete(<String>[sessionId], _context.now());
    final entryUndo = session.ownsEntry ? await _entries.delete(session.entryId!) : null;
    return UndoToken(() async {
      await _tasks.sessions.restore(<String>[sessionId], _context.now());
      await entryUndo?.undo();
    });
  }

  Future<void> _change(TaskTimer Function(TaskTimer timer) change) =>
      _context.inLane(ServiceLane.timer, () async {
        final live = await _tasks.timer.get();
        if (live == null) return;
        final next = change(live);
        if (!identical(next, live)) await _tasks.timer.save(next);
      });
}
