import 'package:disciline/features/timer_notification/timer_notification_gateway.dart';
import 'package:flutter/foundation.dart';

/// A device that remembers which timers it was last told to show.
class FakeTimerNotifications implements TimerNotificationGateway {
  /// The notifications shown.
  List<TimerNotice> shown = const <TimerNotice>[];

  /// The label of the button.
  String? finishLabel;

  TimerTap? _tap;
  VoidCallback? _listener;

  /// Presses a notification, as the user would.
  void press(TimerTap tap) {
    _tap = tap;
    _listener?.call();
  }

  @override
  bool get isSupported => true;

  @override
  Future<void> show(
    List<TimerNotice> notices, {
    required String channelName,
    required String channelDescription,
    required String text,
    required String finishLabel,
  }) async {
    shown = notices;
    this.finishLabel = finishLabel;
  }

  @override
  Future<TimerTap?> takeTap() async {
    final tap = _tap;
    _tap = null;
    return tap;
  }

  @override
  void listen(VoidCallback? listener) => _listener = listener;
}
