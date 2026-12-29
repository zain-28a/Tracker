import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import '../models/field.dart';
import '../models/field_value.dart';
import '../models/json.dart';
import '../models/stored_record.dart';
import '../models/tracker.dart';

/// The live timer of a tracker: a stored start timestamp, not a counting process.
///
/// Nothing ticks while the app is closed. The elapsed time is worked out
/// from the stored instants and the clock whenever it is asked for, which is
/// why a timer survives an app restart.
///
/// The state machine has two states, **running** and **paused**:
///
/// * [TimerState.start] creates a running timer.
/// * [pause] moves running to paused, [resume] moves paused to running.
///   Pausing a paused timer or resuming a running one changes nothing, so a
///   double tap is harmless.
/// * [finish] ends either state and returns the [TimerSession] to log.
/// * Discarding is deleting the stored state (`TimerRepository.clear`).
///
/// **Day boundary rule:** a session belongs to the logical day it started
/// in. [day] is fixed at the start; a session begun at 04:50 and finished at
/// 06:10 counts, whole, for the day that ended at 05:00.
class TimerState implements StoredRecord {
  /// Creates a state from stored values. Use [TimerState.start] to begin.
  const TimerState({
    required this.id,
    required this.trackerId,
    required this.fieldId,
    required this.day,
    required this.startedAt,
    required this.createdAt,
    required this.updatedAt,
    this.accumulated = Duration.zero,
    this.runningSince,
    this.pausedAt,
    this.deletedAt,
  });

  /// Starts a timer now for the field [fieldId] of the tracker [trackerId].
  factory TimerState.start({
    required String id,
    required String trackerId,
    required String fieldId,
    required DateTime now,
    required LogicalDay logicalDay,
  }) => TimerState(
    id: id,
    trackerId: trackerId,
    fieldId: fieldId,
    day: logicalDay.dateOf(now),
    startedAt: now,
    runningSince: now,
    createdAt: now,
    updatedAt: now,
  );

  /// Reads a state written by [toJson].
  factory TimerState.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return TimerState(
      id: json.string('id'),
      trackerId: json.string('trackerId'),
      fieldId: json.string('fieldId'),
      day: json.date('day'),
      startedAt: json.instant('startedAt'),
      accumulated: Duration(milliseconds: json.optInteger('accumulatedMs') ?? 0),
      runningSince: json.optInstant('runningSince'),
      pausedAt: json.optInstant('pausedAt'),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The tracker being timed.
  final String trackerId;

  /// The duration or time-range field the session will fill.
  final String fieldId;

  /// The logical day the session belongs to: the day it started in.
  final LogicalDate day;

  /// When the session first started.
  final DateTime startedAt;

  /// Time counted in earlier runs, before the current one.
  final Duration accumulated;

  /// When the current run started, or `null` while paused.
  final DateTime? runningSince;

  /// When the timer was paused, or `null` while running.
  final DateTime? pausedAt;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether time is being counted.
  bool get isRunning => runningSince != null;

  /// Whether the timer is paused.
  bool get isPaused => !isRunning;

  /// Whether the timer can fill [tracker], its own: it is in use and still has
  /// the field.
  bool canGoOnIn(Tracker tracker) =>
      !tracker.isDeleted && !tracker.isArchived && (tracker.field(fieldId)?.type.isTimed ?? false);

  /// The time counted up to [now]. If the device clock was set back past
  /// the start of the current run, that run counts as zero, never negative.
  Duration elapsed(DateTime now) {
    final since = runningSince;
    if (since == null) return accumulated;
    final run = now.difference(since);
    return run.isNegative ? accumulated : accumulated + run;
  }

  /// The time counted up to the present moment of [clock].
  Duration elapsedAt(Clock clock) => elapsed(clock.now());

  /// Pauses at [now]. A paused timer is returned unchanged.
  TimerState pause(DateTime now) {
    if (isPaused) return this;
    return _copy(accumulated: elapsed(now), runningSince: null, pausedAt: now, updatedAt: now);
  }

  /// Resumes at [now]. A running timer is returned unchanged.
  TimerState resume(DateTime now) {
    if (isRunning) return this;
    return _copy(accumulated: accumulated, runningSince: now, pausedAt: null, updatedAt: now);
  }

  /// Ends the session at [now]. A paused session ended when it was paused.
  TimerSession finish(DateTime now) {
    var end = isRunning ? now : pausedAt ?? now;
    if (end.isBefore(startedAt)) end = startedAt;
    final counted = elapsed(now);
    final span = end.difference(startedAt);
    return TimerSession(
      trackerId: trackerId,
      fieldId: fieldId,
      day: day,
      startedAt: startedAt,
      endedAt: end,
      elapsed: counted > span ? span : counted,
    );
  }

  TimerState _copy({
    required Duration accumulated,
    required DateTime? runningSince,
    required DateTime? pausedAt,
    required DateTime updatedAt,
  }) => TimerState(
    id: id,
    trackerId: trackerId,
    fieldId: fieldId,
    day: day,
    startedAt: startedAt,
    accumulated: accumulated,
    runningSince: runningSince,
    pausedAt: pausedAt,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'trackerId': trackerId,
    'fieldId': fieldId,
    'day': day.toString(),
    'startedAt': instantToJson(startedAt),
    'accumulatedMs': accumulated.inMilliseconds,
    'runningSince': instantToJson(runningSince),
    'pausedAt': instantToJson(pausedAt),
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is TimerState &&
      other.id == id &&
      other.trackerId == trackerId &&
      other.fieldId == fieldId &&
      other.day == day &&
      sameInstant(other.startedAt, startedAt) &&
      other.accumulated.inMilliseconds == accumulated.inMilliseconds &&
      sameInstant(other.runningSince, runningSince) &&
      sameInstant(other.pausedAt, pausedAt) &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, trackerId, instantHash(updatedAt));
}

/// A finished timer session, ready to become an entry.
class TimerSession {
  /// Creates a session.
  const TimerSession({
    required this.trackerId,
    required this.fieldId,
    required this.day,
    required this.startedAt,
    required this.endedAt,
    required this.elapsed,
  });

  /// The tracker that was timed.
  final String trackerId;

  /// The field to fill.
  final String fieldId;

  /// The logical day the session belongs to: the day it started in.
  final LogicalDate day;

  /// When the session started.
  final DateTime startedAt;

  /// When the session ended.
  final DateTime endedAt;

  /// The time counted, pauses left out.
  final Duration elapsed;

  /// The time spent paused between [startedAt] and [endedAt].
  Duration get paused {
    final gap = endedAt.difference(startedAt) - elapsed;
    return gap.isNegative ? Duration.zero : gap;
  }

  /// The session as a value for a field of [type]: a duration, or a time
  /// range that remembers its pauses. Throws for a type a timer cannot fill.
  FieldValue toValue(FieldType type) => switch (type) {
    FieldType.duration => DurationValue(Duration(seconds: elapsed.inSeconds)),
    FieldType.timeRange => TimeRangeValue(
      start: startedAt,
      end: endedAt,
      paused: Duration(seconds: paused.inSeconds),
    ),
    _ => throw ArgumentError.value(type, 'type', 'A timer fills durations and time ranges only'),
  };
}
