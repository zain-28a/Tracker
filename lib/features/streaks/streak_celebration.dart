import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import 'streak_watcher.dart';

/// Lays a small card under the top bar when a tracker's days in a row go up:
/// the number rolls to its new value, stays a moment and leaves by itself. A
/// tap or a flick upward sends it away.
///
/// Placed above the navigator, so it shows wherever the entry was logged. The
/// milestone token goes through the feedback service, which follows the
/// haptics and sound settings.
class StreakCelebrationHost extends StatefulWidget {
  /// Hosts the card over [child].
  const StreakCelebrationHost({super.key, required this.child});

  /// The app.
  final Widget child;

  /// How long the card stays.
  static const Duration stay = Duration(milliseconds: 3200);

  @override
  State<StreakCelebrationHost> createState() => _StreakCelebrationHostState();
}

class _StreakCelebrationHostState extends State<StreakCelebrationHost>
    with TickerProviderStateMixin {
  StreakWatcher? _watcher;

  /// 0 away, 1 in place.
  late final SpringController _presence = SpringController(vsync: this)..addListener(_dropWhenGone);

  /// The time on screen, 0 to 1. A clock, not a motion.
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: StreakCelebrationHost.stay,
    animationBehavior: AnimationBehavior.preserve,
  )..addListener(_tick);

  StreakRise? _rise;
  bool _rolled = false;
  bool _leaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _watcher ??= StreakWatcher(AppScope.of(context), onRise: _show, onFall: _fall);
  }

  void _show(StreakRise rise) {
    if (!mounted) return;
    FeedbackScope.of(context).play(FeedbackToken.milestone);
    setState(() {
      _rise = rise;
      _rolled = false;
      _leaving = false;
    });
    final policy = MotionPolicy.of(context);
    _presence.animateTo(
      1,
      spring: policy.allowsSpatial ? AppSprings.playful : AppSprings.effects,
      policy: policy,
    );
    _time.forward(from: 0);
  }

  void _tick() {
    // The old number is seen for a moment before it rolls.
    if (!_rolled && _time.value >= 0.14) setState(() => _rolled = true);
    if (_time.isCompleted) _leave();
  }

  void _fall(String trackerId) {
    if (_rise?.tracker.id == trackerId) _leave();
  }

  void _leave() {
    if (_leaving || _rise == null || !mounted) return;
    _leaving = true;
    _time.stop();
    final policy = MotionPolicy.of(context);
    _presence.animateTo(
      0,
      spring: policy.allowsSpatial ? AppSprings.snappy : AppSprings.effects,
      policy: policy,
    );
  }

  void _dropWhenGone() {
    if (_leaving && _rise != null && _presence.value <= 0.004) setState(() => _rise = null);
  }

  @override
  void dispose() {
    _watcher?.dispose();
    _presence.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rise = _rise;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        widget.child,
        if (rise != null)
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: MediaQuery.viewPaddingOf(context).top + AppSizes.topBarHeight + AppSpacing.sm,
            child: _card(context, rise),
          ),
      ],
    );
  }

  Widget _card(BuildContext context, StreakRise rise) {
    final spatial = MotionPolicy.of(context).allowsSpatial;
    final surface = FloatingSurfaceScope.of(context);
    final l10n = context.l10n;
    final color = Color(rise.tracker.color);
    final shown = _rolled ? rise.days : rise.days - 1;

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GeometryLtr(
            child: RollingNumber(
              key: ValueKey<String>(rise.tracker.id),
              value: shown,
              style: AppText.figureLarge.copyWith(fontSize: 40),
              semanticLabel: '$shown',
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.streakUnit(rise.days), style: AppText.tileTitle),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ColorDot(color: color),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        rise.tracker.name,
                        style: AppText.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Center(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: l10n.streakAnnounce(rise.tracker.name, rise.days),
        child: ExcludeSemantics(
          child: GestureDetector(
            onTap: _leave,
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < 0) _leave();
            },
            child: AnimatedBuilder(
              animation: _presence,
              builder: (context, child) {
                final p = _presence.value;
                return Transform.translate(
                  offset: Offset(0, spatial ? (p - 1) * 28 : 0),
                  child: Transform.scale(scale: spatial ? 0.92 + 0.08 * p : 1, child: child),
                );
              },
              child: surface(
                context,
                FloatingSurface(
                  kind: FloatingSurfaceKind.toast,
                  borderRadius: AppRadii.tileBorder,
                  presence: _presence.opacity,
                ),
                FadeTransition(
                  opacity: _presence.opacity,
                  child: DecoratedBox(
                    // The tracker's own colour, faint, from the number's side.
                    decoration: BoxDecoration(
                      borderRadius: AppRadii.tileBorder,
                      gradient: RadialGradient(
                        center: Alignment.centerLeft,
                        radius: 1.6,
                        colors: <Color>[
                          color.withValues(alpha: 0.22),
                          AppColors.black.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
