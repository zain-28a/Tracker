import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../app/app_scope.dart';
import '../../domain/agenda/agenda.dart';
import '../../domain/models/models.dart';
import '../../domain/tasks/tasks.dart';
import '../planning/day_watcher.dart';
import '../tasks/timer/live_timer.dart';
import 'timeline_model.dart';

/// Follows everything the timeline shows and keeps a [TimelineModel] of it.
///
/// Entries, sessions and occurrences of repeating appointments are read for a
/// window of whole years around the view; [cover] widens it as the user
/// travels.
class TimelineSource extends ChangeNotifier {
  /// Starts following the data behind [app].
  TimelineSource(this.app)
    : day = DayWatcher(app.clock, app.settings),
      _live = LiveTimerWatcher(app.repositories) {
    final today = day.date;
    _window = TimelineModel.windowFor(today.addDays(-365), today.addDays(240));
    final tasks = app.repositories.tasks;
    _steady = <StreamSubscription<void>>[
      app.repositories.trackers.watchAll().listen((all) => _store(() => _trackers = all)),
      tasks.lists.watchAll().listen((lists) => _store(() => _lists = lists)),
      tasks.tasks.watchAll().listen((all) => _store(() => _tasks = all)),
    ];
    _live.addListener(_schedule);
    day.addListener(_read);
    _read();
  }

  /// The app's services.
  final AppServices app;

  /// The current logical day and its rule.
  final DayWatcher day;

  final LiveTimerWatcher _live;
  late final List<StreamSubscription<void>> _steady;
  final List<StreamSubscription<void>> _windowed = <StreamSubscription<void>>[];

  late (LogicalDate, LogicalDate) _window;
  List<Tracker>? _trackers;
  List<TaskList>? _lists;
  List<Task>? _tasks;
  List<Entry>? _entries;
  List<TaskSession>? _sessions;
  Agenda? _agenda;
  TimelinePreview? _preview;
  bool _isScheduled = false;
  bool _isDisposed = false;

  /// What there is to show, or null until everything has been read once.
  TimelineModel? get model => _model;
  TimelineModel? _model;

  /// Makes sure the days from [first] to [last] are read.
  void cover(DateTime first, DateTime last) {
    final (from, to) = _window;
    final needed = TimelineModel.windowFor(day.rule.dateOf(first), day.rule.dateOf(last));
    if (!needed.$1.isBefore(from) && !needed.$2.isAfter(to)) return;
    _window = (needed.$1.isBefore(from) ? needed.$1 : from, needed.$2.isAfter(to) ? needed.$2 : to);
    _read();
  }

  /// Shows an item where it was dropped until its change is stored, or puts it
  /// back with null.
  void preview(TimelinePreview? preview) {
    _preview = preview;
    _build();
  }

  void _read() {
    for (final subscription in _windowed) {
      unawaited(subscription.cancel());
    }
    final (first, last) = _window;
    _windowed
      ..clear()
      ..addAll(<StreamSubscription<void>>[
        app.repositories.entries
            .watchRange(first, last)
            .listen((entries) => _store(() => _entries = entries)),
        app.repositories.tasks.sessions
            .watchRange(first, last)
            .listen((sessions) => _store(() => _sessions = sessions)),
        // Read anew with the rule of the day as well: an agenda keeps its own.
        app.appointments.watchAgenda().listen((agenda) => _store(() => _agenda = agenda)),
      ]);
  }

  void _store(VoidCallback change) {
    change();
    _schedule();
  }

  /// One change often reaches several streams at once: they are told together.
  void _schedule() {
    if (_isScheduled) return;
    _isScheduled = true;
    scheduleMicrotask(() {
      _isScheduled = false;
      if (!_isDisposed) _build();
    });
  }

  void _build() {
    final (trackers, lists, tasks) = (_trackers, _lists, _tasks);
    final (entries, sessions, agenda) = (_entries, _sessions, _agenda);
    if (trackers == null || lists == null || tasks == null) return;
    if (entries == null || sessions == null || agenda == null || !_live.isReady) return;
    final (first, last) = _window;
    _model = TimelineModel.of(
      rule: day.rule,
      now: app.clock.now().toLocal(),
      trackers: trackers,
      entries: entries,
      sessions: sessions,
      lists: lists,
      tasks: tasks,
      appointments: agenda.onDays(first, last),
      live: _live.value,
      preview: _preview,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    for (final subscription in <StreamSubscription<void>>[..._steady, ..._windowed]) {
      unawaited(subscription.cancel());
    }
    _live.dispose();
    day.dispose();
    super.dispose();
  }
}
