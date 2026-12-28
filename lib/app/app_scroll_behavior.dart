import 'dart:ui';

import 'package:flutter/material.dart';

/// Scrolling as on iOS on every platform: content follows the finger past
/// its ends and springs back, with no glow or stretch effect. Mouse and
/// trackpad drags scroll too, for the laptop version.
class AppScrollBehavior extends MaterialScrollBehavior {
  /// Creates the behaviour.
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.mouse,
    PointerDeviceKind.unknown,
  };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
