import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';

/// The live timer: whose it is, the time counted, pause and finish.
///
/// The tracker's colour shines from under the tile while time runs and draws
/// back when it is paused.
class TimerTile extends StatefulWidget {
  /// Creates the tile.
  const TimerTile({
    super.key,
    required this.timer,
    required this.tracker,
    required this.onOpen,
    required this.onPausedChanged,
    required this.onFinish,
  });

  /// The live timer.
  final TimerState timer;

  /// The tracker being timed.
  final Tracker tracker;

  /// Opens the full timer view.
  final VoidCallback onOpen;

  /// Called with `true` to pause and `false` to resume.
  final ValueChanged<bool> onPausedChanged;

  /// Ends the session and logs it, with its own feedback.
  final VoidCallback onFinish;

  @override
  State<TimerTile> createState() => _TimerTileState();
}

class _TimerTileState extends State<TimerTile> with SingleTickerProviderStateMixin {
  /// 1 while time runs.
  late final SpringController _live = SpringController(
    vsync: this,
    value: widget.timer.isRunning ? 1 : 0,
  );

  @override
  void didUpdateWidget(TimerTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.timer.isRunning ? 1.0 : 0.0;
    if (_live.target != target) _live.animateTo(target, policy: MotionPolicy.of(context));
  }

  @override
  void dispose() {
    _live.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final clock = AppScope.of(context).clock;
    final timer = widget.timer;
    final running = timer.isRunning;
    final color = Color(widget.tracker.color);
    final content = Row(
      children: <Widget>[
        Expanded(
          child: Pressable(
            onPressed: widget.onOpen,
            borderRadius: AppRadii.tileInnerBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ColorDot(color: color, size: 8),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        widget.tracker.name,
                        style: AppText.tileTitle.copyWith(color: AppColors.soft),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!running) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      Text(l10n.todayTimerPaused, style: AppText.meta, maxLines: 1),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: RollingClock(
                    elapsed: () => timer.elapsed(clock.now()),
                    running: running,
                    style: AppText.figureLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        GhostButton(
          compact: true,
          label: l10n.todayFinish,
          feedback: null,
          onPressed: widget.onFinish,
        ),
        const SizedBox(width: AppSpacing.sm),
        IconCircleButton(
          tone: CircleTone.white,
          diameter: AppSizes.minTouch,
          semanticLabel: running ? l10n.todayPause : l10n.todayResume,
          feedback: running ? FeedbackToken.selection : FeedbackToken.timerStart,
          onPressed: () => widget.onPausedChanged(running),
          icon: GlyphIcon(
            running ? Glyph.pause : Glyph.play,
            size: 18,
            stroke: 3,
            color: AppColors.onWhite,
          ),
        ),
      ],
    );
    return AnimatedBuilder(
      animation: _live,
      child: content,
      builder: (context, child) => DepthTile(
        glow: Color.lerp(AppColors.black, color, _live.value.clamp(0.0, 1.0)),
        child: child!,
      ),
    );
  }
}
