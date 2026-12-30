import 'dart:async';

import '../../../domain/models/models.dart';
import '../../../domain/screen_time/screen_time.dart';
import 'analytics_period.dart';
import 'analytics_report.dart';
import 'period_controller.dart';

/// Feeds the analytics screen: follows the trackers, categories and entries
/// and works out one [AnalyticsReport] per change.
class AnalyticsController extends PeriodController {
  /// Starts following the data.
  AnalyticsController(super.services) {
    final repositories = services.repositories;
    _trackersSub = repositories.trackers.watchAll().listen((trackers) {
      _trackers = trackers;
      _rebuild();
    });
    _categoriesSub = repositories.categories.watchAll().listen((categories) {
      _categories = categories;
      _rebuild();
    });
    _screenSub = services.screenTime.watchDays().listen((days) {
      _screenDays = days;
      _rebuild();
    });
    _watchEntries();
  }

  late final StreamSubscription<List<ScreenDay>> _screenSub;
  List<ScreenDay> _screenDays = const <ScreenDay>[];
  late final StreamSubscription<List<Tracker>> _trackersSub;
  late final StreamSubscription<List<Category>> _categoriesSub;
  StreamSubscription<List<Entry>>? _entriesSub;

  List<Tracker>? _trackers;
  List<Category>? _categories;
  List<Entry>? _entries;
  AnalyticsPeriod? _entriesFor;
  LogicalDate? _earliestEntry;
  AnalyticsReport? _report;

  /// The latest report, or `null` before the first data. While another
  /// period loads, the previous report stays.
  AnalyticsReport? get report => _report;

  @override
  LogicalDate? get earliest {
    var first = _earliestEntry;
    for (final tracker in _trackers ?? const <Tracker>[]) {
      if (tracker.history.isEmpty) continue;
      final from = tracker.history.first.effectiveFrom;
      if (first == null || from.isBefore(first)) first = from;
    }
    for (final day in _screenDays) {
      if (day.limit != null && (first == null || day.day.isBefore(first))) first = day.day;
    }
    return first;
  }

  @override
  void onPeriodChanged() {
    _minute?.cancel();
    _watchEntries();
  }

  void _watchEntries() {
    _entriesSub?.cancel();
    final wanted = period;
    final (first, last) = AnalyticsReport.rangeFor(wanted);
    _entriesSub = services.repositories.entries.watchRange(first, last).listen((entries) {
      _entries = entries;
      _entriesFor = wanted;
      _rebuild();
      _lookFurtherBack(first);
    });
  }

  /// Entries may be older than their tracker, when logged for an earlier day.
  Future<void> _lookFurtherBack(LogicalDate before) async {
    final ids = <String>{for (final t in _trackers ?? const <Tracker>[]) t.id};
    final older = await services.repositories.entries.inRange(
      LogicalDate(1970, 1, 1),
      before.previous,
    );
    if (_disposed) return;
    LogicalDate? first;
    for (final entry in <Entry>[...older, ...?_entries]) {
      if (ids.isNotEmpty && !ids.contains(entry.trackerId)) continue;
      if (first == null || entry.day.isBefore(first)) first = entry.day;
    }
    if (first == _earliestEntry) return;
    _earliestEntry = first;
    notifyListeners();
  }

  void _rebuild() {
    final trackers = _trackers;
    final categories = _categories;
    final entries = _entries;
    if (trackers == null || categories == null || entries == null || _entriesFor != period) return;
    _report = AnalyticsReport.build(
      period: period,
      today: today,
      trackers: trackers,
      categories: categories,
      entries: entries,
      logicalDay: services.logicalDay,
      now: services.clock.now(),
      screenDays: _screenDays,
    );
    _followTheClock();
    notifyListeners();
  }

  Timer? _minute;

  /// The line of today ends at now, so it is redrawn as the minutes pass.
  void _followTheClock() {
    _minute?.cancel();
    if (period.kind != PeriodKind.day || !isCurrent) return;
    final wait = Duration(seconds: 60 - services.clock.now().second);
    _minute = Timer(wait, _rebuild);
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _minute?.cancel();
    _trackersSub.cancel();
    _categoriesSub.cancel();
    _entriesSub?.cancel();
    _screenSub.cancel();
    super.dispose();
  }
}
