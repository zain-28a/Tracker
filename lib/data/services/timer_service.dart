import '../../domain/models/entry.dart';
import '../../domain/models/field_value.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/timer/timer_state.dart';
import 'entry_service.dart';
import 'service_context.dart';
import 'service_lanes.dart';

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

/// The use cases on the live timers of trackers. Any number run at a time, at
/// most one for each tracker (owner decision 61). Watch them with
/// `repositories.timers.watchAll()` and show `state.elapsed(clock.now())`.
class TimerService {
  /// Creates the service.
  const TimerService(this._context, this._entries);

  final ServiceContext _context;
  final EntryService _entries;

  /// Starts a timer for the tracker, or resumes its timer when it is being
  /// timed already. It fills [fieldId], or the tracker's `timerField` when
  /// none is given.
  Future<TimerState> start(String trackerId, {String? fieldId}) =>
      _context.inLane(ServiceLane.timer, () => _start(trackerId, fieldId));

  Future<TimerState> _start(String trackerId, String? fieldId) async {
    final repo = _context.repositories.timers;
    final tracker = await _context.repositories.trackers.get(trackerId);
    if (tracker == null || tracker.isDeleted) throw RecordNotFoundException('tracker', trackerId);
    final live = await repo.of(trackerId);
    if (live != null) {
      final running = live.resume(_context.now());
      if (!identical(running, live)) await repo.save(running);
      return running;
    }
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

  /// Pauses the timer of the tracker. Does nothing when it has none or it is
  /// paused.
  Future<void> pause(String trackerId) => _change(trackerId, (state, now) => state.pause(now));

  /// Resumes the timer of the tracker. Does nothing when it has none or it
  /// runs.
  Future<void> resume(String trackerId) => _change(trackerId, (state, now) => state.resume(now));

  /// Throws the timer of the tracker away without logging anything.
  Future<void> discard(String trackerId) =>
      _context.inLane(ServiceLane.timer, () => _context.repositories.timers.clear(trackerId));

  /// Ends the timer of the tracker and logs the session as an entry, which it
  /// returns. Other timers go on; time that two of them share counts in full
  /// for each.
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
  Future<Entry?> finish(String trackerId) =>
      _context.inLane(ServiceLane.timer, () => _finish(trackerId));

  Future<Entry?> _finish(String trackerId) async {
    final repo = _context.repositories.timers;
    final state = await repo.of(trackerId);
    if (state == null) return null;
    final session = state.finish(_context.now());
    final tracker = await _context.repositories.trackers.get(trackerId);
    final field = tracker?.field(session.fieldId);
    if (tracker == null || tracker.isDeleted || field == null || !field.type.isTimed) {
      await repo.clear(trackerId);
      return null;
    }
    final entry = await _entries.log(
      id: state.id,
      trackerId: trackerId,
      values: <String, FieldValue>{field.id: session.toValue(field.type)},
      at: session.endedAt,
      day: session.day,
    );
    await repo.clear(trackerId);
    return entry;
  }

  Future<void> _change(
    String trackerId,
    TimerState Function(TimerState state, DateTime now) change,
  ) => _context.inLane(ServiceLane.timer, () async {
    final repo = _context.repositories.timers;
    final state = await repo.of(trackerId);
    if (state == null) return;
    final next = change(state, _context.now());
    if (!identical(next, state)) await repo.save(next);
  });
}
