import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../app/app_scope.dart';
import '../../core/error_detail.dart';
import '../../domain/health/sleep_fill.dart';
import '../../domain/models/models.dart';
import '../health/health_controller.dart';
import '../screen_time/screen_time_controller.dart';

/// Whether a source can fill trackers on this device.
enum AutoFillStatus {
  /// This platform does not have it.
  unsupported,

  /// Reading it is switched off on this device.
  off,

  /// Not known yet.
  checking,

  /// Something stands in the way: the source's own controller says what.
  blocked,

  /// It works, and holds nothing.
  empty,

  /// It works.
  ready,
}

/// Writes what the phone and the watch measured into the trackers that are
/// linked to them (`Tracker.autoFill`).
///
/// It runs when the app starts and comes back, and when a tracker is linked,
/// for today and the [days] before that the source still has. The rules of
/// what may be written are in `EntryService.fill`; running again is harmless.
class AutoFiller extends ChangeNotifier {
  /// Creates it; nothing happens before [start].
  AutoFiller(this._app);

  /// The days filled, today included. Fewer than deleted entries are kept
  /// for, so that one the user deleted is never written anew.
  static const int days = 29;

  final AppServices _app;
  HealthController? _sleep;
  StreamSubscription<List<Tracker>>? _trackersSub;
  List<Tracker> _trackers = const <Tracker>[];
  Map<String, String> _links = const <String, String>{};
  Future<void> _queue = Future<void>.value();
  final Map<AutoFillSource, bool> _hasData = <AutoFillSource, bool>{};
  final Map<AutoFillSource, String> _errors = <AutoFillSource, String>{};
  bool _started = false;
  bool _disposed = false;

  /// Reads the sleep, once started on a device with a health store.
  HealthController? get sleep => _sleep;

  /// Reads the time in apps.
  ScreenTimeController get screenTime => _app.screenTime;

  /// The trackers in use, in the user's order.
  List<Tracker> get trackers => _trackers;

  /// What kind of error kept the values of [source] from being stored.
  String? errorOf(AutoFillSource source) => _errors[source];

  /// Whether this device has [source].
  bool isSupported(AutoFillSource source) => switch (source) {
    AutoFillSource.screenTime => _app.screenTimeSource.isSupported,
    AutoFillSource.sleep => _app.health.isSupported,
  };

  /// How [source] stands on this device.
  AutoFillStatus statusOf(AutoFillSource source) {
    if (!isSupported(source)) return AutoFillStatus.unsupported;
    final settings = _app.settings.value;
    final AutoFillStatus status;
    switch (source) {
      case AutoFillSource.screenTime:
        if (!settings.screenTimeEnabled) return AutoFillStatus.off;
        status = switch (screenTime.status) {
          ScreenTimeStatus.off || ScreenTimeStatus.checking => AutoFillStatus.checking,
          ScreenTimeStatus.needsPermission || ScreenTimeStatus.failed => AutoFillStatus.blocked,
          ScreenTimeStatus.ready => AutoFillStatus.ready,
        };
      case AutoFillSource.sleep:
        if (!settings.healthEnabled) return AutoFillStatus.off;
        status = switch (_sleep?.status) {
          null || HealthStatus.off || HealthStatus.checking => AutoFillStatus.checking,
          HealthStatus.ready => AutoFillStatus.ready,
          _ => AutoFillStatus.blocked,
        };
    }
    return status == AutoFillStatus.ready && _hasData[source] == false
        ? AutoFillStatus.empty
        : status;
  }

  /// The source that [tracker] looks made for and is not linked to, by its
  /// icon or its name; `null` for none, for one this device does not have, and
  /// when another tracker already has it.
  AutoFillSource? suggestionFor(Tracker tracker) {
    if (tracker.autoFill != null || tracker.isArchived) return null;
    final icon = tracker.icon.split('.').first;
    final name = tracker.name.toLowerCase();
    for (final source in AutoFillSource.values) {
      if (!isSupported(source) || tracker.fieldFor(source) == null) continue;
      if (_trackers.any((other) => other.autoFill == source)) continue;
      final (sign, words) = switch (source) {
        AutoFillSource.screenTime => (
          'phone',
          const <String>['phone', 'screen', 'mobile', 'موبايل', 'هاتف', 'جوال', 'تلفون', 'شاشة'],
        ),
        AutoFillSource.sleep => ('sleep', const <String>['sleep', 'نوم']),
      };
      if (icon == sign || words.any(name.contains)) return source;
    }
    return null;
  }

  /// Starts following the trackers and the sources; later calls do nothing.
  void start() {
    if (_started || _disposed || !AutoFillSource.values.any(isSupported)) return;
    _started = true;
    if (isSupported(AutoFillSource.sleep)) {
      _sleep = HealthController.sleepOnly(
        _app,
        days: days,
        wanted: () => _isLinked(AutoFillSource.sleep),
      )..addListener(_sleepChanged);
    }
    if (isSupported(AutoFillSource.screenTime)) {
      screenTime.addListener(_screenTimeChanged);
      unawaited(screenTime.start());
    }
    _app.settings.addListener(_tell);
    _trackersSub = _app.repositories.trackers.watchActive().listen(_trackersChanged);
  }

  bool _isLinked(AutoFillSource source) => _trackers.any((t) => t.autoFill == source);

  void _trackersChanged(List<Tracker> trackers) {
    _trackers = trackers;
    final links = <String, String>{
      for (final tracker in trackers)
        if (tracker.autoFill case final source?)
          tracker.id: '${source.name} ${tracker.fieldFor(source)?.id}',
    };
    if (!mapEquals(links, _links)) {
      _links = links;
      _screenTimeChanged();
      if (_isLinked(AutoFillSource.sleep)) unawaited(_sleep?.refresh());
    }
    _tell();
  }

  void _screenTimeChanged() {
    if (screenTime.status == ScreenTimeStatus.ready) {
      _later(AutoFillSource.screenTime, () async {
        final first = _app.today.addDays(1 - days);
        return <LogicalDate, FillAmount>{
          for (final day in await screenTime.days())
            if (!day.day.isBefore(first) && day.total > Duration.zero)
              day.day: FillAmount(day.total),
        };
      });
    }
    _tell();
  }

  void _sleepChanged() {
    final sleep = _sleep!;
    if (sleep.status == HealthStatus.ready && _isLinked(AutoFillSource.sleep)) {
      final rule = _app.logicalDay;
      final found = sleepFill(
        rule.lastDays(_app.today, days).toList(),
        day: rule,
        sleep: sleep.sleep,
      );
      _later(AutoFillSource.sleep, () async => found);
    }
    _tell();
  }

  /// Writes what [measured] gives into the trackers of [source], after
  /// whatever is being written.
  void _later(AutoFillSource source, Future<Map<LogicalDate, FillAmount>> Function() measured) {
    _queue = _queue.then((_) async {
      if (_disposed) return;
      try {
        final found = await measured();
        for (final tracker in _trackers) {
          if (tracker.autoFill == source) await _app.entryService.fill(tracker.id, source, found);
        }
        _hasData[source] = found.isNotEmpty;
        _errors.remove(source);
      } catch (error) {
        debugPrint('Filling trackers failed: ${errorDetail(error)}');
        _errors[source] = errorDetail(error);
      }
      _tell();
    });
  }

  /// Links [tracker] to [source], and leads through what it needs.
  Future<void> link(Tracker tracker, AutoFillSource source) async {
    final current = await _app.repositories.trackers.get(tracker.id);
    if (current == null || current.isDeleted) return;
    await _app.trackerService.save(current.copyWith(autoFill: source));
    await connect(source);
  }

  /// Switches reading [source] on for this device and asks for the permission
  /// if it is missing. With [openPages] off it shows no page of the system's
  /// settings, only a permission screen over the app.
  Future<void> connect(AutoFillSource source, {bool openPages = true}) async {
    start();
    if (!isSupported(source) || _disposed) return;
    switch (source) {
      case AutoFillSource.screenTime:
        await _app.settings.update((s) => s.copyWith(screenTimeEnabled: true));
        await screenTime.start();
        if (openPages && screenTime.status == ScreenTimeStatus.needsPermission) {
          await screenTime.openAccessSettings();
        }
      case AutoFillSource.sleep:
        await _app.settings.update((s) => s.copyWith(healthEnabled: true));
        await _sleep!.refresh();
        if (_sleep!.status == HealthStatus.needsPermission &&
            (openPages || !_sleep!.needsSettings)) {
          await _sleep!.connect();
        }
    }
  }

  /// Waits until everything asked for so far is written. For tests.
  @visibleForTesting
  Future<void> settled() => _queue;

  void _tell() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_started) {
      unawaited(_trackersSub?.cancel());
      _app.settings.removeListener(_tell);
      if (isSupported(AutoFillSource.screenTime)) screenTime.removeListener(_screenTimeChanged);
      _sleep?.dispose();
    }
    super.dispose();
  }
}
