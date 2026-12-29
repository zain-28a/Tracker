import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../core/motion/app_springs.dart';
import '../core/motion/motion_policy.dart';
import '../core/theme/app_metrics.dart';

/// Where on the screen the thing a page opens from is now; `null` when it is
/// not there.
typedef PageOrigin = Rect? Function();

/// A page that grows out of the tile it was opened from and goes back into it.
///
/// The page is laid out at its full size from the start and only moved, scaled
/// and cut to the outline of the tile, so nothing in it reflows and nothing
/// fades. What it grows out of is asked again when it closes: when the tile is
/// gone by then, the page leaves to the right as any other does.
class ExpandingPageRoute<T> extends PageRoute<T> {
  /// Creates the route.
  ExpandingPageRoute({required this.builder, required this.origin, this.originRadius = 16});

  /// Builds the page.
  final WidgetBuilder builder;

  /// The place it opens from.
  final PageOrigin origin;

  /// The corners of that place.
  final double originRadius;

  Rect? _from;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => AppDurations.page;

  @override
  TickerFuture didPush() {
    _from = origin();
    return super.didPush();
  }

  @override
  bool didPop(T? result) {
    _from = origin();
    return super.didPop(result);
  }

  @override
  Simulation? createSimulation({required bool forward}) => SpringSimulation(
    AppSprings.withoutBounce(AppSprings.smooth),
    controller!.value,
    forward ? 1 : 0,
    controller!.velocity,
    tolerance: const Tolerance(distance: 0.0005, velocity: 0.01),
    snapToEnd: true,
  );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(scopesRoute: true, explicitChildNodes: true, child: builder(context));

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => LayoutBuilder(
    builder: (context, constraints) => AnimatedBuilder(
      animation: animation,
      child: RepaintBoundary(child: child),
      builder: (context, child) {
        final t = animation.value.clamp(0.0, 1.0);
        final size = constraints.biggest;
        final from = _from;
        final still = MotionPolicy.of(context).allowsSpatial ? t : t.ceilToDouble();
        // The same widgets in every state: the page must not be built anew.
        final place = from == null
            ? Offset(size.width * (1 - still), 0) & size
            : Rect.lerp(from, Offset.zero & size, still)!;
        final scale = from == null ? 1.0 : place.width / size.width;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ClipPath(
              clipBehavior: still == 1 ? Clip.none : Clip.antiAlias,
              clipper: _OutlineClipper(place, originRadius * (1 - still)),
              child: Transform(
                transform: Matrix4.identity()
                  ..translateByDouble(place.left, place.top, 0, 1)
                  ..scaleByDouble(scale, scale, 1, 1),
                child: child,
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _OutlineClipper extends CustomClipper<Path> {
  const _OutlineClipper(this.place, this.radius);

  final Rect place;
  final double radius;

  @override
  Path getClip(Size size) =>
      Path()
        ..addRRect(RRect.fromRectAndRadius(place, Radius.circular(radius.clamp(0, AppRadii.tile))));

  @override
  bool shouldReclip(_OutlineClipper oldClipper) =>
      oldClipper.place != place || oldClipper.radius != radius;
}
