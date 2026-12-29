import 'package:flutter/widgets.dart';

import '../../../core/motion/app_curves.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';

/// The first appearance of tile [index] of a board: it rises a little into
/// place, just after the tile before it. All tiles share one [animation],
/// which runs once.
class BoardEntrance extends StatelessWidget {
  /// Wraps [child].
  const BoardEntrance({
    super.key,
    required this.animation,
    required this.index,
    required this.child,
  });

  /// Runs from 0 to 1 over [duration].
  final Animation<double> animation;

  /// The place of the tile on the board.
  final int index;

  /// The tile.
  final Widget child;

  /// The time for a whole board to arrive.
  static final Duration duration = AppStagger.maxItemDelay + AppDurations.medium;

  static const double _rise = 14;

  @override
  Widget build(BuildContext context) {
    final rises = MotionPolicy.of(context).allowsSpatial;
    final begin = AppStagger.itemDelay(index).inMilliseconds / duration.inMilliseconds;
    final length = AppDurations.medium.inMilliseconds / duration.inMilliseconds;
    final curve = Interval(begin, (begin + length).clamp(0.0, 1.0), curve: AppCurves.enter);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = curve.transform(animation.value);
        return Transform.translate(
          offset: Offset(0, rises ? _rise * (1 - t) : 0),
          child: Opacity(opacity: t, child: child),
        );
      },
    );
  }
}
