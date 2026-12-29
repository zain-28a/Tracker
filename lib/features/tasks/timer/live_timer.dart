import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories.dart';
import '../../../domain/models/models.dart';
import '../../../domain/tasks/tasks.dart';

/// A timer that is running or paused, whatever it times.
sealed class LiveTimer {
  const LiveTimer();

  /// Names what is being timed among everything that can be: there is at most
  /// one timer for each (owner decision 61).
  String get id;

  /// When it was started.
  DateTime get startedAt;

  /// When it was paused, or `null` while it runs.
  DateTime? get pausedAt;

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

  /// The id of the timer of the tracker with [trackerId].
  static String idOf(String trackerId) => 'tracker:$trackerId';

  @override
  String get id => idOf(tracker.id);

  @override
  DateTime get startedAt => state.startedAt;

  @override
  DateTime? get pausedAt => state.pausedAt;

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

  /// The id of the timer of the task with [taskId].
  static String idOf(String taskId) => 'task:$taskId';

  @override
  String get id => idOf(task.id);

  @override
  DateTime get startedAt => timer.startedAt;

  @override
  DateTime? get pausedAt => timer.pausedAt;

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

/// Which of the live timers is in front, wherever they are shown as a stack:
/// the tile on Today and the chip in the bar show the same one.
///
/// It keeps no timers itself. It is one for the whole app
/// (`AppServices.frontTimer`) and lasts as long as the app is open.
class FrontTimer extends ChangeNotifier {
  String? _id;
  List<String> _order = const <String>[];

  /// Brings the timer with [id] to the front; it need not be known yet.
  void show(String id) {
    if (_id == id) return;
    _id = id;
    notifyListeners();
  }

  /// The place in [timers] of the one in front. When that one has ended, the
  /// one that was behind it comes forward.
  int indexIn(List<LiveTimer> timers) {
    if (timers.isEmpty) return 0;
    final order = <String>[for (final timer in timers) timer.id];
    var index = _id == null ? 0 : order.indexOf(_id!);
    if (index < 0) {
      final old = _order.indexOf(_id!);
      index = old < 0 || old >= order.length ? 0 : old;
    }
    _id = order[index];
    _order = order;
    return index;
  }
}

/// Follows every live timer, of trackers and of tasks: the one started last
/// comes first. It tells its listeners when a timer starts, pauses, resumes or
/// ends, or when what it times changes; not every second.
class LiveTimers extends ChangeNotifier implements ValueListenable<List<LiveTimer>> {
  /// Follows the timers stored in [repositories].
  LiveTimers(Repositories repositories) {
    _subscriptions = <StreamSubscription<void>>[
      repositories.timers.watchAll().listen((timers) => _store(() => _ofTrackers = timers)),
      repositories.tasks.timers.watchAll().listen((timers) => _store(() => _ofTasks = timers)),
      repositories.trackers.watchAll().listen((trackers) => _store(() => _trackers = trackers)),
      repositories.tasks.lists.watchAll().listen((lists) => _store(() => _lists = lists)),
      repositories.tasks.tasks.watchAll().listen((tasks) => _store(() => _tasks = tasks)),
    ];
  }

  late final List<StreamSubscription<void>> _subscriptions;
  List<TimerState>? _ofTrackers;
  List<TaskTimer>? _ofTasks;
  List<Tracker>? _trackers;
  List<TaskList>? _lists;
  List<Task>? _tasks;
  List<LiveTimer>? _value;

  @override
  List<LiveTimer> get value => _value ?? const <LiveTimer>[];

  /// Whether the stored timers have been read; until then [value] is empty
  /// without meaning that no timer is live.
  bool get isReady => _value != null;

  /// Whether the task with [taskId] is being timed.
  bool isTimingTask(String taskId) => value.any((timer) => timer.id == LiveTaskTimer.idOf(taskId));

  void _store(VoidCallback change) {
    change();
    final (ofTrackers, ofTasks) = (_ofTrackers, _ofTasks);
    final (trackers, lists, tasks) = (_trackers, _lists, _tasks);
    if (ofTrackers == null || ofTasks == null) return;
    if (trackers == null || lists == null || tasks == null) return;
    // A timer whose tracker or task is gone, or not read yet, is not shown.
    final next =
        <LiveTimer>[
          for (final state in ofTrackers)
            for (final tracker in trackers)
              if (tracker.id == state.trackerId) LiveTrackerTimer(state, tracker),
          for (final timer in ofTasks)
            for (final task in tasks)
              if (task.id == timer.taskId)
                LiveTaskTimer(timer, task, colorOfTask(task, lists: lists, trackers: trackers)),
        ]..sort((a, b) {
          final byStart = b.startedAt.compareTo(a.startedAt);
          return byStart != 0 ? byStart : a.id.compareTo(b.id);
        });
    if (_value != null && listEquals(next, _value)) return;
    _value = List<LiveTimer>.unmodifiable(next);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}

/// Reads every live timer once, in the order of [LiveTimers].
Future<List<LiveTimer>> readLiveTimers(Repositories repositories) async {
  final timers = LiveTimers(repositories);
  if (!timers.isReady) {
    final ready = Completer<void>();
    timers.addListener(() {
      if (!ready.isCompleted) ready.complete();
    });
    await ready.future;
  }
  final value = timers.value;
  timers.dispose();
  return value;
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
