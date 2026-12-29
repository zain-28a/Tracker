import '../../domain/models/entry.dart';
import '../../domain/models/field_value.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/timer/timer_state.dart';
import '../tasks/task_timer_busy.dart';
import 'entry_service.dart';
import 'service_context.dart';
import 'service_lanes.dart';

/// Thrown by [TimerService.start] when a timer is already live. Stage 1
/// runs one timer at a time: finish or discard it first.
class TimerBusyException implements Exception {
  /// Creates the error; [live] is the timer in the way.
  const TimerBusyException(this.live);

  /// The timer that is already running or paused.
  final TimerState live;

  @override
  String toString() => 'TimerBusyException: a timer is live for tracker ${live.trackerId}';
}

/// Thrown by [TimerService.start] when the tracker has no duration or
/// time-range field for a timer to fill.
class NoTimerFieldException implements Exception {
  /// Creates the error.
  const NoTimerFieldException(this.trackerId);

  /// The tracker concerned.
  final String trackerId;

  @override
  String toString() => 'NoTimerFieldException: tracker $trackerId has no timed field';
}

/// The use cases on the live timer. Watch it with
/// `repositories.timer.watch()` and show `state.elapsed(clock.now())`.
class TimerService {
  /// Creates the service.
  const TimerService(this._context, this._entries);

  final ServiceContext _context;
  final EntryService _entries;

  /// Starts a timer for the tracker. It fills [fieldId], or the tracker's
  /// `timerField` when none is given.
  ///
  /// One timer runs at a time in the whole app: throws a
  /// [TimerBusyException] when a tracker is being timed, and a
  /// [TaskTimerBusyException] when a task is.
  Future<TimerState> start(String trackerId, {String? fieldId}) =>
      _context.inLane(ServiceLane.timer, () => _start(trackerId, fieldId));

  Future<TimerState> _start(String trackerId, String? fieldId) async {
    final repo = _context.repositories.timer;
    final live = await repo.get();
    if (live != null) throw TimerBusyException(live);
    final timed = await _context.repositories.tasks.timer.get();
    if (timed != null) throw TaskTimerBusyException(timed);
    final tracker = await _context.repositories.trackers.get(trackerId);
    if (tracker == null || tracker.isDeleted) throw RecordNotFoundException('tracker', trackerId);
    final field = fieldId == null ? tracker.timerField : tracker.field(fieldId);
    if (field == null || !field.type.isTimed) throw NoTimerFieldException(trackerId);
    final state = TimerState.start(
      id: _context.ids.newId(),
      trackerId: trackerId,
      fieldId: field.id,
      now: _context.now(),
      logicalDay: _context.logicalDay,
    );
    await repo.save(state);
    return state;
  }

  /// Pauses the live timer. Does nothing when there is none or it is paused.
  Future<void> pause() => _change((state, now) => state.pause(now));

  /// Resumes the live timer. Does nothing when there is none or it runs.
  Future<void> resume() => _change((state, now) => state.resume(now));

  /// Throws the live timer away without logging anything.
  Future<void> discard() => _context.inLane(ServiceLane.timer, _context.repositories.timer.clear);

  /// Ends the live timer and logs the session as an entry, which it returns.
  ///
  /// The entry counts for the logical day the session **started** in, even
  /// if it ran past the day boundary. In a "once a day" tracker it replaces
  /// that day's value, as any second log does. Returns `null` when there is
  /// no live timer, or when its tracker or field no longer exists (the timer
  /// is cleared either way).
  ///
  /// The timer is cleared only after the entry is stored, and the entry
  /// takes the timer's id, so an app killed in between loses nothing and
  /// finishing again does not log the session twice.
  Future<Entry?> finish() => _context.inLane(ServiceLane.timer, _finish);

  Future<Entry?> _finish() async {
    final repo = _context.repositories.timer;
    final state = await repo.get();
    if (state == null) return null;
    final session = state.finish(_context.now());
    final tracker = await _context.repositories.trackers.get(session.trackerId);
    final field = tracker?.field(session.fieldId);
    if (tracker == null || tracker.isDeleted || field == null || !field.type.isTimed) {
      await repo.clear();
      return null;
    }
    final entry = await _entries.log(
      id: state.id,
      trackerId: session.trackerId,
      values: <String, FieldValue>{field.id: session.toValue(field.type)},
      at: session.endedAt,
      day: session.day,
    );
    await repo.clear();
    return entry;
  }

  Future<void> _change(TimerState Function(TimerState state, DateTime now) change) =>
      _context.inLane(ServiceLane.timer, () async {
        final repo = _context.repositories.timer;
        final state = await repo.get();
        if (state == null) return;
        final next = change(state, _context.now());
        if (!identical(next, state)) await repo.save(next);
      });
}
