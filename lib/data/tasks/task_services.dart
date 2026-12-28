import '../services/entry_service.dart';
import '../services/service_context.dart';
import 'task_list_service.dart';
import 'task_repositories.dart';
import 'task_service.dart';
import 'task_timer_service.dart';

/// The use cases of the task feature, built together over one set of
/// repositories.
class TaskServices {
  /// Builds the services. [entries] is the app's entry service, which logs
  /// the time of tasks linked to a tracker.
  factory TaskServices({
    required ServiceContext context,
    required TaskRepositories repositories,
    required EntryService entries,
  }) {
    final timers = TaskTimerService(context, repositories, entries);
    return TaskServices._(
      repositories,
      TaskService(context, repositories, timers),
      TaskListService(context, repositories),
      timers,
    );
  }

  const TaskServices._(this.repositories, this.tasks, this.lists, this.timers);

  /// The stored tasks, for the streams that screens listen to.
  final TaskRepositories repositories;

  /// Tasks: save, complete, postpone, delete, triage, one or many.
  final TaskService tasks;

  /// Lists.
  final TaskListService lists;

  /// The timer and its sessions.
  final TaskTimerService timers;
}
