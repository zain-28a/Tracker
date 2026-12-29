import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../tasks/timer/live_timer.dart';
import '../../tasks/timer/live_timer_actions.dart';

/// The live timers in small, for every place that has no larger one: the one in
/// front with its colour and its clock, and how many there are. A tap opens its
/// full view, a swipe up or down turns to the next, as on Today.
class LiveTimerPill extends StatelessWidget {
  /// Shows [timers]; with [showName] also what the front one times.
  const LiveTimerPill({super.key, required this.timers, this.showName = false});

  /// The live timers. Without any it takes no room.
  final ValueListenable<List<LiveTimer>> timers;

  /// Whether there is room for the name.
  final bool showName;

  /// The height of the pill; the touch area is larger.
  static const double height = 34;

  @override
  Widget build(BuildContext context) {
    final front = AppScope.of(context).frontTimer;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[timers, front]),
      builder: (context, _) {
        final all = timers.value;
        if (all.isEmpty) return const SizedBox.shrink();
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          child: Center(
            widthFactor: showName ? null : 1,
            heightFactor: 1,
            child: CardDeck(
              ids: <String>[for (final timer in all) timer.id],
              index: front.indexIn(all),
              onChanged: (index) => front.show(all[index].id),
              colorOf: (index) => all[index].color,
              placeLabel: context.l10n.todayTimerPlace,
              radius: AppRadii.pill,
              peek: 3.5,
              showsPlace: false,
              backBuilder: (_) => const _Face(child: SizedBox.expand()),
              cardBuilder: (context, index) =>
                  _Pill(timer: all[index], count: all.length, showName: showName),
            ),
          ),
        );
      },
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      RaisedSurface(style: RaisedStyle.dark, radius: AppRadii.pill, child: child);
}

class _Pill extends StatelessWidget {
  const _Pill({required this.timer, required this.count, required this.showName});

  final LiveTimer timer;
  final int count;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final clock = AppScope.of(context).clock;
    return Pressable(
      onPressed: () => unawaited(timer.open(context)),
      semanticLabel: context.l10n.shellOpenTimer(timer.name),
      excludeSemantics: true,
      borderRadius: AppRadii.pillBorder,
      child: _Face(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LiveTimerPill.height),
          child: Padding(
            padding: EdgeInsets.fromLTRB(13, 5, count > 1 ? 7 : 13, 5),
            child: Row(
              textDirection: TextDirection.ltr,
              mainAxisSize: showName ? MainAxisSize.max : MainAxisSize.min,
              children: <Widget>[
                ColorDot(color: timer.color, size: 8),
                const SizedBox(width: AppSpacing.sm),
                if (showName) ...<Widget>[
                  Expanded(
                    child: Text(
                      timer.name,
                      style: AppText.chip,
                      textDirection: directionOfText(timer.name),
                      textAlign: TextAlign.left,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                RollingClock(
                  elapsed: () => timer.elapsed(clock.now()),
                  running: timer.isRunning,
                  padHours: false,
                  style: AppText.figureRow.copyWith(
                    color: timer.isRunning ? AppColors.ink : AppColors.muted,
                  ),
                ),
                if (count > 1) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.ink.withValues(alpha: 0.12),
                      borderRadius: AppRadii.pillBorder,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                      child: Text(
                        '$count',
                        style: AppText.figureRow.copyWith(fontSize: 12, color: AppColors.soft),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
