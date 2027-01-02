import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../app/app_scope.dart';
import '../../../domain/insights/insights.dart';
import '../../../domain/models/models.dart';
import '../../../domain/screen_time/screen_time.dart';
import '../../../domain/scoring/scoring.dart';
import '../../../domain/tasks/tasks.dart';
import '../../planning/day_watcher.dart';

/// Everything the insights are read from, at one moment. Each part is worked
/// out when it is first asked for, and once.
class InsightsData {
  /// Creates the data.
  InsightsData({
    required List<Tracker> trackers,
    required Iterable<Entry> entries,
    required List<Task> tasks,
    required List<TaskSession> sessions,
    required LogicalDate today,
    required DateTime now,
    required LogicalDay rule,
    Iterable<ScreenDay> screenDays = const <ScreenDay>[],
  }) : this._(
         TrackerHistory.all(trackers, entries),
         tasks: tasks,
         sessions: sessions,
         today: today,
         now: now,
         rule: rule,
         screenDays: screenDays,
       );

  InsightsData._(
    this.histories, {
    required this.tasks,
    required this.sessions,
    required this.today,
    required this.now,
    required this.rule,
    required Iterable<ScreenDay> screenDays,
  }) : screen = screenScorer(screenDays, beside: histories.map((h) => h.scorer));

  /// Each tracker with its entries.
  final List<TrackerHistory> histories;

  /// The screen time limit's days, which count in the overall adherence only.
  final TrackerScorer? screen;

  /// Every task.
  final List<Task> tasks;

  /// Every session on a task.
  final List<TaskSession> sessions;

  /// The logical day it was read on.
  final LogicalDate today;

  /// The moment it was read at.
  final DateTime now;

  /// When a day starts.
  final LogicalDay rule;

  /// Scores everything that enters the overall adherence.
  late final List<TrackerScorer> scorers = <TrackerScorer>[
    for (final h in histories) h.scorer,
    ?screen,
  ];

  /// The tracker with [id].
  TrackerHistory? history(String? id) => histories.where((h) => h.id == id).firstOrNull;

  /// Whether anything was ever logged.
  late final bool hasEntries = histories.any((h) => h.entries.any((entry) => !entry.isSkip));

  /// The bests of all goals together.
  late final List<PersonalRecord> overallRecords = PersonalRecords.overall(
    histories,
    today,
    also: screen,
  );

  /// The bests of each tracker that has any.
  late final Map<TrackerHistory, List<PersonalRecord>> trackerRecords =
      <TrackerHistory, List<PersonalRecord>>{
        for (final history in histories)
          if (PersonalRecords.of(history, today) case final records when records.isNotEmpty)
            history: records,
      };

  /// The runs and misses of each tracker with a goal.
  late final Map<TrackerHistory, RunHistory> runs = <TrackerHistory, RunHistory>{
    for (final history in histories)
      if (RunHistory.of(history.scorer, today) case final runs when runs.runs.isNotEmpty)
        history: runs,
  };

  /// The last whole weeks.
  late final Trend trend = Trend.of(scorers, today);

  /// The days that habits of the week are read from.
  late final DateSpan weekdayWindow = DateSpan(
    today.addDays(-WeekdayProfile.windowDays),
    today.previous,
  );

  /// The days that habits of the day are read from.
  late final DateSpan hourWindow = DateSpan(today.addDays(-HourProfile.windowDays), today.previous);

  /// The days of the week by adherence to all goals.
  late final WeekdayProfile weekdays = WeekdayProfile.ofAdherence(scorers, weekdayWindow);

  /// The hours at which anything is logged.
  late final HourProfile hours = HourProfile.of(histories, hourWindow, rule);

  /// Trackers that move together.
  late final List<Relation> relations = Relations.find(histories, today);

  /// The tasks of the last thirty days.
  late final TaskInsight recentTasks = TaskInsight.of(
    tasks,
    sessions,
    DateSpan(today.addDays(-30), today.previous),
    now: now,
    rule: rule,
  )!;
}

/// Follows the records and keeps [InsightsData] up to date. A change is
/// answered after a short pause, since entries often come in a row.
class InsightsController extends ChangeNotifier {
  /// Starts following the records of [services].
  InsightsController(this.services) : _day = DayWatcher(services.clock, services.settings) {
    final repositories = services.repositories;
    _subscriptions = <StreamSubscription<void>>[
      repositories.trackers.watchAll().listen((all) => _store(() => _trackers = all)),
      repositories.entries
          .watchRange(LogicalDate(1970, 1, 1), LogicalDate(2999, 12, 31))
          .listen((all) => _store(() => _entries = all)),
      repositories.tasks.tasks.watchAll().listen((all) => _store(() => _tasks = all)),
      repositories.tasks.sessions.watchAll().listen((all) => _store(() => _sessions = all)),
      services.screenTime.watchDays().listen((all) {
        if (all.isEmpty && _screenDays.isEmpty) return;
        _screenDays = all;
        if (_data != null) _later();
      }),
    ];
    _day.addListener(_later);
  }

  /// The app's services.
  final AppServices services;

  final DayWatcher _day;
  late final List<StreamSubscription<void>> _subscriptions;
  List<Tracker>? _trackers;
  List<Entry>? _entries;
  List<Task>? _tasks;
  List<TaskSession>? _sessions;
  List<ScreenDay> _screenDays = const <ScreenDay>[];
  Timer? _wait;

  /// The latest data, or `null` while it is being read.
  InsightsData? get data => _data;
  InsightsData? _data;

  static const Duration _pause = Duration(milliseconds: 300);

  void _store(VoidCallback change) {
    change();
    _data == null ? _build() : _later();
  }

  void _later() {
    _wait?.cancel();
    _wait = Timer(_pause, _build);
  }

  void _build() {
    final trackers = _trackers;
    final entries = _entries;
    final tasks = _tasks;
    final sessions = _sessions;
    if (trackers == null || entries == null || tasks == null || sessions == null) return;
    _data = InsightsData(
      trackers: trackers,
      entries: entries,
      tasks: tasks,
      sessions: sessions,
      today: _day.date,
      now: services.clock.now(),
      rule: _day.rule,
      screenDays: _screenDays,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _wait?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _day.dispose();
    super.dispose();
  }
}
