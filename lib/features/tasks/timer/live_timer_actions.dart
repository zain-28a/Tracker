import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/timer/timer_flow.dart';
import '../../entry/timer/timer_sheet.dart';
import 'live_timer.dart';
import 'task_timer_flow.dart';
import 'task_timer_sheet.dart';

/// What can be done to a live timer, whatever it times.
extension LiveTimerActions on LiveTimer {
  /// Opens the full view.
  Future<void> open(BuildContext context) {
    // An undo toast would lie over the sheet.
    UndoToastHost.maybeOf(context)?.dismiss();
    return switch (this) {
      LiveTrackerTimer(:final tracker) => showTimerSheet(context, tracker.id),
      LiveTaskTimer(:final task) => showTaskTimerSheet(context, task.id),
    };
  }

  /// Pauses it, or lets it go on.
  Future<void> setPaused(AppServices app, bool paused) => switch (this) {
    LiveTrackerTimer(:final tracker) =>
      paused ? app.timerService.pause(tracker.id) : app.timerService.resume(tracker.id),
    LiveTaskTimer(:final task) =>
      paused ? app.tasks.timers.pause(task.id) : app.tasks.timers.resume(task.id),
  };

  /// Ends it and keeps its time, with an undo toast.
  Future<void> finish(BuildContext context) => switch (this) {
    LiveTrackerTimer(:final tracker) => finishLiveTimer(context, tracker.id),
    LiveTaskTimer(:final task) => finishTaskTimer(context, task.id),
  };
}

/// A live timer as a row: what it times, whether it runs and its clock.
class LiveTimerRow extends StatelessWidget {
  /// Shows [timer].
  const LiveTimerRow({super.key, required this.timer, required this.onPressed});

  /// The timer.
  final LiveTimer timer;

  /// Opens its full view.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final clock = AppScope.of(context).clock;
    final running = timer.isRunning;
    return GroupedRow(
      leading: ColorDot(color: timer.color),
      title: timer.name,
      subtitle: running ? context.l10n.entryTimerRunning : context.l10n.entryTimerPaused,
      trailing: RollingClock(
        elapsed: () => timer.elapsed(clock.now()),
        running: running,
        style: AppText.figureMedium,
      ),
      showChevron: true,
      onPressed: onPressed,
    );
  }
}
