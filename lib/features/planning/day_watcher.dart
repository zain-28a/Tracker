import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/settings/settings_controller.dart';
import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';

/// The current logical day, told anew when it ends while the app is open,
/// when the app comes back after its end, and when its start hour changes.
class DayWatcher extends ChangeNotifier {
  /// Follows [_clock] under the rule in [_settings].
  DayWatcher(this._clock, this._settings) {
    _settings.addListener(_check);
    _lifecycle = AppLifecycleListener(onPause: () => _wake?.cancel(), onResume: _check);
    _check();
  }

  final Clock _clock;
  final SettingsController _settings;
  late final AppLifecycleListener _lifecycle;
  Timer? _wake;

  LogicalDate? _date;
  LogicalDay? _rule;

  /// The logical day.
  LogicalDate get date => _date!;

  /// The rule it was read by.
  LogicalDay get rule => _rule!;

  /// Looked at this often rather than once at the end of the day: timers
  /// stand still while a device sleeps, and the user may change the time.
  static const Duration _longestSleep = Duration(minutes: 1);

  void _check() {
    final rule = _settings.value.logicalDay;
    final date = rule.today(_clock);
    final changed = _date != null && (date != _date || rule != _rule);
    _date = date;
    _rule = rule;
    _wake?.cancel();
    final left = rule.endOf(date).difference(_clock.now());
    _wake = Timer(left < _longestSleep ? left : _longestSleep, _check);
    if (changed) notifyListeners();
  }

  @override
  void dispose() {
    _wake?.cancel();
    _lifecycle.dispose();
    _settings.removeListener(_check);
    super.dispose();
  }
}
