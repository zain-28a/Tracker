import 'package:flutter/widgets.dart';

import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';

/// Moves a page between its place and the right side of the screen, and gives
/// way to the page that comes in over it.
///
/// Both are plain functions of the two animations, so a finger, a spring and
/// the back button all look the same and can hand over to each other at any
/// point. The page itself is never made transparent: glass on it needs a
/// backdrop to read.
class AppPageTransition extends StatelessWidget {
  /// Creates the transition around [child].
  const AppPageTransition({
    super.key,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  /// 1 with the page in place, 0 with the page off to the right.
  final Animation<double> animation;

  /// How far the next page covers this one, 0 to 1.
  final Animation<double> secondaryAnimation;

  /// The page.
  final Widget child;

  /// The corners of a page on the move, close to those of a phone's screen.
  static const double radius = 34;

  /// How much smaller a page is by the time it is gone.
  static const double shrink = 0.06;

  /// How far a covered page moves to the left, in widths of the screen.
  static const double parallax = 0.22;

  /// How dark a covered page gets.
  static const double dim = 0.5;

  @override
  Widget build(BuildContext context) {
    // Under reduced motion a short fade stands in for the movement.
    final moves = MotionPolicy.of(context).allowsSpatial;
    final width = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[animation, secondaryAnimation]),
      child: child,
      builder: (context, child) {
        final away = 1 - animation.value.clamp(0.0, 1.0);
        final covered = moves ? secondaryAnimation.value.clamp(0.0, 1.0) : 0.0;
        final out = moves ? away : 0.0;
        // The corners round off at once; the rest follows the movement.
        final lift = (out / 0.06).clamp(0.0, 1.0);
        final scale = 1 - shrink * out;
        final corners = BorderRadius.circular(radius * lift);
        return Opacity(
          opacity: moves ? 1 : 1 - away,
          child: Transform(
            // Scaled about the left edge, which stays with the finger.
            alignment: Alignment.centerLeft,
            transform: Matrix4.translationValues(width * (out - parallax * covered), 0, 0)
              ..scaleByDouble(scale, scale, 1, 1),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: corners,
                boxShadow: lift == 0
                    ? null
                    : <BoxShadow>[
                        BoxShadow(
                          color: AppColors.black.withValues(alpha: 0.7 * lift),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ],
              ),
              child: ClipRRect(
                borderRadius: corners,
                clipBehavior: lift == 0 ? Clip.none : Clip.antiAlias,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: corners,
                    color: covered == 0 ? null : AppColors.black.withValues(alpha: dim * covered),
                    // Black on black has no edge; a hairline of light gives one.
                    border: lift == 0
                        ? null
                        : Border.all(color: AppColors.ink.withValues(alpha: 0.13 * lift)),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
