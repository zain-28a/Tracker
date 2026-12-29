import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';

import '../core/motion/motion_policy.dart';
import 'expanding_page_route.dart';

export 'expanding_page_route.dart' show PageOrigin;

/// Pushes a full-screen page. Every full page of tasks, appointments and the
/// settings goes through here, so the way pages come and go is decided in this
/// one place.
///
/// With [from], the place of a tile on the screen, the page grows out of that
/// tile, unless motion is reduced.
Future<T?> pushPage<T>(NavigatorState navigator, WidgetBuilder builder, {PageOrigin? from}) {
  final policy = navigator.context.getInheritedWidgetOfExactType<MotionPolicyScope>()?.policy;
  if (from != null && (policy ?? MotionPolicy.full).allowsSpatial && from() != null) {
    return navigator.push<T>(ExpandingPageRoute<T>(builder: builder, origin: from));
  }
  return navigator.push<T>(MaterialPageRoute<T>(builder: builder));
}
