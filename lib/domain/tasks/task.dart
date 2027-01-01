import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../models/stored_record.dart';
import '../recurrence/recurrence.dart';
import '../reminders/reminder_times.dart';
import 'task_date.dart';
import 'task_parts.dart';

/// How much a task matters, lowest first.
enum TaskPriority {
  /// Not set.
  none,

  /// Low.
  low,

  /// Medium.
  medium,

  /// High.
  high,
}

/// Something to do.
///
/// **The plan.** [workDate] is the day the user means to work on the task,
/// and it *is* the plan: a task is in a day's plan exactly when its work date
/// is that day. When the day passes unfinished the date stays where it is
/// until the user answers for it (see `TaskTriage`); nothing moves a task
/// silently. [deadline] is separate: when the task must be done.
///
/// **What the service keeps.** [postponements], [completion] and
/// [occurrence] are bookkeeping written by `TaskService`. An editor changes
/// the other fields and saves.
class Task implements StoredRecord {
  /// Creates a task. New ones start from `TaskService.draft`.
  const Task({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.note = '',
    this.listId,
    this.tags = const <String>[],
    this.priority = TaskPriority.none,
    this.workDate,
    this.deadline,
    this.estimate,
    this.subtasks = const <Subtask>[],
    this.recurrence,
    this.occurrence,
    this.reminders = const <int>[],
    this.trackerId,
    this.postponements = const <Postponement>[],
    this.completion,
    this.deletedAt,
  });

  /// Reads a task written by [toJson].
  factory Task.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    T? optional<T>(String key, T Function(JsonReader reader) read) {
      final object = json.optObject(key);
      return object == null ? null : read(object);
    }

    final estimate = json.optInteger('estimateSeconds');
    return Task(
      id: json.string('id'),
      title: json.string('title'),
      note: json.optString('note') ?? '',
      listId: json.optString('listId'),
      tags: json.strings('tags'),
      priority: json.has('priority')
          ? json.enumValue('priority', TaskPriority.values)
          : TaskPriority.none,
      workDate: optional('workDate', TaskDate.read),
      deadline: optional('deadline', TaskDate.read),
      estimate: estimate == null ? null : Duration(seconds: estimate),
      subtasks: json.objects('subtasks', Subtask.read),
      recurrence: optional('recurrence', Recurrence.read),
      occurrence: optional('occurrence', TaskOccurrence.read),
      reminders: ReminderTimes.normalise(ReminderTimes.read(json)),
      trackerId: json.optString('trackerId'),
      postponements: json.objects('postponements', Postponement.read),
      completion: optional('completion', TaskCompletion.read),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// What to do, as the user wrote it.
  final String title;

  /// Free text; empty when there is none.
  final String note;

  /// The `TaskList` the task is in, or `null`. A list that was deleted is
  /// still named here, so restoring it brings its tasks back; until then
  /// show the task as having no list.
  final String? listId;

  /// The tags, without `#`, in the order they were added.
  final List<String> tags;

  /// How much the task matters.
  final TaskPriority priority;

  /// When the user will work on it: the day whose plan it is in.
  final TaskDate? workDate;

  /// When it must be done.
  final TaskDate? deadline;

  /// How long the user thinks it takes, to the second.
  final Duration? estimate;

  /// The steps, in order.
  final List<Subtask> subtasks;

  /// How the task repeats, or `null`.
  final Recurrence? recurrence;

  /// The task's place in its series; set exactly when [recurrence] is.
  final TaskOccurrence? occurrence;

  /// How many minutes before to remind, smallest first. They count back from
  /// the work date, or from the deadline without one.
  final List<int> reminders;

  /// The tracker that time spent on this task is also logged to.
  final String? trackerId;

  /// Every time the task slipped, oldest first.
  final List<Postponement> postponements;

  /// Set once the task is finished.
  final TaskCompletion? completion;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether the task is finished.
  bool get isDone => completion != null;

  /// Whether the task is still to be done: not finished and not deleted.
  bool get isOpen => !isDone && !isDeleted;

  /// How many times the task slipped: the number shown beside it.
  int get postponementCount => postponements.length;

  /// How many steps are ticked.
  int get doneSubtaskCount => subtasks.where((step) => step.isDone).length;

  /// When the task was first planned for, before any postponement.
  TaskDate? get firstPlannedFor => postponements.isEmpty ? workDate : postponements.first.from;

  /// The day the task has slipped from: where its branch leaves the timeline.
  /// Null while it is planned no later than it ever was.
  ///
  /// A task that was brought back to an earlier day starts afresh there, so what
  /// it slipped from before that no longer counts.
  TaskDate? get slippedFrom {
    TaskDate? origin;
    for (final slip in postponements) {
      if (origin == null || slip.from.date.isBefore(origin.date)) origin = slip.from;
    }
    final now = workDate;
    if (origin == null || (now != null && !now.date.isAfter(origin.date))) return null;
    return origin;
  }

  /// Whether the task is in the plan of [day].
  bool isPlannedFor(LogicalDate day) => workDate?.date == day;

  /// Whether the task was planned for a day before [today] and is still
  /// open: the user has to be asked about it.
  bool isLeftOver(LogicalDate today) => isOpen && (workDate?.date.isBefore(today) ?? false);

  /// Whether the task is open and its deadline has passed at [now].
  bool isPastDeadline(DateTime now, LogicalDay rule) =>
      isOpen && deadline != null && !now.isBefore(deadline!.endIn(rule));

  /// The time from [now] to the deadline, negative once it has passed, or
  /// `null` without a deadline.
  Duration? timeToDeadline(DateTime now, LogicalDay rule) => deadline?.endIn(rule).difference(now);

  /// Whether the work is planned to begin once the deadline has passed (at
  /// the very moment it passes counts too): worth a quiet warning when
  /// postponing.
  bool isPlannedPastDeadline(LogicalDay rule) =>
      workDate != null &&
      deadline != null &&
      !workDate!.startIn(rule).isBefore(deadline!.endIn(rule));

  /// A copy with some values replaced. Nullable values can be cleared by
  /// passing `null`.
  Task copyWith({
    String? title,
    String? note,
    Object? listId = unset,
    List<String>? tags,
    TaskPriority? priority,
    Object? workDate = unset,
    Object? deadline = unset,
    Object? estimate = unset,
    List<Subtask>? subtasks,
    Object? recurrence = unset,
    Object? occurrence = unset,
    List<int>? reminders,
    Object? trackerId = unset,
    List<Postponement>? postponements,
    Object? completion = unset,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) {
    T? pick<T>(Object? given, T? current) => identical(given, unset) ? current : given as T?;
    return Task(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      listId: pick(listId, this.listId),
      tags: tags ?? this.tags,
      priority: priority ?? this.priority,
      workDate: pick(workDate, this.workDate),
      deadline: pick(deadline, this.deadline),
      estimate: pick(estimate, this.estimate),
      subtasks: subtasks ?? this.subtasks,
      recurrence: pick(recurrence, this.recurrence),
      occurrence: pick(occurrence, this.occurrence),
      reminders: reminders ?? this.reminders,
      trackerId: pick(trackerId, this.trackerId),
      postponements: postponements ?? this.postponements,
      completion: pick(completion, this.completion),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: pick(deletedAt, this.deletedAt),
    );
  }

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'title': title,
    if (note.isNotEmpty) 'note': note,
    if (listId != null) 'listId': listId,
    if (tags.isNotEmpty) 'tags': tags,
    if (priority != TaskPriority.none) 'priority': priority.name,
    if (workDate != null) 'workDate': workDate!.toJson(),
    if (deadline != null) 'deadline': deadline!.toJson(),
    if (estimate != null) 'estimateSeconds': estimate!.inSeconds,
    if (subtasks.isNotEmpty) 'subtasks': <Object?>[for (final step in subtasks) step.toJson()],
    if (recurrence != null) 'recurrence': recurrence!.toJson(),
    if (occurrence != null) 'occurrence': occurrence!.toJson(),
    if (reminders.isNotEmpty) 'reminders': reminders,
    if (trackerId != null) 'trackerId': trackerId,
    if (postponements.isNotEmpty)
      'postponements': <Object?>[for (final slip in postponements) slip.toJson()],
    if (completion != null) 'completion': completion!.toJson(),
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is Task &&
      other.id == id &&
      other.title == title &&
      other.note == note &&
      other.listId == listId &&
      sameItems(other.tags, tags) &&
      other.priority == priority &&
      other.workDate == workDate &&
      other.deadline == deadline &&
      other.estimate?.inSeconds == estimate?.inSeconds &&
      sameItems(other.subtasks, subtasks) &&
      other.recurrence == recurrence &&
      other.occurrence == occurrence &&
      sameItems(other.reminders, reminders) &&
      other.trackerId == trackerId &&
      sameItems(other.postponements, postponements) &&
      other.completion == completion &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, title, workDate, instantHash(updatedAt));

  @override
  String toString() => 'Task($id, $title)';
}
