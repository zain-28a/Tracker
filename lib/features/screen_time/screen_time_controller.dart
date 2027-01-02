import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../../core/error_detail.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import '../../data/screen_time/screen_time_source.dart';
import '../../data/screen_time/screen_time_store.dart';
import '../../domain/screen_time/screen_time.dart';

/// Where reading the usage history stands.
enum ScreenTimeStatus {
  /// Switched off in Settings, or not a platform that has it.
  off,

  /// Not known yet.
  checking,

  /// Usage access is not allowed.
  needsPermission,

  /// Read.
  ready,

  /// The device answered with an error.
  failed,
}

/// The time one app was used today. [name] is `null` for the apps whose name
/// may not be seen, taken together.
typedef AppUsage = ({String? name, Duration time});

/// The one reader of screen time. It keeps the daily totals up to date in the
/// store, which scoring reads, and holds today's apps in memory only.
///
/// It reads when the app starts, when it comes back and when the settings
/// change. Android keeps events for a few days, so days the app was not open
/// are filled in on the next visit.
class ScreenTimeController extends ChangeNotifier {
  /// Creates it; nothing happens before [start].
  ScreenTimeController({
    required this.source,
    required this.store,
    required this._settings,
    required this._clock,
  });

  /// How far back events are asked for.
  static const int window = 10;

  /// The days shown, today included.
  static const int dayCount = 7;

  /// The device's history.
  final ScreenTimeSource source;

  /// The daily totals.
  final ScreenTimeStore store;

  final SettingsController _settings;
  final Clock _clock;

  AppLifecycleListener? _lifecycle;
  Future<void> _queue = Future<void>.value();
  (bool, int?, int)? _seen;
  bool _disposed = false;

  ScreenTimeStatus _status = ScreenTimeStatus.checking;
  List<ScreenDay> _days = const <ScreenDay>[];
  List<AppUsage> _apps = const <AppUsage>[];

  /// The state of the reading.
  ScreenTimeStatus get status => _status;

  /// What kind of error stopped the reading or opening a page of the system,
  /// for the user to pass on.
  String? get errorDetails => _error;
  String? _error;

  /// The last [dayCount] days that have a record, oldest first.
  List<ScreenDay> get recent => _days;

  /// Today's record, when ready and there is one.
  ScreenDay? get today {
    final date = _today;
    return _days.where((day) => day.day == date).firstOrNull;
  }

  /// Today's apps, the most used first.
  List<AppUsage> get apps => _apps;

  LogicalDate get _today => _settings.value.logicalDay.today(_clock);

  /// The dates of the last [dayCount] days, oldest first.
  List<LogicalDate> get dates => _settings.value.logicalDay.lastDays(_today, dayCount).toList();

  /// Every stored day, for scoring, again after each change.
  Stream<List<ScreenDay>> watchDays() =>
      source.isSupported ? store.watch() : Stream<List<ScreenDay>>.value(const <ScreenDay>[]);

  /// Every stored day.
  Future<List<ScreenDay>> days() async =>
      source.isSupported ? await store.days() : const <ScreenDay>[];

  (bool, int?, int) get _key {
    final settings = _settings.value;
    return (settings.screenTimeEnabled, settings.screenTimeLimitMinutes, settings.dayStartHour);
  }

  /// Starts following the settings and the app's life, and reads; later calls
  /// only read again.
  Future<void> start() {
    if (_disposed || !source.isSupported) {
      _status = ScreenTimeStatus.off;
      return Future<void>.value();
    }
    if (_lifecycle == null) {
      _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
      _seen = _key;
      _settings.addListener(_settingsChanged);
    }
    return refresh();
  }

  void _settingsChanged() {
    if (_key == _seen) return;
    _seen = _key;
    unawaited(refresh());
  }

  /// Reads again, one reading at a time.
  Future<void> refresh() => _queue = _queue.then((_) => _read());

  /// Opens the page where usage access is allowed.
  Future<void> openAccessSettings() => _open(source.openAccessSettings);

  /// Opens the app's page in the system settings.
  Future<void> openAppInfo() => _open(source.openAppInfo);

  Future<void> _open(Future<void> Function() page) async {
    try {
      await page();
    } catch (error) {
      debugPrint('Opening a system page failed: ${errorDetail(error)}');
      if (_disposed) return;
      _error = errorDetail(error);
      notifyListeners();
    }
  }

  Future<void> _read() async {
    if (_disposed || !source.isSupported) return;
    try {
      final settings = _settings.value;
      final enabled = settings.screenTimeEnabled;
      final rule = settings.logicalDay;
      final date = rule.today(_clock);
      final minutes = settings.screenTimeLimitMinutes;
      final limit = enabled && minutes != null ? Duration(minutes: minutes) : null;

      // The limit is noted first: it holds from today whether or not anything
      // can be read.
      final changes = withLimit(await store.limits(), date, limit);
      await store.saveLimits(changes);
      final kept = <LogicalDate, ScreenDay>{for (final day in await store.days()) day.day: day};
      if (kept[date] case final day? when day.limit != limit) {
        kept[date] = ScreenDay(day: date, total: day.total, limit: limit);
        await store.save(<ScreenDay>[kept[date]!]);
      }

      if (!enabled) return _show(ScreenTimeStatus.off);
      if (!await source.hasAccess()) return _show(ScreenTimeStatus.needsPermission);

      final now = _clock.now();
      final dates = rule.lastDays(date, window).toList();
      // A day earlier, so that a session across the first start is seen.
      final events = await source.events(rule.startOf(dates.first.previous), now);
      final usage = usageByDay(
        events,
        day: rule,
        now: now,
        excluded: await source.excludedPackages(),
      );
      final seen = <LogicalDate>{for (final event in events) rule.dateOf(event.at)};
      final oldest = events.firstOrNull?.at;
      Duration total(LogicalDate day) =>
          (usage[day]?.values ?? const <Duration>[]).fold(Duration.zero, (sum, t) => sum + t);
      final read = <ScreenDay>[
        for (final day in dates)
          // A day that has ended is read once, and only when the history
          // reaches back to its start. Today is read as far as it goes.
          if (day == date
              ? seen.contains(day) || usage.containsKey(day)
              : !(kept[day]?.isFinal ?? false) &&
                    seen.contains(day) &&
                    !oldest!.isAfter(rule.startOf(day)))
            ScreenDay(
              day: day,
              total: total(day),
              limit: limitOn(changes, day),
              isFinal: day != date,
            ),
      ];
      await store.save(read);
      for (final day in read) {
        kept[day.day] = day;
      }
      _show(
        ScreenTimeStatus.ready,
        days: <ScreenDay>[for (final day in rule.lastDays(date, dayCount)) ?kept[day]],
        apps: await _named(usage[date] ?? const <String, Duration>{}),
      );
    } catch (error) {
      // Only the kind of error: its message could name an app.
      debugPrint('Reading screen time failed: ${errorDetail(error)}');
      _show(ScreenTimeStatus.failed, error: errorDetail(error));
    }
  }

  Future<List<AppUsage>> _named(Map<String, Duration> usage) async {
    if (usage.isEmpty) return const <AppUsage>[];
    final names = await source.labels(usage.keys);
    var others = Duration.zero;
    final apps = <AppUsage>[];
    for (final MapEntry(:key, :value) in usage.entries) {
      if (names[key] case final name?) {
        apps.add((name: name, time: value));
      } else {
        others += value;
      }
    }
    apps.sort((a, b) => b.time.compareTo(a.time));
    return <AppUsage>[...apps, if (others > Duration.zero) (name: null, time: others)];
  }

  void _show(
    ScreenTimeStatus status, {
    List<ScreenDay> days = const <ScreenDay>[],
    List<AppUsage> apps = const <AppUsage>[],
    String? error,
  }) {
    if (_disposed) return;
    _status = status;
    _error = error;
    _days = days;
    _apps = apps;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _lifecycle?.dispose();
    _settings.removeListener(_settingsChanged);
    super.dispose();
  }
}
