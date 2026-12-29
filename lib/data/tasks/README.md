# data/tasks

Stored tasks and the use cases on them. Import `tasks_data.dart` for all of it.

- `task_repositories.dart`: the interfaces (`TaskRepository`, `TaskListRepository`,
  `TaskSessionRepository`, `TaskTimerRepository`) and `TaskRepositories`, the set.
- `sembast_task_repositories.dart`: the implementation, four stores in the app's database.
- `task_services.dart`: `TaskServices` builds the three services below.
- `task_service.dart`: `TaskService`. Every action takes one or many ids, is one transaction, and
  returns a `TaskChange` (`task_change.dart`) with one undo.
- `task_series.dart`: `TaskSeries`, which occurrence of a repeating task comes next and which may be
  taken away again.
- `task_list_service.dart`: `TaskListService`.
- `task_timer_service.dart`: `TaskTimerService`: one live timer, its sessions, and logging them to
  a linked tracker.
- `task_timer_busy.dart`: thrown when any timer is started while a task is timed.
- `task_lane.dart`: runs changes to tasks one at a time. It comes before every `ServiceLane`.
