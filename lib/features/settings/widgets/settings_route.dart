import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/widgets.dart';

import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';

/// The route to a page inside the settings: a push that the edge swipe can
/// take back, or a short fade when motion is reduced.
Route<void> settingsRoute(BuildContext context, WidgetBuilder builder) {
  final policy = MotionPolicy.of(context);
  if (policy.allowsSpatial) return CupertinoPageRoute<void>(builder: builder);
  final fade = policy.duration(AppDurations.reducedFade);
  return PageRouteBuilder<void>(
    transitionDuration: fade,
    reverseTransitionDuration: fade,
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
