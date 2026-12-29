import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/tasks/tasks.dart';
import '../../entry/entry_text.dart';
import '../../planning/planning_text.dart';
import 'task_filter.dart';

/// Writes about tasks in the current language.
class TaskText {
  /// The writer for [context].
  TaskText.of(BuildContext context) : planning = PlanningText.of(context);

  /// Writes the days and times.
  final PlanningText planning;

  /// The strings.
  AppLocalizations get l10n => planning.l10n;

  /// The name of a priority.
  String priority(TaskPriority priority) => switch (priority) {
    TaskPriority.none => l10n.tasksPriorityNone,
    TaskPriority.low => l10n.tasksPriorityLow,
    TaskPriority.medium => l10n.tasksPriorityMedium,
    TaskPriority.high => l10n.tasksPriorityHigh,
  };

  /// The heading of a part of the open list.
  String bucket(TaskBucket bucket) => switch (bucket) {
    TaskBucket.leftOver => l10n.tasksBucketLeftOver,
    TaskBucket.today => l10n.planningToday,
    TaskBucket.tomorrow => l10n.planningTomorrow,
    TaskBucket.soon => l10n.tasksBucketSoon,
    TaskBucket.later => l10n.tasksBucketLater,
    TaskBucket.unplanned => l10n.tasksBucketUnplanned,
  };

  /// The deadline in words: "Due tomorrow", or that it has passed.
  String deadline(Task task) {
    final day = planning.taskDate(task.deadline!, inSentence: true);
    return task.isPastDeadline(planning.now, planning.rule)
        ? l10n.tasksDeadlinePassed(day)
        : l10n.tasksDeadlineOn(day);
  }

  /// The toast of a new [task]. It names the day of its plan, which may not be
  /// the one on screen; without one it is only added.
  String added(Task task) {
    final title = EntryText.isolate(task.title);
    final day = task.workDate?.date;
    return day == null
        ? l10n.tasksAddedToast(title)
        : l10n.tasksAddedOnToast(planning.day(day, inSentence: true), title);
  }

  /// The second line of a row. With [showsDay] it begins with the day the
  /// task is planned for; otherwise only with its time.
  String? details(Task task, {required bool showsDay, String? listName}) {
    final work = task.workDate;
    final parts = <String>[
      if (work != null && showsDay)
        planning.taskDate(work)
      else if (work?.minutes case final minutes?)
        planning.time(minutes),
      if (task.deadline != null && !task.isDone) deadline(task),
      if (task.subtasks.isNotEmpty)
        l10n.tasksStepsDone(AppFormat.ltr('${task.doneSubtaskCount}/${task.subtasks.length}')),
      if (task.estimate case final estimate? when !task.isDone) planning.duration(estimate),
      if (task.postponementCount > 0 && !task.isDone) l10n.tasksPostponed(task.postponementCount),
      if (listName != null) EntryText.isolate(listName),
      for (final tag in task.tags) EntryText.isolate('#$tag'),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// "3 of 5".
  String quality(int quality) => l10n.entryRatingOf(quality, TaskCompletion.maxQuality);
}
