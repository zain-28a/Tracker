import '../../core/time/logical_day.dart';
import '../models/json.dart';
import 'task_date.dart';

/// One step of a task. The order of steps is the order of `Task.subtasks`.
class Subtask {
  /// Creates a step.
  const Subtask({required this.id, required this.title, this.isDone = false});

  /// Reads a step written by [toJson].
  factory Subtask.read(JsonReader json) => Subtask(
    id: json.string('id'),
    title: json.string('title'),
    isDone: json.optBoolean('done') ?? false,
  );

  /// A UUID, unique within the task and across tasks.
  final String id;

  /// What the step is, as the user wrote it.
  final String title;

  /// Whether the step is ticked.
  final bool isDone;

  /// A copy with some values replaced.
  Subtask copyWith({String? title, bool? isDone}) =>
      Subtask(id: id, title: title ?? this.title, isDone: isDone ?? this.isDone);

  /// The step as JSON.
  JsonMap toJson() => <String, Object?>{'id': id, 'title': title, if (isDone) 'done': true};

  @override
  bool operator ==(Object other) =>
      other is Subtask && other.id == id && other.title == title && other.isDone == isDone;

  @override
  int get hashCode => Object.hash(id, title, isDone);
}

/// One time a task slipped from the day it was planned for.
class Postponement {
  /// Creates a record of a slip.
  const Postponement({required this.from, required this.to, required this.at, required this.day});

  /// Reads a postponement written by [toJson].
  factory Postponement.read(JsonReader json) {
    final to = json.optObject('to');
    return Postponement(
      from: TaskDate.read(json.object('from')),
      to: to == null ? null : TaskDate.read(to),
      at: json.instant('at'),
      day: json.date('day'),
    );
  }

  /// When the task was planned for.
  final TaskDate from;

  /// When it was moved to, or `null` when it was left without a day after
  /// its day had passed.
  final TaskDate? to;

  /// When the user moved it.
  final DateTime at;

  /// The logical day the user moved it on. Fixed at that moment, so a later
  /// change of the day start hour does not rewrite it.
  final LogicalDate day;

  /// Whether the planned day had begun when the task was moved. Moving a
  /// task ahead of its day is replanning and does not count against that
  /// day; moving it on the day, or later, does.
  bool get missedItsDay => !day.isBefore(from.date);

  /// The postponement as JSON.
  JsonMap toJson() => <String, Object?>{
    'from': from.toJson(),
    if (to != null) 'to': to!.toJson(),
    'at': instantToJson(at),
    'day': day.toString(),
  };

  @override
  bool operator ==(Object other) =>
      other is Postponement &&
      other.from == from &&
      other.to == to &&
      other.day == day &&
      sameInstant(other.at, at);

  @override
  int get hashCode => Object.hash(from, to, day, instantHash(at));
}

/// That a task was finished: when, for which day, and how well.
class TaskCompletion {
  /// Creates a completion. [quality] is 1 to 5, or `null` when not rated.
  const TaskCompletion({required this.at, required this.day, this.quality})
    : assert(quality == null || (quality >= minQuality && quality <= maxQuality));

  /// Reads a completion written by [toJson].
  factory TaskCompletion.read(JsonReader json) {
    final quality = json.optInteger('quality');
    if (quality != null && (quality < minQuality || quality > maxQuality)) {
      throw ModelFormatException('${json.path}.quality', 'expected 1 to 5');
    }
    return TaskCompletion(at: json.instant('at'), day: json.date('day'), quality: quality);
  }

  /// The lowest quality rating.
  static const int minQuality = 1;

  /// The highest quality rating.
  static const int maxQuality = 5;

  /// When the task was finished.
  final DateTime at;

  /// The logical day it was finished on, fixed at that moment.
  final LogicalDate day;

  /// How well it went, 1 to 5, or `null`.
  final int? quality;

  /// The same completion with another [quality]; `null` clears the rating.
  TaskCompletion rated(int? quality) => TaskCompletion(at: at, day: day, quality: quality);

  /// The completion as JSON.
  JsonMap toJson() => <String, Object?>{
    'at': instantToJson(at),
    'day': day.toString(),
    if (quality != null) 'quality': quality,
  };

  @override
  bool operator ==(Object other) =>
      other is TaskCompletion &&
      other.day == day &&
      other.quality == quality &&
      sameInstant(other.at, at);

  @override
  int get hashCode => Object.hash(day, quality, instantHash(at));
}

/// Where a repeating task stands in its series. Every occurrence is a task
/// of its own; this is what ties them together.
class TaskOccurrence {
  /// Creates a position in a series.
  const TaskOccurrence({
    required this.seriesId,
    required this.start,
    required this.date,
    this.minutes,
    this.followsDeadline = false,
  }) : assert(minutes == null || (minutes >= 0 && minutes < TaskDate.minutesPerDay));

  /// Reads an occurrence written by [toJson].
  factory TaskOccurrence.read(JsonReader json) {
    final minutes = json.optInteger('minutes');
    if (minutes != null && (minutes < 0 || minutes >= TaskDate.minutesPerDay)) {
      throw ModelFormatException('${json.path}.minutes', 'expected 0 to 1439');
    }
    return TaskOccurrence(
      seriesId: json.string('seriesId'),
      start: json.date('start'),
      date: json.date('date'),
      minutes: minutes,
      followsDeadline: json.optBoolean('followsDeadline') ?? false,
    );
  }

  /// A UUID shared by every occurrence of the series.
  final String seriesId;

  /// The date the rule is counted from.
  final LogicalDate start;

  /// The date the rule gave this occurrence. It stays put when the task is
  /// postponed, so a weekly task done two days late still returns on its
  /// own weekday.
  final LogicalDate date;

  /// The time of day the series plans its work for, in minutes from
  /// midnight, or `null`. Like [date] it stays put when this occurrence is
  /// postponed, dragged to another hour or taken out of the plan. A series
  /// that follows the deadline has none.
  final int? minutes;

  /// Whether the rule sets the deadline (rent due on the 1st) rather than
  /// the work date. The next occurrence of such a task arrives unplanned.
  final bool followsDeadline;

  /// The occurrence as JSON.
  JsonMap toJson() => <String, Object?>{
    'seriesId': seriesId,
    'start': start.toString(),
    'date': date.toString(),
    if (minutes != null) 'minutes': minutes,
    if (followsDeadline) 'followsDeadline': true,
  };

  @override
  bool operator ==(Object other) =>
      other is TaskOccurrence &&
      other.followsDeadline == followsDeadline &&
      other.seriesId == seriesId &&
      other.start == start &&
      other.date == date &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(seriesId, start, date, minutes, followsDeadline);
}
