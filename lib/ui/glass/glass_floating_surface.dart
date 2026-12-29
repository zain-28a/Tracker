import 'package:flutter/widgets.dart';

import '../depth/floating_surface.dart';
import 'glass_panels.dart';

/// The glass material of sheets and toasts, in the form [FloatingSurfaceScope]
/// asks for. The app root provides it.
Widget glassFloatingSurface(BuildContext context, FloatingSurface surface, Widget child) =>
    switch (surface.kind) {
      FloatingSurfaceKind.sheet => ValueListenableBuilder<double>(
        valueListenable: surface.solidity,
        child: child,
        builder: (context, solidity, child) => GlassSheetSurface(
          radius: surface.borderRadius.topLeft.x,
          solidity: solidity,
          presence: surface.presence,
          child: child!,
        ),
      ),
      FloatingSurfaceKind.toast => GlassToastSurface(
        // The toast has already padded its content.
        padding: EdgeInsets.zero,
        presence: surface.presence,
        child: child,
      ),
    };
