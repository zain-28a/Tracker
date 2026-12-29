# Contracts: tasks

Import paths are relative to `lib/`. `domain/tasks/tasks.dart` exports the whole domain,
`data/tasks/tasks_data.dart` the repositories and services. No user-facing text is in this code.

## Domain

```dart
enum TaskPriority { none, low, medium, high }

class TaskDate {                                   // a logical day, optionally with a time
  const TaskDate(LogicalDate date, {int? minutes});           // minutes from midnight
  factory TaskDate.fromInstant(DateTime instant, LogicalDay rule);
  bool get hasTime;  TaskDate onDay(LogicalDate day);
  DateTime startIn(LogicalDay rule);  DateTime endIn(LogicalDay rule);
}

class Task implements StoredRecord {
  String title, note;  String? listId;  List<String> tags;  TaskPriority priority;
  TaskDate? workDate, deadline;  Duration? estimate;  List<Subtask> subtasks;
  Recurrence? recurrence;  String? trackerId;
  // written by TaskService only:
  TaskOccurrence? occurrence;  List<Postponement> postponements;  TaskCompletion? completion;

  bool get isDone, isOpen;  int get postponementCount, doneSubtaskCount;
  TaskDate? get firstPlannedFor;                   // where the timeline branch leaves the thread
  bool isPlannedFor(LogicalDate day);  bool isLeftOver(LogicalDate today);
  bool isPastDeadline(DateTime now, LogicalDay rule);
  Duration? timeToDeadline(DateTime now, LogicalDay rule);
  bool isPlannedPastDeadline(LogicalDay rule);
  Set<TaskIssue> validate();                       // extension TaskValidation
}

class Subtask { String id, title; bool isDone; }
class Postponement { TaskDate from; TaskDate? to; DateTime at; LogicalDate day; bool get missedItsDay; }
class TaskCompletion { DateTime at; LogicalDate day; int? quality; }          // quality 1 to 5
class TaskOccurrence { String seriesId; LogicalDate start, date; int? minutes; bool followsDeadline; }
class TaskList implements StoredRecord { String name; int color, sortOrder; }
class TaskSession implements StoredRecord {
  String taskId; LogicalDate day; DateTime startedAt, endedAt; Duration elapsed; String? entryId; }
class TaskTimer { String taskId; DateTime startedAt; bool get isRunning; Duration elapsed(DateTime now); }

TaskPlanning.planOrder(LogicalDay rule)            // Comparator<Task> for a day's plan
TaskTriage.pending(tasks, today, rule)             // List<TriageItem>: task, plannedFor, daysLate
TaskAdherence.ofDay(tasks, day)                    // planned, finished, value (null = no plan)
TaskAdherence.series(tasks, first, last);  TaskAdherence.ofPeriod(tasks, first, last)
EstimateAccuracy.of(tasks, sessions)               // ratio (median actual / estimate), taskCount; or null
EstimateAccuracy.actualByTask(sessions)            // Map<String, Duration>
TaskTags.normalise(tags);  TaskTags.inUse(tasks)   // suggestions, most used first
```

Rules worth knowing:

- **The work date is the plan.** A task is in the plan of the day its work date names.
- **A postponement** is a move to a later day than the one planned. An earlier day, another time on
  the same day or a first plan is not. `to` is `null` when a task was taken out of the plan after
  its day had passed.
- **Adherence**: a task put off once its day had begun still counts for that day; one replanned
  ahead of its day does not. Finished means finished by the end of that day.
- **Repeating**: one occurrence is open at a time. The next falls on the first date of the rule
  after both this occurrence and the day it was finished, so missed dates never pile up. A
  postponed occurrence does not shift the series, neither its dates nor its time of day. A task
  with only a deadline repeats by its deadline and comes back unplanned.
- **Editing a series**: `save` with a new time on the occurrence's own date changes the time of the
  later ones; a new date moves this one only, unless `moveSeries` is set. Moving the series or
  changing its pattern starts it anew, and a `count` left as it was is lowered by the dates that
  went by, so read the rule back from the task `save` returns. The task a series begins with is one
  of its `count`, also when its date is not one of the rule's weekdays.

## Services

```dart
final tasks = TaskServices(
  context: serviceContext,                         // the ServiceContext the other services use
  repositories: SembastTaskRepositories(sembastRepositories.database),
  entries: entryService,
);

// tasks.tasks (TaskService)
Task draft({String title});  Subtask newSubtask(String title);
Future<Task> save(Task task, {bool moveSeries = false});     // throws TaskValidationException
Future<TaskChange> complete(Iterable<String> ids, {DateTime? at, int? quality});
Future<TaskChange> reopen(Iterable<String> ids);
Future<TaskChange> rate(String id, int? quality);
Future<TaskChange> setSubtaskDone(String id, String subtaskId, {required bool isDone});
Future<TaskChange> planFor(Iterable<String> ids, LogicalDate day);   // add to today, postpone
Future<TaskChange> reschedule(String id, TaskDate to);               // drag on the timeline
Future<TaskChange> unplan(Iterable<String> ids);
Future<TaskChange> moveToList(Iterable<String> ids, String? listId);
Future<TaskChange> tag(Iterable<String> ids, {Iterable<String> add, Iterable<String> remove});
Future<TaskChange> delete(Iterable<String> ids, {bool endSeries = false});
Future<void> restore(Iterable<String> ids);
Future<TaskChange> triage(Map<String, TriageDecision> decisions);
Future<void> purgeExpired();                                 // once at start-up

class TaskChange { List<Task> changed, created; UndoToken undo; bool get isEmpty; }
// TriageDecision: TriageToday(), TriagePostpone(LogicalDate to), TriageDelete()

// tasks.lists (TaskListService)
create({name, color}), update(id, {name, color}), delete(id) -> UndoToken, restore(id), reorder(ids)

// tasks.timers (TaskTimerService)
start(taskId), pause(), resume(), discard(), finish() -> TaskSession?, deleteSession(id) -> UndoToken
```

- Every action on tasks, for one id or many, is one transaction with **one undo**. Show
  `changed.length` in the toast; show nothing when `isEmpty`.
- Undo reverts only what the action changed. Time logged by a timer it finished stays logged.
- Deleting a repeating task drops this occurrence and creates the next. Offer "end the series" as
  `endSeries: true`: the open occurrence goes too when a finished one was chosen, so `changed` can
  hold more tasks than were named.
- Reopening or restoring an occurrence takes the next one away only when it directly follows, was
  not edited and has no time on it. Otherwise both stay open. Finishing an occurrence the series
  already went past creates nothing.
- `start` throws `TimerBusyException` (a tracker is being timed) or `TaskTimerBusyException`.
- A linked task logs each session to its tracker's timed field. In a "once a day" tracker the
  sessions of a day add up in that day's entry.

## Reading

`tasks.repositories` holds the streams: `tasks.watchAll()`, `watchOpen()`, `watchPlan(day)`,
`watchLeftOver(today)`, `watch(id)`, `watchDeleted()`; `lists.watchAll()`;
`sessions.watchTask(id)`, `watchRange(first, last)`, `watchAll()`; `timer.watch()`.

A task keeps the `listId` of a deleted list and the `trackerId` of a deleted tracker: treat an id
that is not in the live list as none.

## To be wired when stage 1 is finished

1. Build `TaskServices` in the app's bootstrap and carry it in `AppServices`; call
   `tasks.tasks.purgeExpired()` beside `trackerService.purgeExpired()`.
2. `TimerService.start` must refuse while a task timer is live. Only the other direction is
   guarded today.
3. Export and import: add tasks, lists and sessions to the export bundle, its codec and the merge.
   All three are `StoredRecord`s with `toJson` and `fromJson`.
4. A running-timer display must watch both `repositories.timer` and the task timer.
5. Turning a quick-add result into a task: fill `draft()` with `copyWith`, then `save`.
6. List `tasks/` in `lib/domain/README.md` and `lib/data/README.md`.
