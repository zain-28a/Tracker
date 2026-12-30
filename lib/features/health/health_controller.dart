import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../../app/app_scope.dart';
import '../../data/health/health_source.dart';
import '../../domain/health/health_data.dart';

/// Where reading the health store stands.
enum HealthStatus {
  /// Switched off in Settings: nothing is asked or read.
  off,

  /// Not known yet.
  checking,

  /// The device cannot do it.
  unavailable,

  /// Health Connect has to be installed or updated.
  needsInstall,

  /// Neither sleep nor heart rate may be read: never asked, refused, or taken
  /// back later.
  needsPermission,

  /// Read. There may still be nothing in it.
  ready,

  /// The store answered with an error.
  failed,
}

/// Reads the last [dayCount] logical days of sleep and heart rate, and keeps
/// them right: it reads again when the app comes back (permissions may have
/// changed meanwhile), when the settings change and when the day turns over.
class HealthController extends ChangeNotifier {
  /// Starts reading at once.
  HealthController(this.services) {
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    services.settings.addListener(_settingsChanged);
    _seen = _key;
    unawaited(refresh());
  }

  /// The days shown, today included.
  static const int dayCount = 7;

  /// The app's services.
  final AppServices services;

  late final AppLifecycleListener _lifecycle;
  late (bool, int) _seen;
  Timer? _nextDay;
  int _run = 0;
  bool _disposed = false;

  HealthStatus _status = HealthStatus.checking;
  HealthGrant _grant = (sleep: false, heart: false);
  List<HealthDay> _days = const <HealthDay>[];

  /// The state of the reading.
  HealthStatus get status => _status;

  /// What may be read.
  HealthGrant get grant => _grant;

  /// Oldest first, today last. Empty unless [status] is ready.
  List<HealthDay> get days => _days;

  /// The latest day with sleep.
  HealthDay? get lastSleep => _days.reversed.where((d) => d.hasSleep).firstOrNull;

  /// The latest day with heart readings.
  HealthDay? get lastHeart => _days.reversed.where((d) => d.heart != null).firstOrNull;

  (bool, int) get _key => (services.settings.value.healthEnabled, services.logicalDay.startHour);

  void _settingsChanged() {
    if (_key == _seen) return;
    _seen = _key;
    unawaited(refresh());
  }

  /// Asks the store again.
  Future<void> refresh() async {
    if (_disposed) return;
    // A later call makes this one's answer stale.
    final run = ++_run;
    void show(HealthStatus status, {HealthGrant? grant, List<HealthDay>? days}) {
      if (_disposed || run != _run) return;
      _status = status;
      _grant = grant ?? (sleep: false, heart: false);
      _days = days ?? const <HealthDay>[];
      notifyListeners();
    }

    _nextDay?.cancel();
    final source = services.health;
    if (!source.isSupported || !services.settings.value.healthEnabled) {
      return show(HealthStatus.off);
    }
    _scheduleNextDay();
    try {
      switch (await source.availability()) {
        case HealthAvailability.unavailable:
          return show(HealthStatus.unavailable);
        case HealthAvailability.needsInstall:
          return show(HealthStatus.needsInstall);
        case HealthAvailability.available:
      }
      final grant = await source.granted();
      if (!grant.sleep && !grant.heart) return show(HealthStatus.needsPermission);
      final day = services.logicalDay;
      final dates = day.lastDays(services.today, dayCount).toList();
      final from = day.startOf(dates.first);
      final to = services.clock.now();
      final sleep = grant.sleep ? await source.sleep(from, to) : const SleepData();
      final heart = grant.heart ? await source.heartRate(from, to) : const <HeartSample>[];
      show(
        HealthStatus.ready,
        grant: grant,
        days: healthDays(dates, day: day, sleep: sleep, heart: heart),
      );
    } catch (error, stack) {
      // Health Connect can refuse for reasons of its own, such as too many
      // reads; the screen says so and offers to try again.
      debugPrint('Reading health data failed: $error\n$stack');
      show(HealthStatus.failed);
    }
  }

  /// Shows the permission screen, or the install page, then reads again.
  Future<void> connect() async {
    try {
      switch (_status) {
        case HealthStatus.needsInstall:
          await services.health.install();
        case HealthStatus.failed:
          break;
        default:
          await services.health.requestAccess();
      }
    } catch (error) {
      debugPrint('Connecting to Health Connect failed: $error');
    }
    await refresh();
  }

  void _scheduleNextDay() {
    final wait = services.logicalDay.endOf(services.today).difference(services.clock.now());
    _nextDay = Timer(wait + const Duration(seconds: 1), () => unawaited(refresh()));
  }

  @override
  void dispose() {
    _disposed = true;
    _nextDay?.cancel();
    _lifecycle.dispose();
    services.settings.removeListener(_settingsChanged);
    super.dispose();
  }
}
