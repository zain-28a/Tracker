import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/time/logical_day.dart';
import '../../domain/models/models.dart';
import '../../domain/scoring/scoring.dart';

/// A number of days in a row that has just gone up.
@immutable
class StreakRise {
  /// Creates a rise to [days].
  const StreakRise({required this.tracker, required this.days});

  /// The tracker.
  final Tracker tracker;

  /// The days in a row, today included; 2 or more.
  final int days;
}

/// Watches the current day and says when a tracker's days in a row go up:
/// at the moment today's goal is met, once a day for each tracker.
///
/// What is already met when the app opens, or when a tracker first appears, is
/// not news.
class StreakWatcher {
  /// Starts watching. [onRise] takes the longest of the runs that rose
  /// together; [onFall] names a tracker whose day is no longer met.
  StreakWatcher(this._app, {required this.onRise, required this.onFall}) {
    _trackersSub = _app.repositories.trackers.watchAll().listen((trackers) {
      _trackers = trackers;
      _check();
    });
    _app.settings.addListener(_checkDay);
    _lifecycle = AppLifecycleListener(onPause: () => _wake?.cancel(), onResume: _checkDay);
    _checkDay();
  }

  final AppServices _app;

  /// Called with a run that rose.
  final ValueChanged<StreakRise> onRise;

  /// Called with the id of a tracker whose day is no longer met.
  final ValueChanged<String> onFall;

  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<List<Tracker>> _trackersSub;
  StreamSubscription<List<Entry>>? _entriesSub;
  Timer? _wake;

  List<Tracker>? _trackers;
  List<Entry>? _entries;
  LogicalDate? _date;

  /// Whether each tracker's day was met when last looked at.
  final Map<String, bool> _met = <String, bool>{};

  /// One check at a time, in the order the changes came.
  Future<void> _queue = Future<void>.value();
  bool _disposed = false;

  void _checkDay() {
    final day = _app.settings.value.logicalDay;
    final date = day.today(_app.clock);
    if (date != _date) {
      _date = date;
      _entries = null;
      _met.clear();
      _entriesSub?.cancel();
      // The whole week: a goal of N times a week is scored over it.
      final start = date.addDays(-((date.weekday - kWeekStart) % 7));
      _entriesSub = _app.repositories.entries.watchRange(start, start.addDays(6)).listen((entries) {
        _entries = entries;
        _check();
      });
    }
    _wake?.cancel();
    final left = day.endOf(date).difference(_app.clock.now());
    const longest = Duration(minutes: 1);
    _wake = Timer(left < longest ? left : longest, _checkDay);
  }

  void _check() {
    final trackers = _trackers;
    final entries = _entries;
    final date = _date;
    if (trackers == null || entries == null || date == null) return;
    final risen = <Tracker>[];
    for (final tracker in trackers) {
      if (tracker.isArchived) continue;
      final result = TrackerScorer(tracker: tracker, entries: entries).on(date);
      final met = result.isScheduled && result.isMet;
      final before = _met[tracker.id];
      _met[tracker.id] = met;
      if (before == false && met && _app.settings.value.celebratedStreaks[tracker.id] != date.key) {
        risen.add(tracker);
      } else if (before == true && !met) {
        onFall(tracker.id);
      }
    }
    if (risen.isNotEmpty) {
      _queue = _queue.then((_) => _count(risen, date)).catchError((Object error, StackTrace stack) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stack, library: 'disciline streaks'),
        );
      });
    }
  }

  Future<void> _count(List<Tracker> risen, LogicalDate date) async {
    StreakRise? best;
    final counted = <String>[];
    for (final tracker in risen) {
      final entries = await _app.repositories.entries.watchTracker(tracker.id).first;
      if (_disposed) return;
      final days = TrackerScorer(tracker: tracker, entries: entries).streak(date).current;
      if (days < 2) continue;
      counted.add(tracker.id);
      if (best == null || days > best.days) best = StreakRise(tracker: tracker, days: days);
    }
    if (best == null || date != _date) return;
    unawaited(
      _app.settings.update(
        (s) => s.copyWith(
          celebratedStreaks: <String, int>{
            ...s.celebratedStreaks,
            for (final id in counted) id: date.key,
          },
        ),
      ),
    );
    onRise(best);
  }

  /// Stops watching.
  void dispose() {
    _disposed = true;
    _wake?.cancel();
    _lifecycle.dispose();
    _app.settings.removeListener(_checkDay);
    _trackersSub.cancel();
    _entriesSub?.cancel();
  }
}
