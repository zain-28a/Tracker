import 'dart:async';

import '../../../domain/models/models.dart';
import 'period_controller.dart';
import 'tracker_report.dart';

/// Feeds the detail screen of one tracker.
class TrackerDetailController extends PeriodController {
  /// Starts following the tracker with [trackerId] and all of its entries,
  /// which a streak needs.
  TrackerDetailController(super.services, {required this.trackerId, super.kind}) {
    _trackerSub = services.repositories.trackers.watch(trackerId).listen((tracker) {
      _tracker = tracker;
      _trackerLoaded = true;
      _rebuild();
    });
    _entriesSub = services.repositories.entries.watchTracker(trackerId).listen((entries) {
      _entries = entries;
      _rebuild();
    });
  }

  /// The tracker followed.
  final String trackerId;

  late final StreamSubscription<Tracker?> _trackerSub;
  late final StreamSubscription<List<Entry>> _entriesSub;
  Tracker? _tracker;
  bool _trackerLoaded = false;
  List<Entry>? _entries;
  TrackerReport? _report;

  /// The tracker, or `null` while loading or when it is gone.
  Tracker? get tracker => _tracker?.deletedAt == null ? _tracker : null;

  /// Whether the tracker was deleted or never existed.
  bool get isGone => _trackerLoaded && tracker == null;

  /// The latest report, or `null` before the first data.
  TrackerReport? get report => _report;

  @override
  LogicalDate? get earliest {
    var first = tracker?.history.firstOrNull?.effectiveFrom;
    for (final entry in _entries ?? const <Entry>[]) {
      if (first == null || entry.day.isBefore(first)) first = entry.day;
    }
    return first;
  }

  @override
  void onPeriodChanged() => _compute();

  void _compute() {
    final tracker = this.tracker;
    final entries = _entries;
    if (tracker == null || entries == null) {
      if (isGone) _report = null;
      return;
    }
    _report = TrackerReport.build(
      tracker: tracker,
      entries: entries,
      period: period,
      today: today,
      dayStartHour: services.logicalDay.startHour,
    );
  }

  void _rebuild() {
    _compute();
    notifyListeners();
  }

  @override
  void dispose() {
    _trackerSub.cancel();
    _entriesSub.cancel();
    super.dispose();
  }
}
