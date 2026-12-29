import 'package:flutter/widgets.dart';

import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_metrics.dart';
import 'app_page_route.dart';
import 'back_gesture.dart';

/// Where on the screen the thing a page opens from is now; `null` when it is
/// not there.
typedef PageOrigin = Rect? Function();

/// A page that grows out of the tile it was opened from and goes back into it.
///
/// The page is laid out at its full size from the start and only moved, scaled
/// and cut to the outline of the tile, so nothing in it reflows and nothing
/// fades. What it grows out of is asked again when it closes: when the tile is
/// gone by then, the page leaves to the right as any other does. The back
/// gesture moves it with the finger, as with [AppPageRoute].
class ExpandingPageRoute<T> extends AppPageRoute<T> {
  /// Creates the route.
  ExpandingPageRoute({required super.builder, required this.origin, this.originRadius = 16});

  /// The place it opens from.
  final PageOrigin origin;

  /// The corners of that place.
  final double originRadius;

  Rect? _from;

  /// The page below stays where it is: the tile is on it.
  @override
  DelegatedTransitionBuilder? get delegatedTransition => _staysPut;

  static Widget? _staysPut(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) => child;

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
  void handleStartBackGesture({double progress = 0}) {
    _from = origin();
    super.handleStartBackGesture(progress: progress);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => BackGestureArea(
    route: this,
    child: LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: animation,
        child: RepaintBoundary(child: child),
        builder: (context, child) {
          final t = animation.value.clamp(0.0, 1.0);
          final size = constraints.biggest;
          final from = _from;
          // A spring may overshoot; a page does not.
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
