import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../entry_text.dart';
import '../sheet_flow.dart';
import 'breathing_glow.dart';
import 'hold_button.dart';
import 'timer_controller.dart';
import 'timer_flow.dart';

/// Opens the full view of the live timer: the running clock, pause and
/// resume, finish (a half-second hold) and discard. Does nothing when no
/// timer is live. The future completes when the sheet has closed.
Future<void> showTimerSheet(BuildContext context) async {
  final services = AppScope.of(context);
  final state = await services.repositories.timer.get();
  if (state == null) return;
  final tracker = await services.repositories.trackers.get(state.trackerId);
  if (tracker == null || !context.mounted) return;
  final controller = TimerController(services);
  // The first read arrives within a frame; wait for it so the sheet opens
  // with the clock in place.
  if (!controller.isReady) {
    final ready = Completer<void>();
    void check() {
      if (controller.isReady && !ready.isCompleted) ready.complete();
    }

    controller.addListener(check);
    await ready.future;
    controller.removeListener(check);
  }
  if (!context.mounted) {
    controller.dispose();
    return;
  }
  await openFlowPage(
    context,
    title: tracker.name,
    builder: (_) => PageOwner(
      onDispose: controller.dispose,
      child: _TimerBody(controller: controller),
    ),
    footer: (_) => _TimerFooter(controller: controller),
  );
}

class _TimerBody extends StatefulWidget {
  const _TimerBody({required this.controller});

  final TimerController controller;

  @override
  State<_TimerBody> createState() => _TimerBodyState();
}

class _TimerBodyState extends State<_TimerBody> {
  TimerController get _timer => widget.controller;

  // Kept once the timer has ended, so the clock does not fall to zero while
  // the sheet leaves.
  late Duration _last = _timer.elapsed();
  late Color _color = Color(_timer.tracker?.color ?? AppColors.ink.toARGB32());

  Duration _elapsed() => _timer.isLive ? _last = _timer.elapsed() : _last;

  void _toggle() {
    final running = _timer.isRunning;
    AppScope.of(context).feedback
        .play(running ? FeedbackToken.timerStop : FeedbackToken.timerStart);
    unawaited(running ? _timer.pause() : _timer.resume());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _timer,
    builder: (context, _) {
      final l10n = context.l10n;
      final text = EntryText.of(context);
      final state = _timer.state;
      final running = _timer.isRunning;
      if (_timer.tracker case final tracker?) _color = Color(tracker.color);
      final pausedAt = state?.pausedAt;
      return Column(
        children: <Widget>[
          BreathingGlow(
            color: _color,
            active: running,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl + AppSpacing.sm),
              child: Column(
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingClock(
                      elapsed: _elapsed,
                      running: running,
                      style: AppText.figureHero,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AnimatedSwitcher(
                    duration: MotionPolicy.of(context)
                        .duration(AppDurations.base, reduced: AppDurations.reducedFade),
                    child: Text(
                      state == null
                          ? ''
                          : pausedAt == null
                          ? l10n.entryTimerStartedAt(text.time(state.startedAt))
                          : l10n.entryTimerPausedAt(text.time(pausedAt)),
                      key: ValueKey<bool>(running),
                      style: AppText.caption.copyWith(color: AppColors.soft),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconCircleButton(
            tone: CircleTone.white,
            diameter: 72,
            feedback: null,
            semanticLabel: running ? l10n.entryTimerPause : l10n.entryTimerResume,
            onPressed: state == null ? null : _toggle,
            icon: AnimatedSwitcher(
              duration: MotionPolicy.of(context)
                  .duration(AppDurations.base, reduced: AppDurations.reducedFade),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: MotionPolicy.of(context).allowsSpatial
                    ? ScaleTransition(
                        scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
                        child: child,
                      )
                    : child,
              ),
              child: GlyphIcon(
                running ? Glyph.pause : Glyph.play,
                key: ValueKey<bool>(running),
                size: 28,
                stroke: 5,
                color: AppColors.onWhite,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      );
    },
  );
}

class _TimerFooter extends StatefulWidget {
  const _TimerFooter({required this.controller});

  final TimerController controller;

  @override
  State<_TimerFooter> createState() => _TimerFooterState();
}

class _TimerFooterState extends State<_TimerFooter> {
  bool _ending = false;

  Future<void> _end(Future<void> Function(BuildContext context) action) async {
    if (_ending) return;
    _ending = true;
    final sheet = AppSheetController.of(context);
    await action(context);
    if (mounted) sheet.close();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final atRisk = widget.controller.valueAtRisk;
      final actions = Row(
        children: <Widget>[
          Expanded(
            flex: 2,
            child: GhostButton(
              label: l10n.entryTimerDiscard,
              onPressed: () => _end(discardLiveTimer),
            ),
          ),
          const SizedBox(width: AppSpacing.tileGap),
          Expanded(
            flex: 3,
            child: HoldButton(
              label: l10n.entryTimerFinish,
              hintLabel: l10n.entryTimerKeepHolding,
              semanticLabel: l10n.entryTimerFinishAction,
              color: Color(widget.controller.tracker?.color ?? AppColors.ink.toARGB32()),
              onHeld: () => _end((context) => finishLiveTimer(context, warned: true)),
            ),
          ),
        ],
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (atRisk != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.entryTimerWillReplace(
                    EntryText.isolate(EntryText.of(context).timed(atRisk)),
                  ),
                  style: AppText.caption.copyWith(color: AppColors.soft),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          actions,
        ],
      );
    },
  );
}
