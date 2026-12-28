import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../models/stored_record.dart';

/// A stretch of time spent on a task, from its timer. The sessions of a task
/// add up to its actual time.
class TaskSession implements StoredRecord {
  /// Creates a session.
  const TaskSession({
    required this.id,
    required this.taskId,
    required this.day,
    required this.startedAt,
    required this.endedAt,
    required this.elapsed,
    required this.createdAt,
    required this.updatedAt,
    this.entryId,
    this.deletedAt,
  });

  /// Reads a session written by [toJson].
  factory TaskSession.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return TaskSession(
      id: json.string('id'),
      taskId: json.string('taskId'),
      day: json.date('day'),
      startedAt: json.instant('startedAt'),
      endedAt: json.instant('endedAt'),
      elapsed: Duration(seconds: json.integer('elapsedSeconds')),
      entryId: json.optString('entryId'),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The task worked on.
  final String taskId;

  /// The logical day the session belongs to: the day it started in.
  final LogicalDate day;

  /// When the work began.
  final DateTime startedAt;

  /// When the work ended.
  final DateTime endedAt;

  /// The time that counts, pauses left out, to the second.
  final Duration elapsed;

  /// The entry this session was logged as in the task's tracker, or `null`
  /// when the task had none. It equals [id] when the entry holds this session
  /// alone; in a "once a day" tracker the day's entry is shared.
  final String? entryId;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether the tracker entry holds this session and nothing else.
  bool get ownsEntry => entryId == id;

  /// A copy with some values replaced. Pass `deletedAt: null` to restore.
  TaskSession copyWith({Object? entryId = unset, DateTime? updatedAt, Object? deletedAt = unset}) =>
      TaskSession(
        id: id,
        taskId: taskId,
        day: day,
        startedAt: startedAt,
        endedAt: endedAt,
        elapsed: elapsed,
        entryId: identical(entryId, unset) ? this.entryId : entryId as String?,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
      );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'taskId': taskId,
    'day': day.toString(),
    'startedAt': instantToJson(startedAt),
    'endedAt': instantToJson(endedAt),
    'elapsedSeconds': elapsed.inSeconds,
    if (entryId != null) 'entryId': entryId,
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is TaskSession &&
      other.id == id &&
      other.taskId == taskId &&
      other.day == day &&
      sameInstant(other.startedAt, startedAt) &&
      sameInstant(other.endedAt, endedAt) &&
      other.elapsed.inSeconds == elapsed.inSeconds &&
      other.entryId == entryId &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, taskId, elapsed.inSeconds, instantHash(updatedAt));
}
