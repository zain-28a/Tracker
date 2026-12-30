import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/settings/settings_controller.dart';
import '../../core/time/clock.dart';
import '../../data/repositories.dart';
import '../../domain/models/models.dart';
import '../../domain/screen_time/screen_time.dart';
import 'today_snapshot.dart';

/// Keeps a [TodaySnapshot] of the current logical day up to date.
///
/// It follows the trackers, the entries and the timers, and moves on to the
/// new day by itself: when the day ends while the app is open, when the app
/// comes back after the end, and when the day start hour changes.
class TodayController extends ChangeNotifier {
  /// Starts following the data.
  TodayController({
    required this._clock,
    required this._settings,
    required this._repositories,
    Stream<List<ScreenDay>>? screenDays,
  }) {
    _screenSub = screenDays?.listen((days) {
      _screenDays = days;
      _update();
    });
    _trackersSub = _repositories.trackers.watchAll().listen((trackers) {
      _trackers = trackers;
      _update();
    });
    _timerSub = _repositories.timers.watchAll().listen((timers) {
      _timers = timers;
      _update();
    });
    _settings.addListener(_checkDay);
    _lifecycle = AppLifecycleListener(onPause: () => _wake?.cancel(), onResume: _checkDay);
    _checkDay();
  }

  final Clock _clock;
  final SettingsController _settings;
  final Repositories _repositories;

  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<List<Tracker>> _trackersSub;
  late final StreamSubscription<List<TimerState>> _timerSub;
  StreamSubscription<List<Entry>>? _entriesSub;
  StreamSubscription<List<ScreenDay>>? _screenSub;
  List<ScreenDay> _screenDays = const <ScreenDay>[];

  List<Tracker>? _trackers;
  List<Entry>? _entries;
  List<TimerState>? _timers;
  LogicalDate? _date;
  LogicalDay? _day;
  Timer? _wake;

  /// The screen's content, or `null` until the first read has finished. While
  /// a new day is being read, the last snapshot stays.
  TodaySnapshot? get snapshot => _snapshot;
  TodaySnapshot? _snapshot;

  /// The clock is looked at this often rather than once at the end of the
  /// day: timers stand still while a device sleeps, and the user may change
  /// the time.
  static const Duration _longestSleep = Duration(minutes: 1);

  void _checkDay() {
    final day = _settings.value.logicalDay;
    final date = day.today(_clock);
    if (date != _date || day != _day) {
      _date = date;
      _day = day;
      _entries = null;
      _entriesSub?.cancel();
      final range = TodaySnapshot.entryRange(date);
      _entriesSub = _repositories.entries.watchRange(range.first, range.last).listen((entries) {
        _entries = entries;
        _update();
      });
    }
    _wake?.cancel();
    final left = day.endOf(date).difference(_clock.now());
    _wake = Timer(left < _longestSleep ? left : _longestSleep, _checkDay);
  }

  void _update() {
    final trackers = _trackers;
    final entries = _entries;
    final timers = _timers;
    if (trackers == null || entries == null || timers == null) return;
    _snapshot = TodaySnapshot.of(
      date: _date!,
      day: _day!,
      trackers: trackers,
      entries: entries,
      timers: timers,
      screenDays: _screenDays,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _wake?.cancel();
    _lifecycle.dispose();
    _settings.removeListener(_checkDay);
    _trackersSub.cancel();
    _timerSub.cancel();
    _entriesSub?.cancel();
    _screenSub?.cancel();
    super.dispose();
  }
}
