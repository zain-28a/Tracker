import '../../core/time/logical_day.dart';
import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/tasks/tasks.dart';
import '../services/service_context.dart';
import '../services/tracker_service.dart';
import '../services/undo_token.dart';
import 'task_change.dart';
import 'task_lane.dart';
import 'task_repositories.dart';
import 'task_series.dart';
import 'task_timer_service.dart';

/// Thrown by [TaskService.save] when the task cannot be saved.
class TaskValidationException implements Exception {
  /// Creates the error.
  const TaskValidationException(this.issues);

  /// Everything wrong with the task.
  final Set<TaskIssue> issues;

  @override
  String toString() => 'TaskValidationException: ${issues.map((i) => i.name).join(', ')}';
}

/// The use cases on tasks.
///
/// Every action takes the ids it applies to, one or many, and is one step:
/// stored in one transaction and undone by one `TaskChange.undo`. Ids that
/// are unknown, deleted, or in a state the action makes no sense for are
/// passed over.
class TaskService {
  /// Creates the service.
  TaskService(this._context, this._tasks, this._timers) : _series = TaskSeries(_context, _tasks);

  final ServiceContext _context;
  final TaskRepositories _tasks;
  final TaskTimerService _timers;
  final TaskSeries _series;

  /// A blank, unsaved task with a fresh id, for the editor or the quick-add
  /// field to fill in with `copyWith`. Nothing is stored until [save].
  Task draft({String title = ''}) {
    final now = _context.now();
    return Task(id: _context.ids.newId(), title: title, createdAt: now, updatedAt: now);
  }

  /// A new step for a task's `subtasks`.
  Subtask newSubtask(String title) => Subtask(id: _context.ids.newId(), title: title.trim());

  /// Saves a new or an edited task and returns it as stored.
  ///
  /// * Moving the work date of an open task to a later day is recorded as a
  ///   postponement, exactly as [planFor] does.
  /// * `postponements`, `completion`, `occurrence`, `createdAt` and
  ///   `deletedAt` of an existing task come from storage, whatever [task]
  ///   holds.
  /// * A new repeat pattern starts from the task's date. Otherwise a new date
  ///   moves this occurrence only; with [moveSeries] the later ones follow.
  ///
  /// Throws a [TaskValidationException] when `task.validate()` finds
  /// problems.
  Future<Task> save(Task task, {bool moveSeries = false}) => runInTaskLane(_tasks, () async {
    final stored = await _tasks.tasks.get(task.id);
    final edited = task.copyWith(
      title: task.title.trim(),
      tags: TaskTags.normalise(task.tags),
      occurrence: stored?.occurrence,
      postponements: stored?.postponements ?? const <Postponement>[],
      completion: stored?.completion,
      deletedAt: stored?.deletedAt,
      createdAt: stored?.createdAt ?? _context.now(),
      updatedAt: _context.now(),
    );
    final issues = edited.validate();
    if (issues.isNotEmpty) throw TaskValidationException(issues);
    var result = edited;
    if (stored != null && !stored.isDone) {
      final to = edited.workDate;
      final before = edited.copyWith(workDate: stored.workDate);
      result = to == null ? _unplan(before) : _move(before, to);
    }
    result = TaskRecurrence.anchor(
      result,
      previous: stored,
      newSeriesId: _context.ids.newId,
      restart: moveSeries,
    );
    await _tasks.tasks.save(result);
    return result;
  });

  /// Puts [before], a task as it was read earlier, back in the place of what
  /// a later [save] made of it: the undo of an edit.
  Future<void> revert(Task before) => runInTaskLane(_tasks, () async {
    if (await _tasks.tasks.get(before.id) == null) return;
    await _tasks.tasks.save(before.copyWith(updatedAt: _context.now()));
  });

  /// Finishes the open tasks among [ids].
  ///
  /// [at] is when they were finished, by default now; pass an earlier
  /// instant for "I did it yesterday". [quality] is an optional rating, 1 to
  /// 5. A timer running on one of them is finished first. For each repeating
  /// task the next occurrence is created, unless the series already went on
  /// past it.
  Future<TaskChange> complete(Iterable<String> ids, {DateTime? at, int? quality}) async {
    if (quality != null) RangeError.checkValueInInterval(quality, 1, 5, 'quality');
    return _act(ids, finishTimers: (_) => true, (task) async {
      if (task.isDone) return null;
      final moment = (at ?? _context.now()).toUtc();
      final day = _context.logicalDay.dateOf(moment);
      final completion = TaskCompletion(at: moment, day: day, quality: quality);
      return _Step(
        task.copyWith(completion: completion),
        create: await _series.nextOf(task, closedOn: day),
      );
    }, (now, before) => now.copyWith(completion: before.completion));
  }

  /// Marks the finished tasks among [ids] as open again. The next occurrence
  /// of a repeating task is taken away if it was neither edited nor worked on
  /// and the series did not go on past it.
  Future<TaskChange> reopen(Iterable<String> ids) => _act(ids, (task) async {
    if (!task.isDone) return null;
    return _Step(task.copyWith(completion: null), remove: await _series.unusedNext(task));
  }, (now, before) => now.copyWith(completion: before.completion));

  /// Rates a finished task 1 to 5, or clears the rating with `null`.
  Future<TaskChange> rate(String id, int? quality) async {
    if (quality != null) RangeError.checkValueInInterval(quality, 1, 5, 'quality');
    return _act(
      <String>[id],
      (task) async => task.isDone && task.completion!.quality != quality
          ? _Step(task.copyWith(completion: task.completion!.rated(quality)))
          : null,
      (now, before) => now.copyWith(completion: now.completion?.rated(before.completion?.quality)),
    );
  }

  /// Ticks or unticks one step of a task.
  Future<TaskChange> setSubtaskDone(String id, String subtaskId, {required bool isDone}) {
    List<Subtask> ticked(Task task, bool value) => List<Subtask>.unmodifiable(<Subtask>[
      for (final step in task.subtasks) step.id == subtaskId ? step.copyWith(isDone: value) : step,
    ]);
    return _act(
      <String>[id],
      (task) async => task.subtasks.any((step) => step.id == subtaskId && step.isDone != isDone)
          ? _Step(task.copyWith(subtasks: ticked(task, isDone)))
          : null,
      (now, before) => now.copyWith(subtasks: ticked(now, !isDone)),
    );
  }

  /// Puts the open tasks among [ids] in the plan of [day], each keeping its
  /// time of day: "add to today", "tomorrow", "next week". Moving a task to a
  /// later day than the one it was planned for is recorded as a postponement.
  Future<TaskChange> planFor(Iterable<String> ids, LogicalDate day) => _act(
    ids,
    (task) async => _ifMoved(task, (task) => _move(task, _onDay(task, day))),
    _revertPlan,
  );

  /// Puts one open task on an exact date and time: dragging it along the
  /// timeline. A later day is recorded as a postponement.
  Future<TaskChange> reschedule(String id, TaskDate to) =>
      _act(<String>[id], (task) async => _ifMoved(task, (task) => _move(task, to)), _revertPlan);

  /// Takes the open tasks among [ids] out of the plan: no work date.
  Future<TaskChange> unplan(Iterable<String> ids) =>
      _act(ids, (task) async => _ifMoved(task, _unplan), _revertPlan);

  /// Moves the tasks to the list [listId], or out of any list with `null`.
  /// Throws a [RecordNotFoundException] when the list does not exist.
  Future<TaskChange> moveToList(Iterable<String> ids, String? listId) async {
    final wanted = ids.toSet();
    if (listId != null) {
      final list = await _tasks.lists.get(listId);
      if (list == null || list.isDeleted) throw RecordNotFoundException('task list', listId);
    }
    return _act(
      wanted,
      (task) async => task.listId == listId ? null : _Step(task.copyWith(listId: listId)),
      (now, before) => now.copyWith(listId: before.listId),
    );
  }

  /// Adds [add] to the tags of the tasks and takes [remove] off.
  Future<TaskChange> tag(
    Iterable<String> ids, {
    Iterable<String> add = const <String>[],
    Iterable<String> remove = const <String>[],
  }) {
    final added = add.toList();
    final removed = remove.toList();
    return _act(ids, (task) async {
      final tags = TaskTags.normalise(<String>[...TaskTags.without(task.tags, removed), ...added]);
      return sameItems(tags, task.tags) ? null : _Step(task.copyWith(tags: tags));
    }, (now, before) => now.copyWith(tags: before.tags));
  }

  /// Soft-deletes the tasks.
  ///
  /// Of a repeating task only this occurrence goes: the next one, today at
  /// the earliest, takes its place. With [endSeries] the series ends: its
  /// open occurrence goes too when [ids] name an earlier, finished one.
  /// A timer running on a deleted task is finished first, so its time is
  /// not lost.
  Future<TaskChange> delete(Iterable<String> ids, {bool endSeries = false}) => _act(
    ids,
    alsoOpenInSeries: endSeries,
    finishTimers: (_) => true,
    (task) => _drop(task, endSeries: endSeries),
    (now, before) => now.copyWith(deletedAt: null),
  );

  /// Restores deleted tasks from the "recently deleted" list. When an
  /// unfinished occurrence of a repeating task returns, the one that took its
  /// place is taken away as [reopen] does. The token puts both back as they
  /// were, so that a series neither ends nor comes back to life by it.
  Future<UndoToken> restore(Iterable<String> ids) {
    final wanted = ids.toSet();
    return runInTaskLane(_tasks, () async {
      final before = <Task>[];
      final restored = <Task>[];
      final replaced = <String, Task>{};
      for (final id in wanted) {
        final task = await _tasks.tasks.get(id);
        if (task == null || !task.isDeleted) continue;
        before.add(task);
        restored.add(task.copyWith(deletedAt: null, updatedAt: _context.now()));
        if (task.isDone) continue;
        for (final next in await _series.unusedNext(task)) {
          replaced[next.id] = next;
        }
      }
      await _tasks.tasks.write(save: restored, remove: replaced.keys);
      return UndoToken(
        () => _undo(
          before,
          const <Task>[],
          replaced.values.toList(),
          (now, before) => now.copyWith(deletedAt: before.deletedAt),
        ),
      );
    });
  }

  /// Carries out the [answers] to the morning question, keyed by task id, as
  /// one step. Tasks that are no longer left over are passed over.
  ///
  /// Throws an [ArgumentError] when a task is postponed to a day that is not
  /// after today.
  Future<TaskChange> triage(Map<String, TriageDecision> answers) async {
    final decisions = Map<String, TriageDecision>.of(answers);
    final today = _context.today;
    for (final decision in decisions.values) {
      if (decision is TriagePostpone && !decision.to.isAfter(today)) {
        throw ArgumentError.value(decision.to, 'to', 'A task is postponed to a day after today');
      }
    }
    return _act(
      decisions.keys,
      finishTimers: (task) => task.isLeftOver(today) && decisions[task.id] is TriageDelete,
      (task) async {
        if (!task.isLeftOver(today)) return null;
        return switch (decisions[task.id]!) {
          TriageToday() => _Step(_move(task, _onDay(task, today))),
          TriagePostpone(:final to) => _Step(_move(task, _onDay(task, to))),
          TriageDelete() => _drop(task, endSeries: false),
        };
      },
      (now, before) => decisions[before.id] is TriageDelete
          ? now.copyWith(deletedAt: null)
          : _revertPlan(now, before),
    );
  }

  /// Removes for good everything deleted more than
  /// `TrackerService.retention` ago: tasks with their sessions, single
  /// sessions, and lists. Run once at start-up.
  Future<void> purgeExpired() => runInTaskLane(_tasks, () async {
    final cutoff = _context.now().subtract(TrackerService.retention);
    final purged = await _tasks.tasks.purgeDeletedBefore(cutoff);
    await _tasks.sessions.purgeForTasks(purged);
    await _tasks.sessions.purgeDeletedBefore(cutoff);
    await _tasks.lists.purgeDeletedBefore(cutoff);
  });

  Task _move(Task task, TaskDate to) =>
      TaskPlanning.move(task, to, at: _context.now(), today: _context.today);

  Task _unplan(Task task) => TaskPlanning.unplan(task, at: _context.now(), today: _context.today);

  static TaskDate _onDay(Task task, LogicalDate day) =>
      TaskDate(day, minutes: task.workDate?.minutes);

  static _Step? _ifMoved(Task task, Task Function(Task task) move) {
    if (task.isDone) return null;
    final moved = move(task);
    return identical(moved, task) ? null : _Step(moved);
  }

  static Task _revertPlan(Task now, Task before) =>
      now.copyWith(workDate: before.workDate, postponements: before.postponements);

  Future<_Step> _drop(Task task, {required bool endSeries}) async => _Step(
    task.copyWith(deletedAt: _context.now()),
    // An occurrence dropped today leaves today free for the next one.
    create: task.isDone || endSeries
        ? null
        : await _series.nextOf(task, closedOn: _context.today.previous),
  );

  /// Runs [change] on every live task of [ids] and stores the outcome as one
  /// step. [revert] takes the task as it is at the time of the undo and as
  /// it was before, and puts back what the action changed. With
  /// [alsoOpenInSeries] the open occurrences of each task's series are
  /// included.
  Future<TaskChange> _act(
    Iterable<String> ids,
    Future<_Step?> Function(Task task) change,
    Task Function(Task now, Task before) revert, {
    bool Function(Task task)? finishTimers,
    bool alsoOpenInSeries = false,
  }) {
    // Read now: a screen may clear its selection while this waits in the lane.
    final wanted = ids.toSet();
    return runInTaskLane(_tasks, () async {
      if (alsoOpenInSeries) wanted.addAll(await _series.openIn(wanted));
      return _run(wanted, change, revert, finishTimers);
    });
  }

  Future<TaskChange> _run(
    Set<String> ids,
    Future<_Step?> Function(Task task) change,
    Task Function(Task now, Task before) revert,
    bool Function(Task task)? finishTimers,
  ) async {
    final before = <Task>[];
    final steps = <_Step>[];
    for (final id in ids) {
      final task = await _tasks.tasks.get(id);
      if (task == null || task.isDeleted) continue;
      final step = await change(task);
      if (step == null) continue;
      before.add(task);
      steps.add(step);
    }
    if (finishTimers != null) {
      await _timers.finishFor(<String>{
        for (final task in before)
          if (finishTimers(task)) task.id,
      });
    }
    final now = _context.now();
    final changed = <Task>[for (final step in steps) step.task.copyWith(updatedAt: now)];
    final created = <Task>[for (final step in steps) ?step.create];
    final removed = <Task>[for (final step in steps) ...step.remove];
    if (changed.isNotEmpty) {
      await _tasks.tasks.write(
        save: <Task>[...changed, ...created],
        remove: removed.map((task) => task.id),
      );
    }
    return TaskChange(
      changed: List<Task>.unmodifiable(changed),
      created: List<Task>.unmodifiable(created),
      undo: UndoToken(() => _undo(before, created, removed, revert)),
    );
  }

  Future<void> _undo(
    List<Task> before,
    List<Task> created,
    List<Task> removed,
    Task Function(Task now, Task before) revert,
  ) => runInTaskLane(_tasks, () async {
    final restored = <Task>[];
    for (final old in before) {
      final current = await _tasks.tasks.get(old.id);
      if (current != null) restored.add(revert(current, old).copyWith(updatedAt: _context.now()));
    }
    final unwanted = <String>[];
    for (final task in created) {
      final current = await _tasks.tasks.get(task.id);
      if (current != null && await _series.isUnused(current)) unwanted.add(task.id);
    }
    for (final task in removed) {
      // Finishing the task again in the meantime has already replaced it.
      if (!await _series.isReplaced(task)) restored.add(task);
    }
    await _tasks.tasks.write(save: restored, remove: unwanted);
  });
}

/// The outcome of an action on one task.
class _Step {
  const _Step(this.task, {this.create, this.remove = const <Task>[]});

  final Task task;
  final Task? create;
  final List<Task> remove;
}
