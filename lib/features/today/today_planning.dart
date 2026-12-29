import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;

import '../../app/app_scope.dart';
import '../../domain/agenda/occurrence.dart';
import '../../domain/models/tracker.dart';
import '../../domain/tasks/tasks.dart';
import '../planning/day_watcher.dart';
import '../tasks/timer/live_timer.dart';

/// The plan and the appointments of the current logical day, the tasks left
/// over from earlier ones, and the live task timer. It moves on to the new day
/// by itself.
class TodayPlanning extends ChangeNotifier {
  /// Starts following the data behind [app].
  TodayPlanning(this.app)
    : day = DayWatcher(app.clock, app.settings),
      _timer = LiveTimerWatcher(app.repositories) {
    final repositories = app.repositories;
    _subscriptions = <StreamSubscription<void>>[
      repositories.tasks.lists.watchAll().listen((lists) => _store(() => _lists = lists)),
      repositories.trackers.watchAll().listen((all) => _store(() => _trackers = all)),
    ];
    _timer.addListener(_tell);
    day.addListener(_followDay);
    _followDay();
  }

  /// The app's services.
  final AppServices app;

  /// The current logical day.
  final DayWatcher day;

  final LiveTimerWatcher _timer;
  late final List<StreamSubscription<void>> _subscriptions;
  final List<StreamSubscription<void>> _ofDay = <StreamSubscription<void>>[];

  List<TaskList>? _lists;
  List<Tracker>? _trackers;
  List<Task>? _plan;
  List<Task>? _leftOver;
  List<AppointmentOccurrence>? _appointments;

  /// Whether everything has been read once.
  bool get isReady =>
      _lists != null &&
      _trackers != null &&
      _plan != null &&
      _leftOver != null &&
      _appointments != null &&
      _timer.isReady;

  /// The tasks planned for today, finished ones included, in plan order.
  List<Task> get plan => _plan ?? const <Task>[];

  /// The open tasks of earlier days, which wait for an answer.
  int get leftOverCount => _leftOver?.length ?? 0;

  /// Whether the plan has anything to show.
  bool get hasPlan => plan.isNotEmpty || leftOverCount > 0;

  /// Today's appointments, in calendar order.
  List<AppointmentOccurrence> get appointments => _appointments ?? const <AppointmentOccurrence>[];

  /// The live timer, when it times a task.
  LiveTaskTimer? get taskTimer => switch (_timer.value) {
    final LiveTaskTimer timer => timer,
    _ => null,
  };

  /// The colour of [task].
  Color colorOf(Task task) => colorOfTask(
    task,
    lists: _lists ?? const <TaskList>[],
    trackers: _trackers ?? const <Tracker>[],
  );

  /// The name of the list [task] is in, if it still exists.
  String? listNameOf(Task task) =>
      _lists?.where((list) => list.id == task.listId).firstOrNull?.name;

  void _followDay() {
    for (final subscription in _ofDay) {
      unawaited(subscription.cancel());
    }
    final date = day.date;
    final order = TaskPlanning.planOrder(day.rule);
    final tasks = app.repositories.tasks.tasks;
    _ofDay
      ..clear()
      ..addAll(<StreamSubscription<void>>[
        tasks.watchPlan(date).listen((plan) => _store(() => _plan = plan..sort(order))),
        tasks.watchLeftOver(date).listen((tasks) => _store(() => _leftOver = tasks)),
        app.appointments
            .watchDays(date, date)
            .listen((appointments) => _store(() => _appointments = appointments)),
      ]);
  }

  void _store(VoidCallback change) {
    change();
    _tell();
  }

  void _tell() {
    if (isReady) notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in <StreamSubscription<void>>[..._subscriptions, ..._ofDay]) {
      unawaited(subscription.cancel());
    }
    _timer.dispose();
    day.dispose();
    super.dispose();
  }
}
