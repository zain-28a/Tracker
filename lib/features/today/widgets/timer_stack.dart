import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../ui/controls/controls.dart';
import '../../tasks/timer/live_timer.dart';
import '../../tasks/timer/live_timer_actions.dart';
import 'timer_tile.dart';

/// Every live timer as a stack of tiles (owner decision 61). With one timer it
/// is its tile alone.
class TimerStack extends StatelessWidget {
  /// Shows [timers], of which there is at least one.
  const TimerStack({super.key, required this.timers});

  /// The live timers.
  final List<LiveTimer> timers;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.frontTimer,
      builder: (context, _) => CardDeck(
        ids: <String>[for (final timer in timers) timer.id],
        index: app.frontTimer.indexIn(timers),
        onChanged: (index) => app.frontTimer.show(timers[index].id),
        colorOf: (index) => timers[index].color,
        placeLabel: context.l10n.todayTimerPlace,
        backBuilder: (_) => const DepthTile(child: SizedBox.expand()),
        cardBuilder: (context, index) {
          final timer = timers[index];
          return TimerTile(
            timer: timer,
            onOpen: () => unawaited(timer.open(context)),
            onPausedChanged: (paused) => unawaited(timer.setPaused(app, paused)),
            onFinish: () => unawaited(timer.finish(context)),
          );
        },
      ),
    );
  }
}
