import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/settings/app_settings.dart';
import '../glass/glass_geometry.dart';
import '../glass/glass_optics.dart';
import '../glass/glass_quality.dart';
import '../glass/glass_surface.dart';

/// A bubble of glass over one of [count] places in a row: a lens over the
/// labels beneath it (owner decision 63).
///
/// It is a drawing and nothing else. Whoever moves it says where it is and how
/// fast it goes, in places and places per second, on every frame; it fills the
/// row, works out its own outline and never takes a touch. Place it over the
/// labels in a [Stack], so that it has them behind it.
///
/// * **Refractive:** real glass. The labels bend and split their colours a
///   little where they pass under its edges.
/// * **Frosted:** no light can be bent, so the bubble shows [labels] once more
///   over its own face, a little larger.
/// * **Solid:** a plain raised piece with the labels on it.
class LensBubble extends StatelessWidget {
  /// Creates the bubble.
  const LensBubble({
    super.key,
    required this.position,
    required this.velocity,
    required this.count,
    required this.labels,
    this.radius = 18,
  });

  /// Where it stands: 1.5 is half way between the second and the third place.
  final double position;

  /// How fast it goes, in places per second; to the right is positive.
  final double velocity;

  /// How many places there are, all of one width.
  final int count;

  /// The labels as they look when chosen, laid out over the whole row.
  final Widget labels;

  /// Its corners at rest.
  final double radius;

  /// The speed at which it is stretched as far as it goes.
  static const double _fast = 7;

  /// The outline in a row of [size]: longer and flatter the faster it goes,
  /// with its volume kept.
  static Rect outline(Size size, {required double position, required double speed, int count = 1}) {
    final slot = size.width / count;
    final stretch = 0.16 * (speed.abs() / _fast).clamp(0.0, 1.0);
    return Rect.fromCenter(
      center: Offset(slot * (position + 0.5), size.height / 2),
      width: slot * (1 + stretch),
      height: size.height / (1 + stretch * 0.8),
    );
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: GeometryLtr(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            final rect = outline(size, position: position, speed: velocity, count: count);
            final quality = GlassQualityScope.of(context);
            return Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fromRect(
                  rect: rect,
                  child: GlassSurface(
                    shape: GlassRoundedShape(radius: radius),
                    material: GlassMaterial.bubble((velocity.abs() / _fast).clamp(0.0, 1.0)),
                    clipChild: true,
                    child: quality == GlassQuality.refractive
                        ? const SizedBox.expand()
                        : _again(size, rect, larger: quality == GlassQuality.frosted),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  /// The labels a second time, in the place they have beneath.
  Widget _again(Size size, Rect rect, {required bool larger}) => OverflowBox(
    alignment: Alignment.topLeft,
    minWidth: size.width,
    maxWidth: size.width,
    minHeight: size.height,
    maxHeight: size.height,
    child: Transform.translate(
      offset: -rect.topLeft,
      child: Transform.scale(
        scale: larger ? 1.07 : 1,
        origin: rect.center - size.center(Offset.zero),
        child: labels,
      ),
    ),
  );
}
