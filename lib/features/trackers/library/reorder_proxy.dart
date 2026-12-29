import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../ui/controls/controls.dart';

/// A row while it is carried: raised off the list on a brighter slab of its
/// own, a little wider than its place.
class ReorderProxy extends StatelessWidget {
  /// Draws [child], [height] tall, at ([x], [y]).
  const ReorderProxy({
    super.key,
    required this.x,
    required this.y,
    required this.lift,
    required this.height,
    required this.child,
  });

  /// The sideways offset, in logical pixels.
  final ValueListenable<double> x;

  /// The distance from the top.
  final ValueListenable<double> y;

  /// 0 in its place, 1 in the air.
  final SpringController lift;

  /// The height of the row.
  final double height;

  /// The row.
  final Widget child;

  /// How much wider the row gets in the air, in logical pixels. A fixed
  /// amount, so that wide and narrow lists lift alike.
  static const double growth = 10;

  @override
  Widget build(BuildContext context) {
    final spatial = MotionPolicy.of(context).allowsSpatial;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) => AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[x, y, lift]),
            builder: (context, child) => Transform.translate(
              offset: Offset(x.value, y.value),
              child: Transform.scale(
                scale: spatial ? 1 + growth / constraints.maxWidth * lift.value : 1,
                child: child,
              ),
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: height,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: FadeTransition(
                        opacity: lift.opacity,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: AppRadii.fieldBorder,
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: AppColors.black,
                                offset: Offset(0, 10),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: DepthTile(
                            hero: true,
                            radius: AppRadii.field,
                            child: SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
