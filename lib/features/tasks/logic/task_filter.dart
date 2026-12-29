import '../../../core/time/logical_day.dart';
import '../../../domain/notes/text_folding.dart';
import '../../../domain/tasks/tasks.dart';

/// Which tasks the list shows.
class TaskFilter {
  /// Creates a filter; by default it lets every task through.
  const TaskFilter({
    this.listId,
    this.tags = const <String>{},
    this.priorities = const <TaskPriority>{},
    this.query = '',
  });

  /// The list the tasks are in; `null` for any, [noList] for none.
  final String? listId;

  /// Stands for "in no list" in [listId].
  static const String noList = '';

  /// The tags a task must carry, every one of them.
  final Set<String> tags;

  /// The priorities let through; empty for any.
  final Set<TaskPriority> priorities;

  /// Words that must occur in the title, the note or a step.
  final String query;

  /// How many conditions beside the list are set: the number on the button.
  int get conditionCount => tags.length + priorities.length + (query.trim().isEmpty ? 0 : 1);

  /// Whether [task] is shown. [listIds] are the lists that still exist.
  bool allows(Task task, Set<String> listIds) {
    final inList = listIds.contains(task.listId) ? task.listId : noList;
    if (listId != null && listId != inList) return false;
    if (priorities.isNotEmpty && !priorities.contains(task.priority)) return false;
    if (tags.isNotEmpty) {
      final own = <String>{for (final tag in task.tags) tag.toLowerCase()};
      if (!tags.every((tag) => own.contains(tag.toLowerCase()))) return false;
    }
    final words = TextFolding.fold(query).split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
    if (words.isEmpty) return true;
    final text = TextFolding.fold(
      <String>[task.title, task.note, for (final step in task.subtasks) step.title].join('\n'),
    );
    return words.every(text.contains);
  }

  /// A copy with some conditions replaced; `null` for [listId] means any.
  TaskFilter copyWith({
    Object? listId = _keep,
    Set<String>? tags,
    Set<TaskPriority>? priorities,
    String? query,
  }) => TaskFilter(
    listId: identical(listId, _keep) ? this.listId : listId as String?,
    tags: tags ?? this.tags,
    priorities: priorities ?? this.priorities,
    query: query ?? this.query,
  );

  static const Object _keep = Object();
}

/// The part of the open list a task stands in, soonest first.
enum TaskBucket {
  /// Planned for an earlier day and not done.
  leftOver,

  /// In today's plan.
  today,

  /// Tomorrow.
  tomorrow,

  /// Within the next seven days.
  soon,

  /// After that.
  later,

  /// Without a work date.
  unplanned;

  /// Where [task] stands on [today].
  static TaskBucket of(Task task, LogicalDate today) {
    final day = task.workDate?.date;
    if (day == null) return TaskBucket.unplanned;
    return switch (day.differenceInDays(today)) {
      < 0 => TaskBucket.leftOver,
      0 => TaskBucket.today,
      1 => TaskBucket.tomorrow,
      < 8 => TaskBucket.soon,
      _ => TaskBucket.later,
    };
  }
}
