import 'dart:async';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter/widgets.dart' show ChangeNotifier, VoidCallback;

import '../../../app/app_scope.dart';
import '../../../domain/models/models.dart';
import '../../../domain/tasks/tasks.dart';
import '../../planning/day_watcher.dart';
import '../timer/live_timer.dart';
import 'task_filter.dart';

/// Which tasks the screen lists.
enum TaskView {
  /// Still to be done.
  open,

  /// Finished.
  done,

  /// Deleted in the last 30 days.
  deleted,
}

/// The state of the tasks screen: every task, sorted into the parts of the
/// chosen view, with the filter and the selection.
class TasksController extends ChangeNotifier {
  /// Starts following the data behind [app].
  TasksController(this.app) : day = DayWatcher(app.clock, app.settings) {
    final repositories = app.repositories;
    day.addListener(_update);
    _subscriptions = <StreamSubscription<void>>[
      repositories.tasks.tasks.watchAll().listen((list) => _store(() => _tasks = list)),
      repositories.tasks.tasks.watchDeleted().listen((list) => _store(() => _deleted = list)),
      repositories.tasks.lists.watchAll().listen((list) => _store(() => _lists = list)),
      repositories.trackers.watchAll().listen((list) => _store(() => _trackers = list)),
      repositories.tasks.timers.watchAll().listen(
        (timers) => _store(() => _timed = <String>{for (final timer in timers) timer.taskId}),
      ),
    ];
  }

  /// The app's services.
  final AppServices app;

  /// The current logical day.
  final DayWatcher day;

  late final List<StreamSubscription<void>> _subscriptions;
  List<Task>? _tasks;
  List<Task>? _deleted;
  List<TaskList>? _lists;
  List<Tracker>? _trackers;
  Set<String> _timed = const <String>{};

  /// Tasks finished here a moment ago. They keep their place in the open list
  /// long enough to be seen ticked, and unticked if that was a slip.
  final Map<String, Timer> _lingering = <String, Timer>{};

  /// How long a finished task stays in the open list.
  static const Duration linger = Duration(milliseconds: 1400);

  /// Whether everything has been read once.
  bool get isReady => _tasks != null && _deleted != null && _lists != null && _trackers != null;

  /// The live lists, in the user's order.
  List<TaskList> get lists => _lists ?? const <TaskList>[];

  /// The trackers not deleted.
  List<Tracker> get trackers => _trackers ?? const <Tracker>[];

  /// Every live task.
  List<Task> get tasks => _tasks ?? const <Task>[];

  /// The tags in use, the most used first.
  List<String> get tagsInUse => TaskTags.inUse(tasks);

  TaskView _view = TaskView.open;

  /// The chosen view. Changing it lets go of the selection.
  TaskView get view => _view;
  set view(TaskView value) {
    if (value == _view) return;
    _view = value;
    _selection.clear();
    _settleAll();
    _update();
  }

  TaskFilter _filter = const TaskFilter();

  /// The filter in force.
  TaskFilter get filter => _filter;
  set filter(TaskFilter value) {
    _filter = value;
    _settleAll();
    _update();
  }

  Map<TaskBucket, List<Task>> _buckets = const <TaskBucket, List<Task>>{};

  /// The open tasks that pass the filter, by when they are planned; parts
  /// without a task are left out.
  Map<TaskBucket, List<Task>> get buckets => _buckets;

  List<(LogicalDate, List<Task>)> _done = const <(LogicalDate, List<Task>)>[];

  /// The finished tasks that pass the filter, by the day they were finished,
  /// latest first.
  List<(LogicalDate, List<Task>)> get done => _done;

  List<Task> _bin = const <Task>[];

  /// The deleted tasks that pass the filter, latest first.
  List<Task> get deleted => _bin;

  /// The number of open tasks in the list [listId], for its chip.
  int openCount(String? listId) {
    final ids = <String>{for (final list in lists) list.id};
    final only = TaskFilter(listId: listId);
    return tasks.where((task) => task.isOpen && only.allows(task, ids)).length;
  }

  /// The list of [task], if it still exists.
  TaskList? listOf(Task task) => lists.where((list) => list.id == task.listId).firstOrNull;

  /// The colour of [task].
  Color colorOf(Task task) => colorOfTask(task, lists: lists, trackers: trackers);

  /// Whether [task] is being timed.
  bool isTiming(Task task) => _timed.contains(task.id);

  // The selection.

  final Set<String> _selection = <String>{};

  /// Whether tasks are being chosen for a common action.
  bool get isSelecting => _selection.isNotEmpty;

  /// The chosen tasks, as they are now.
  List<Task> get selected => <Task>[
    for (final task in tasks)
      if (_selection.contains(task.id)) task,
  ];

  /// Whether [task] is chosen.
  bool isSelected(Task task) => _selection.contains(task.id);

  /// Chooses [task], or lets go of it.
  void toggleSelected(Task task) {
    if (!_selection.remove(task.id)) _selection.add(task.id);
    notifyListeners();
  }

  /// Lets go of every task.
  void clearSelection() {
    if (_selection.isEmpty) return;
    _selection.clear();
    notifyListeners();
  }

  // Finishing.

  /// Keeps [task] where it is for a moment after it is finished.
  void keepInPlace(Task task) {
    _lingering.remove(task.id)?.cancel();
    _lingering[task.id] = Timer(linger, () {
      _lingering.remove(task.id);
      _update();
    });
  }

  void _settleAll() {
    for (final timer in _lingering.values) {
      timer.cancel();
    }
    _lingering.clear();
  }

  void _store(VoidCallback change) {
    change();
    _update();
  }

  void _update() {
    if (!isReady) return;
    final ids = <String>{for (final list in lists) list.id};
    final live = <String>{for (final task in tasks) task.id};
    _selection.removeWhere((id) => !live.contains(id));
    // A list deleted while it was the filter gives way to every task.
    final chosen = _filter.listId;
    if (chosen != null && chosen != TaskFilter.noList && !ids.contains(chosen)) {
      _filter = _filter.copyWith(listId: null);
    }
    final shown = tasks.where((task) => _filter.allows(task, ids)).toList();
    final order = TaskPlanning.planOrder(day.rule);

    final buckets = <TaskBucket, List<Task>>{};
    for (final task in shown) {
      if (task.isDone && !_lingering.containsKey(task.id)) continue;
      (buckets[TaskBucket.of(task, day.date)] ??= <Task>[]).add(task);
    }
    for (final tasks in buckets.values) {
      tasks.sort((a, b) {
        final (x, y) = (a.workDate?.date, b.workDate?.date);
        final byDay = x == null || y == null ? 0 : x.compareTo(y);
        return byDay != 0 ? byDay : order(a, b);
      });
    }
    _buckets = <TaskBucket, List<Task>>{
      for (final bucket in TaskBucket.values) bucket: ?buckets[bucket],
    };

    final byDay = <LogicalDate, List<Task>>{};
    for (final task in shown) {
      if (task.completion case final completion?) {
        (byDay[completion.day] ??= <Task>[]).add(task);
      }
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    _done = <(LogicalDate, List<Task>)>[
      for (final day in days)
        (day, byDay[day]!..sort((a, b) => b.completion!.at.compareTo(a.completion!.at))),
    ];
    _bin = _deleted!.where((task) => _filter.allows(task, ids)).toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _settleAll();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    day.dispose();
    super.dispose();
  }
}
