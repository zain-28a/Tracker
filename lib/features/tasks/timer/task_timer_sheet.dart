import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../../entry/entry_text.dart';
import '../../entry/sheet_flow.dart';
import '../../entry/timer/breathing_glow.dart';
import '../../entry/timer/hold_button.dart';
import '../logic/task_actions.dart';
import 'live_timer.dart';
import 'task_timer_flow.dart';

/// Opens the full view of the timer of the task with [taskId]: the clock beside
/// the estimate, pause and resume, finish (a half-second hold), discard, and
/// finishing the task along with it. Does nothing when the task is not being
/// timed. The future completes when the sheet has closed.
Future<void> showTaskTimerSheet(BuildContext context, String taskId) async {
  final services = AppScope.of(context);
  final repositories = services.repositories;
  final live = await readLiveTaskTimer(repositories, taskId);
  if (live == null) return;
  final sessions = await repositories.tasks.sessions.watchTask(taskId).first;
  if (!context.mounted) return;
  services.frontTimer.show(live.id);
  final view = _TimerView(LiveTimers(repositories), live);
  final earlier = sessions.fold(Duration.zero, (sum, session) => sum + session.elapsed);
  await openFlowPage(
    context,
    title: live.name,
    builder: (_) => PageOwner(
      onDispose: view.dispose,
      child: _Body(view: view, earlier: earlier),
    ),
    footer: (_) => _Footer(view: view),
  );
}

/// The timer the sheet was opened for. Once it has ended the last state stays,
/// so the clock does not fall to zero while the sheet leaves.
class _TimerView extends ChangeNotifier {
  _TimerView(this._watcher, this.live) {
    _watcher.addListener(_follow);
  }

  final LiveTimers _watcher;
  LiveTaskTimer live;
  bool isOver = false;

  void _follow() {
    final next = _watcher.value.where((timer) => timer.id == live.id).firstOrNull;
    if (next == live && !isOver) return;
    if (next is LiveTaskTimer) live = next;
    isOver = next == null;
    notifyListeners();
  }

  @override
  void dispose() {
    _watcher.dispose();
    super.dispose();
  }
}

class _Body extends StatefulWidget {
  const _Body({required this.view, required this.earlier});

  final _TimerView view;

  /// What was spent on the task before this session.
  final Duration earlier;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late Duration _last = _read();

  Duration _read() => widget.view.live.elapsed(AppScope.of(context).clock.now());

  Duration _elapsed() => widget.view.isOver ? _last : _last = _read();

  void _toggle() {
    final app = AppScope.of(context);
    final running = widget.view.live.isRunning;
    final taskId = widget.view.live.task.id;
    app.feedback.play(running ? FeedbackToken.timerStop : FeedbackToken.timerStart);
    unawaited(running ? app.tasks.timers.pause(taskId) : app.tasks.timers.resume(taskId));
  }

  String _note(EntryText text) {
    final l10n = text.l10n;
    final TaskTimer timer = widget.view.live.timer;
    final pausedAt = timer.pausedAt;
    return pausedAt == null
        ? l10n.entryTimerStartedAt(text.time(timer.startedAt))
        : l10n.entryTimerPausedAt(text.time(pausedAt));
  }

  /// "Estimate 1 h 30 min · 40 min spent before".
  String? _plan(EntryText text) {
    final estimate = widget.view.live.task.estimate;
    final parts = <String>[
      if (estimate != null) text.l10n.tasksEstimateIs(text.duration(estimate)),
      if (widget.earlier > Duration.zero) text.l10n.tasksSpentBefore(text.duration(widget.earlier)),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.view,
    builder: (context, _) {
      final l10n = context.l10n;
      final text = EntryText.of(context);
      final live = widget.view.live;
      final running = live.isRunning && !widget.view.isOver;
      return Column(
        children: <Widget>[
          BreathingGlow(
            color: live.color,
            active: running,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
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
                  for (final line in <String>[_note(text), ?_plan(text)])
                    Text(
                      line,
                      style: AppText.caption.copyWith(color: AppColors.soft),
                      textAlign: TextAlign.center,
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
            onPressed: widget.view.isOver ? null : _toggle,
            icon: GlyphIcon(
              running ? Glyph.pause : Glyph.play,
              size: 28,
              stroke: 5,
              color: AppColors.onWhite,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      );
    },
  );
}

class _Footer extends StatefulWidget {
  const _Footer({required this.view});

  final _TimerView view;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  bool _ending = false;

  Future<void> _end(Future<void> Function(BuildContext context) action) async {
    if (_ending) return;
    _ending = true;
    final sheet = AppSheetController.of(context);
    await action(context);
    if (mounted) sheet.close();
  }

  /// Finishing the task keeps the time of its timer too.
  Future<void> _complete(BuildContext context) async {
    AppScope.of(context).feedback.play(FeedbackToken.success);
    await TaskActions(context).complete(<Task>[widget.view.live.task]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              flex: 2,
              child: GhostButton(
                label: l10n.entryTimerDiscard,
                onPressed: () =>
                    _end((context) => discardTaskTimer(context, widget.view.live.task.id)),
              ),
            ),
            const SizedBox(width: AppSpacing.tileGap),
            Expanded(
              flex: 3,
              child: HoldButton(
                label: l10n.entryTimerFinish,
                hintLabel: l10n.entryTimerKeepHolding,
                semanticLabel: l10n.entryTimerFinishAction,
                color: widget.view.live.color,
                onHeld: () => _end((context) => finishTaskTimer(context, widget.view.live.task.id)),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GhostButton(
          label: l10n.tasksTimerCompleteTask,
          feedback: null,
          onPressed: () => _end(_complete),
        ),
      ],
    );
  }
}
