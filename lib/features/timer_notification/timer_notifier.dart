import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../tasks/timer/live_timer.dart';
import 'timer_notification_gateway.dart';

/// Keeps one notification on the device for each running timer.
///
/// It follows the stored timers, so starting, pausing, finishing, discarding
/// and importing are all covered. A paused timer has none. The clock in a
/// notification is drawn by the device, so nothing happens while a timer only
/// runs.
class TimerNotifier {
  /// Creates the notifier over the data and the gateway of [services].
  TimerNotifier(this._services);

  final AppServices _services;

  LiveTimers? _timers;
  AppLifecycleListener? _lifecycle;
  bool _hasAsked = false;
  bool _isStale = false;
  Future<void>? _running;

  TimerNotificationGateway get _gateway => _services.timerNotifications;

  /// Begins to follow the timers. Does nothing where there are none to show.
  void start() {
    if (!_gateway.isSupported) return;
    _timers = LiveTimers(_services.repositories)..addListener(refresh);
    _services.settings.addListener(refresh);
    _lifecycle = AppLifecycleListener(onResume: refresh);
  }

  /// Stops following. What is shown stays.
  void stop() {
    _services.settings.removeListener(refresh);
    _lifecycle?.dispose();
    _timers?.dispose();
    _timers = null;
  }

  /// Brings the device up to date. A call while one is at work is made good
  /// when that one ends.
  Future<void> refresh() {
    _isStale = true;
    return _running ??= _work().whenComplete(() => _running = null);
  }

  Future<void> _work() async {
    while (_isStale) {
      _isStale = false;
      try {
        await _sync();
      } on Object catch (error, stack) {
        // Losing a notification must never take the app down with it.
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stack, library: 'disciline timers'),
        );
      }
    }
  }

  Future<void> _sync() async {
    final timers = _timers;
    // Before they are read, an empty list would take down what is shown.
    if (timers == null || !timers.isReady) return;
    final notices = <TimerNotice>[for (final timer in timers.value) ?_noticeOf(timer)];
    // Asked for when a timer first needs it. What was handed over without the
    // permission was dropped, so it is handed over again.
    if (notices.isNotEmpty && !_hasAsked && !await _services.reminders.isAllowed()) {
      _hasAsked = true;
      if (await _services.reminders.askPermission()) _isStale = true;
    }
    final l10n = _l10n();
    await _gateway.show(
      notices,
      channelName: l10n.timerNoticeChannel,
      channelDescription: l10n.timerNoticeChannelDescription,
      text: l10n.entryTimerRunning,
      finishLabel: l10n.timerNoticeFinish,
    );
  }

  static TimerNotice? _noticeOf(LiveTimer timer) {
    final (record, runningSince, accumulated) = switch (timer) {
      LiveTrackerTimer(:final state) => (state.id, state.runningSince, state.accumulated),
      LiveTaskTimer(timer: final task) => (task.id, task.runningSince, task.accumulated),
    };
    if (runningSince == null) return null;
    return TimerNotice(
      timer: timer.id,
      record: record,
      title: timer.name,
      since: runningSince.millisecondsSinceEpoch - accumulated.inMilliseconds,
      color: timer.color.toARGB32(),
    );
  }

  /// The strings in the language of the app: the setting, else the device's,
  /// else English.
  AppLocalizations _l10n() {
    final device = basicLocaleListResolution(PlatformDispatcher.instance.locales, <Locale>[
      for (final code in AppSettings.supportedLanguageCodes) Locale(code),
    ]);
    return lookupAppLocalizations(
      Locale(_services.settings.value.languageCode ?? device.languageCode),
    );
  }
}
