import 'package:flutter/widgets.dart';

import '../core/motion/motion_policy.dart';
import '../ui/navigation/app_page_route.dart';
import '../ui/navigation/expanding_page_route.dart';

export '../ui/navigation/expanding_page_route.dart' show PageOrigin;

/// Pushes a full-screen page. Every full page of the app goes through here: in
/// from the right, out to the right, and with the finger on the back gesture
/// (owner decision 51).
///
/// With [from], the place of a tile on the screen, the page grows out of that
/// tile and goes back into it instead, unless motion is reduced.
Future<T?> pushPage<T>(NavigatorState navigator, WidgetBuilder builder, {PageOrigin? from}) {
  final policy = navigator.context.getInheritedWidgetOfExactType<MotionPolicyScope>()?.policy;
  if (from != null && (policy ?? MotionPolicy.full).allowsSpatial && from() != null) {
    return navigator.push<T>(ExpandingPageRoute<T>(builder: builder, origin: from));
  }
  return navigator.push<T>(AppPageRoute<T>(builder: builder));
}
