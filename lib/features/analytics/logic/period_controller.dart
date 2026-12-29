import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../../../app/app_scope.dart';
import '../../../core/time/logical_day.dart';
import 'analytics_period.dart';

/// Holds the period a screen looks at, and keeps "today" right while the
/// screen stays open past the start of a new logical day.
abstract class PeriodController extends ChangeNotifier {
  /// Starts on the period of [kind] that holds today.
  PeriodController(this.services, {PeriodKind kind = PeriodKind.week}) {
    _today = services.today;
    _period = AnalyticsPeriod.containing(kind, _today);
    _lifecycle = AppLifecycleListener(onResume: refreshToday);
    services.settings.addListener(refreshToday);
    _scheduleNextDay();
  }

  /// The app's services.
  final AppServices services;

  late LogicalDate _today;
  late AnalyticsPeriod _period;
  late final AppLifecycleListener _lifecycle;
  Timer? _nextDay;
  int _step = 0;

  /// The current logical day.
  LogicalDate get today => _today;

  /// The period on screen.
  AnalyticsPeriod get period => _period;

  /// Which way the last change went: -1 back, 1 forward, 0 a new length. The
  /// label slides accordingly.
  int get step => _step;

  /// The first day there is anything to show for, or `null` when unknown.
  LogicalDate? get earliest;

  /// Whether the period holds today.
  bool get isCurrent => _period.contains(_today);

  /// Whether there is an earlier period with something in it.
  bool get canGoBack {
    final first = earliest;
    return first != null && !_period.previous.last.isBefore(first);
  }

  /// Whether there is a later period that has begun.
  bool get canGoForward => !_period.next.first.isAfter(_today);

  /// Shows a different length of time.
  void setKind(PeriodKind kind) {
    if (kind != _period.kind) _show(_period.withKind(kind, _today), 0);
  }

  /// Goes one period back.
  void goBack() {
    if (canGoBack) _show(_period.previous, -1);
  }

  /// Goes one period forward.
  void goForward() {
    if (canGoForward) _show(_period.next, 1);
  }

  /// Returns to the period that holds today.
  void goToCurrent() {
    if (!isCurrent) _show(AnalyticsPeriod.containing(_period.kind, _today), 1);
  }

  void _show(AnalyticsPeriod period, int step) {
    _period = period;
    _step = step;
    onPeriodChanged();
    notifyListeners();
  }

  /// Called when [period] or [today] changed, before listeners hear of it.
  @protected
  void onPeriodChanged();

  /// Takes the logical day from the clock again. A screen that was showing
  /// the current period moves on to the new one.
  void refreshToday() {
    _scheduleNextDay();
    final now = services.today;
    if (now == _today) return;
    final wasCurrent = isCurrent;
    _today = now;
    if (wasCurrent && !isCurrent) {
      _period = AnalyticsPeriod.containing(_period.kind, now);
      _step = 1;
    }
    onPeriodChanged();
    notifyListeners();
  }

  void _scheduleNextDay() {
    _nextDay?.cancel();
    final wait = services.logicalDay.endOf(services.today).difference(services.clock.now());
    _nextDay = Timer(wait + const Duration(seconds: 1), refreshToday);
  }

  @override
  void dispose() {
    _nextDay?.cancel();
    _lifecycle.dispose();
    services.settings.removeListener(refreshToday);
    super.dispose();
  }
}
