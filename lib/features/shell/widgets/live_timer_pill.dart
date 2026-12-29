import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/timer/timer_sheet.dart';
import '../../tasks/timer/live_timer.dart';
import '../../tasks/timer/task_timer_sheet.dart';

/// The live timer in small, for every place that has no larger one: its
/// colour and its clock. A tap opens the full view.
class LiveTimerPill extends StatelessWidget {
  /// Shows [timer]; with [showName] also what it times.
  const LiveTimerPill({super.key, required this.timer, this.showName = false});

  /// The live timer.
  final LiveTimer timer;

  /// Whether there is room for the name.
  final bool showName;

  /// Opens the full view of [timer].
  static Future<void> open(BuildContext context, LiveTimer timer) {
    UndoToastHost.maybeOf(context)?.dismiss();
    return switch (timer) {
      LiveTrackerTimer() => showTimerSheet(context),
      LiveTaskTimer() => showTaskTimerSheet(context),
    };
  }

  @override
  Widget build(BuildContext context) {
    final clock = AppScope.of(context).clock;
    final figure = RollingClock(
      elapsed: () => timer.elapsed(clock.now()),
      running: timer.isRunning,
      padHours: false,
      style: AppText.figureRow.copyWith(color: timer.isRunning ? AppColors.ink : AppColors.muted),
    );
    return Pressable(
      onPressed: () => unawaited(open(context, timer)),
      semanticLabel: context.l10n.shellOpenTimer(timer.name),
      excludeSemantics: true,
      borderRadius: AppRadii.pillBorder,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: RaisedSurface(
            style: RaisedStyle.dark,
            radius: AppRadii.pill,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              child: Row(
                mainAxisSize: showName ? MainAxisSize.max : MainAxisSize.min,
                children: <Widget>[
                  ColorDot(color: timer.color, size: 8),
                  const SizedBox(width: AppSpacing.sm),
                  if (showName) ...<Widget>[
                    Expanded(
                      child: Text(
                        timer.name,
                        style: AppText.chip,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  figure,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
