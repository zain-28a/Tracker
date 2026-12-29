import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories.dart';
import '../../../domain/models/models.dart';
import '../../../domain/tasks/tasks.dart';

/// The one timer that is running or paused in the app, whatever it times.
sealed class LiveTimer {
  const LiveTimer();

  /// The name of what is being timed.
  String get name;

  /// Its colour.
  Color get color;

  /// Whether time is being counted.
  bool get isRunning;

  /// The time counted up to [now].
  Duration elapsed(DateTime now);
}

/// The timer of a tracker.
class LiveTrackerTimer extends LiveTimer {
  /// Bundles the stored timer with its tracker.
  const LiveTrackerTimer(this.state, this.tracker);

  /// The stored timer.
  final TimerState state;

  /// What it times.
  final Tracker tracker;

  @override
  String get name => tracker.name;

  @override
  Color get color => Color(tracker.color);

  @override
  bool get isRunning => state.isRunning;

  @override
  Duration elapsed(DateTime now) => state.elapsed(now);

  @override
  bool operator ==(Object other) =>
      other is LiveTrackerTimer && other.state == state && other.tracker == tracker;

  @override
  int get hashCode => Object.hash(state, tracker);
}

/// The timer of a task.
class LiveTaskTimer extends LiveTimer {
  /// Bundles the stored timer with its task, in the colour of the task's
  /// tracker or list.
  const LiveTaskTimer(this.timer, this.task, this.color);

  /// The stored timer.
  final TaskTimer timer;

  /// What it times.
  final Task task;

  @override
  final Color color;

  @override
  String get name => task.title;

  @override
  bool get isRunning => timer.isRunning;

  @override
  Duration elapsed(DateTime now) => timer.elapsed(now);

  @override
  bool operator ==(Object other) =>
      other is LiveTaskTimer && other.timer == timer && other.task == task && other.color == color;

  @override
  int get hashCode => Object.hash(timer, task, color);
}

/// Follows the live timer. It tells its listeners when the timer starts,
/// pauses, resumes or ends, or when what it times changes; not every second.
class LiveTimerWatcher extends ChangeNotifier implements ValueListenable<LiveTimer?> {
  /// Follows the timers stored in [_repositories].
  LiveTimerWatcher(this._repositories) {
    _subscriptions = <StreamSubscription<void>>[
      _repositories.timer.watch().listen((state) {
        _state = state;
        _trackerTimerKnown = true;
        _update();
      }),
      _repositories.tasks.timer.watch().listen((timer) {
        _taskTimer = timer;
        _taskTimerKnown = true;
        if (timer?.taskId != _taskId) _followTask(timer?.taskId);
        _update();
      }),
      _repositories.trackers.watchAll().listen((trackers) {
        _trackers = trackers;
        _update();
      }),
      _repositories.tasks.lists.watchAll().listen((lists) {
        _lists = lists;
        _update();
      }),
    ];
  }

  final Repositories _repositories;
  late final List<StreamSubscription<void>> _subscriptions;
  StreamSubscription<Task?>? _taskSubscription;

  TimerState? _state;
  TaskTimer? _taskTimer;
  bool _trackerTimerKnown = false;
  bool _taskTimerKnown = false;
  List<Tracker>? _trackers;
  List<TaskList>? _lists;
  String? _taskId;
  Task? _task;
  bool _taskKnown = true;
  bool _ready = false;

  LiveTimer? _value;

  @override
  LiveTimer? get value => _value;

  /// Whether the stored timers have been read; until then [value] is `null`
  /// without meaning that no timer is live.
  bool get isReady => _ready;

  void _followTask(String? id) {
    unawaited(_taskSubscription?.cancel());
    _taskSubscription = null;
    _taskId = id;
    _task = null;
    _taskKnown = id == null;
    if (id == null) return;
    _taskSubscription = _repositories.tasks.tasks.watch(id).listen((task) {
      _task = task;
      _taskKnown = true;
      _update();
    });
  }

  void _update() {
    final (trackers, lists) = (_trackers, _lists);
    if (trackers == null || lists == null) return;
    if (!_trackerTimerKnown || !_taskTimerKnown || !_taskKnown) return;
    final next = _read(trackers, lists);
    if (_ready && next == _value) return;
    _ready = true;
    _value = next;
    notifyListeners();
  }

  LiveTimer? _read(List<Tracker> trackers, List<TaskList> lists) {
    if (_state case final state?) {
      final tracker = trackers.where((tracker) => tracker.id == state.trackerId).firstOrNull;
      if (tracker != null) return LiveTrackerTimer(state, tracker);
    }
    final (timer, task) = (_taskTimer, _task);
    if (timer == null || task == null || task.isDeleted) return null;
    return LiveTaskTimer(timer, task, colorOfTask(task, lists: lists, trackers: trackers));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_taskSubscription?.cancel());
    super.dispose();
  }
}

/// The colour a task is shown in: that of its list, else of its tracker, else
/// plain white.
Color colorOfTask(
  Task task, {
  required Iterable<TaskList> lists,
  Iterable<Tracker> trackers = const <Tracker>[],
}) {
  for (final list in lists) {
    if (list.id == task.listId) return Color(list.color);
  }
  for (final tracker in trackers) {
    if (tracker.id == task.trackerId) return Color(tracker.color);
  }
  return AppColors.ink;
}
