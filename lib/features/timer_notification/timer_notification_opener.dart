import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../tasks/timer/live_timer.dart';
import '../tasks/timer/live_timer_actions.dart';
import 'timer_notification_gateway.dart';

/// Acts on the notification of a running timer: a tap opens the timer, and
/// "Finish" finishes it as the button in the app does, with its undo. It stands
/// below the app's navigator.
class TimerNotificationOpener extends StatefulWidget {
  /// Wraps [child], the first screen.
  const TimerNotificationOpener({super.key, required this.child});

  /// The first screen.
  final Widget child;

  @override
  State<TimerNotificationOpener> createState() => _TimerNotificationOpenerState();
}

class _TimerNotificationOpenerState extends State<TimerNotificationOpener> {
  late final AppServices _services = AppScope.of(context);

  TimerNotificationGateway get _gateway => _services.timerNotifications;

  @override
  void initState() {
    super.initState();
    _gateway.listen(_open);
    // The one that started the app was tapped before there was a screen.
    if (_gateway.isSupported) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
  }

  @override
  void dispose() {
    _gateway.listen(null);
    super.dispose();
  }

  Future<void> _open() async {
    final tap = await _gateway.takeTap();
    if (tap == null || !mounted) return;
    final timers = await readLiveTimers(_services.repositories);
    if (!mounted) return;
    final timer = timers.where((timer) => timer.id == tap.timer).firstOrNull;
    // Ended since: there is nothing to do.
    if (timer == null) return;
    if (!tap.finish) return unawaited(timer.open(context));
    final record = switch (timer) {
      LiveTrackerTimer(:final state) => state.id,
      LiveTaskTimer(timer: final task) => task.id,
    };
    // An old notification must not finish a newer timer.
    if (record == tap.record) await timer.finish(context);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
