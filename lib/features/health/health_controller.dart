import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../../app/app_scope.dart';
import '../../core/error_detail.dart';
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
  HealthController(this.services) : _length = dayCount, _heartToo = true, _wanted = null {
    _begin();
  }

  /// Reads the sleep of the last [days] days only, and none at all while
  /// [wanted] says no; then it just finds out whether it could. It follows
  /// the app's return, not the turn of the day.
  HealthController.sleepOnly(
    this.services, {
    required int days,
    required bool Function() this._wanted,
  }) : _length = days,
       _heartToo = false {
    _begin();
  }

  final int _length;
  final bool _heartToo;
  final bool Function()? _wanted;

  void _begin() {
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

  /// What kind of error stopped a reading, for the user to pass on; `null`
  /// when all went well.
  String? get errorDetails => _error;
  String? _error;

  /// Whether the sleep, or the heart rate, was allowed and still not read.
  ({bool sleep, bool heart}) get unread => _unread;
  ({bool sleep, bool heart}) _unread = (sleep: false, heart: false);

  /// Whether asking was of no use: only the pages of the system are left.
  bool get needsSettings => _needsSettings;
  bool _needsSettings = false;

  /// What may be read.
  HealthGrant get grant => _grant;

  /// The sleep as it was read.
  SleepData get sleep => _sleep;
  SleepData _sleep = const SleepData();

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
    void show(
      HealthStatus status, {
      HealthGrant? grant,
      List<HealthDay>? days,
      SleepData sleep = const SleepData(),
      String? error,
      ({bool sleep, bool heart}) unread = (sleep: false, heart: false),
    }) {
      if (_disposed || run != _run) return;
      _error = error;
      _unread = unread;
      if (grant != null && grant.sleep && grant.heart) _needsSettings = false;
      _status = status;
      _grant = grant ?? (sleep: false, heart: false);
      _sleep = sleep;
      _days = days ?? const <HealthDay>[];
      notifyListeners();
    }

    _nextDay?.cancel();
    final source = services.health;
    if (!source.isSupported || !services.settings.value.healthEnabled) {
      return show(HealthStatus.off);
    }
    if (_heartToo) _scheduleNextDay();
    try {
      switch (await source.availability()) {
        case HealthAvailability.unavailable:
          return show(HealthStatus.unavailable);
        case HealthAvailability.needsInstall:
          return show(HealthStatus.needsInstall);
        case HealthAvailability.available:
      }
      final granted = await source.granted();
      final grant = (sleep: granted.sleep, heart: granted.heart || !_heartToo);
      if (!grant.sleep && !(grant.heart && _heartToo)) return show(HealthStatus.needsPermission);
      if (_wanted?.call() == false) return show(HealthStatus.ready, grant: grant);
      final day = services.logicalDay;
      final dates = day.lastDays(services.today, _length).toList();
      final from = day.startOf(dates.first);
      final to = services.clock.now();
      // One after the other, and neither takes the other down with it.
      final errors = <String>[];
      Future<T?> read<T>(String what, Future<T> Function() from) async {
        try {
          return await from();
        } catch (error) {
          debugPrint('Reading $what failed: ${errorDetail(error)}');
          errors.add('$what: ${errorDetail(error)}');
          return null;
        }
      }

      final sleep = grant.sleep
          ? await read('sleep', () => source.sleep(from, to))
          : const SleepData();
      final heart = grant.heart && _heartToo
          ? await read('heart rate', () => source.heartRate(from, to))
          : const <HeartSample>[];
      if ((sleep == null || !grant.sleep) && (heart == null || !grant.heart || !_heartToo)) {
        return show(HealthStatus.failed, error: errors.join('\n'));
      }
      show(
        HealthStatus.ready,
        error: errors.isEmpty ? null : errors.join('\n'),
        unread: (sleep: sleep == null, heart: heart == null),
        grant: grant,
        sleep: sleep ?? const SleepData(),
        days: healthDays(
          dates,
          day: day,
          sleep: sleep ?? const SleepData(),
          heart: heart ?? const <HeartSample>[],
        ),
      );
    } catch (error) {
      // Health Connect can refuse for reasons of its own, such as too many
      // reads; the screen says so and offers to try again.
      debugPrint('Reading health data failed: ${errorDetail(error)}');
      show(HealthStatus.failed, error: errorDetail(error));
    }
  }

  /// Shows the permission screen, the install page or the pages of the system,
  /// then reads again.
  Future<void> connect() async {
    var asked = false;
    String? failure;
    try {
      switch (_status) {
        case HealthStatus.needsInstall:
          await services.health.install();
        case HealthStatus.failed:
          break;
        default:
          if (_needsSettings) {
            await services.health.openSettings();
          } else {
            await services.health.requestAccess();
            asked = true;
          }
      }
    } catch (error) {
      debugPrint('Connecting to Health Connect failed: ${errorDetail(error)}');
      failure = errorDetail(error);
    }
    await refresh();
    if (_disposed) return;
    // Android may not have shown the screen at all. Asking again would do
    // nothing, so the next tap opens the page where it can be allowed.
    if (asked && !(_grant.sleep && _grant.heart)) _needsSettings = true;
    if (failure != null) _error = failure;
    if (asked || failure != null) notifyListeners();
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
