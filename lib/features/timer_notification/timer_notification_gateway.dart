import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The notification of one running timer.
@immutable
class TimerNotice {
  /// Creates a notification.
  const TimerNotice({
    required this.timer,
    required this.record,
    required this.title,
    required this.since,
    required this.color,
  });

  /// Names what is timed (`LiveTimer.id`): one notification for each.
  final String timer;

  /// The id of the stored timer, which a later timer of the same thing does not
  /// share.
  final String record;

  /// The name of what is timed.
  final String title;

  /// The instant the clock of the notification counts from: the start of the
  /// current run less the time counted before it. In milliseconds since the
  /// epoch.
  final int since;

  /// The colour of what is timed, as ARGB.
  final int color;

  /// The form `TimerNotifications.kt` reads.
  Map<String, Object> toMap() => <String, Object>{
    'timer': timer,
    'record': record,
    'title': title,
    'since': since,
    'color': color,
  };
}

/// What the user chose on the notification of a timer.
@immutable
class TimerTap {
  /// Creates it.
  const TimerTap({required this.timer, required this.record, required this.finish});

  /// The `TimerNotice.timer` of the notification.
  final String timer;

  /// Its `TimerNotice.record`.
  final String record;

  /// Whether "Finish" was pressed, not the notification itself.
  final bool finish;
}

/// The device's notifications of running timers.
abstract interface class TimerNotificationGateway {
  /// Whether this device shows them.
  bool get isSupported;

  /// Makes the notifications that are shown exactly [notices]. The device keeps
  /// the list, to show them again after a restart or an update of the app.
  Future<void> show(
    List<TimerNotice> notices, {
    required String channelName,
    required String channelDescription,
    required String text,
    required String finishLabel,
  });

  /// The tap that has not been dealt with yet, which is then forgotten. The one
  /// that opened the app is included.
  Future<TimerTap?> takeTap();

  /// Calls [listener] when there is a tap to take; `null` stops that.
  void listen(VoidCallback? listener);
}

/// No such notifications: the web, iOS, the desktop and tests.
class NoTimerNotifications implements TimerNotificationGateway {
  /// Creates it.
  const NoTimerNotifications();

  @override
  bool get isSupported => false;

  @override
  Future<void> show(
    List<TimerNotice> notices, {
    required String channelName,
    required String channelDescription,
    required String text,
    required String finishLabel,
  }) async {}

  @override
  Future<TimerTap?> takeTap() async => null;

  @override
  void listen(VoidCallback? listener) {}
}

/// The notifications of `TimerNotificationsPlugin.kt`, on Android.
class AndroidTimerNotifications implements TimerNotificationGateway {
  static const MethodChannel _channel = MethodChannel('disciline/timers');

  @override
  bool get isSupported => true;

  @override
  Future<void> show(
    List<TimerNotice> notices, {
    required String channelName,
    required String channelDescription,
    required String text,
    required String finishLabel,
  }) => _channel.invokeMethod<void>('show', <String, Object>{
    'channelName': channelName,
    'channelDescription': channelDescription,
    'text': text,
    'finishLabel': finishLabel,
    'timers': <Map<String, Object>>[for (final notice in notices) notice.toMap()],
  });

  @override
  Future<TimerTap?> takeTap() async {
    final tap = await _channel.invokeMapMethod<String, Object?>('takeTap');
    if (tap == null) return null;
    return TimerTap(
      timer: tap['timer']! as String,
      record: tap['record']! as String,
      finish: tap['finish']! as bool,
    );
  }

  @override
  void listen(VoidCallback? listener) => _channel.setMethodCallHandler(
    listener == null
        ? null
        : (call) async {
            if (call.method == 'tapped') listener();
          },
  );
}
