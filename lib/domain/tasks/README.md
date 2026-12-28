# domain/tasks

What a task is and what its dates mean. Pure Dart. Import `tasks.dart` for all of it.

- `task.dart`: `Task`, `TaskPriority`. The work date is the plan: a task is in a day's plan when
  its work date is that day.
- `task_date.dart`: `TaskDate`, a logical day with an optional time.
- `task_parts.dart`: `Subtask`, `Postponement`, `TaskCompletion`, `TaskOccurrence`.
- `task_list.dart`: `TaskList`, a coloured list.
- `task_session.dart`, `task_timer.dart`: time spent, and the live timer as stored instants.
- `task_planning.dart`: moving a task, what counts as a postponement, the order of a plan.
- `task_triage.dart`: the left-over tasks to ask about, and the possible answers.
- `task_recurrence.dart`: anchoring a rule and creating the next occurrence.
- `task_adherence.dart`: finished over planned, per day and per period.
- `estimate_accuracy.dart`: median of actual over estimated time.
- `task_tags.dart`, `task_validation.dart`: cleaning tags, and what stops a task being saved.

Dates are fixed when things happen: a completion, a postponement and a session each store their
logical day, so changing the day start hour never rewrites history.
