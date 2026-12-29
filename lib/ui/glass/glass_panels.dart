import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/app_metrics.dart';
import 'glass_geometry.dart';
import 'glass_optics.dart';
import 'glass_surface.dart';

/// The glass of a sheet: round at the top, continuing past the bottom of the
/// screen.
///
/// It draws only the surface; the sheet that moves it owns the drag, the
/// grabber and the scrim. Text follows the reading direction as usual.
class GlassSheetSurface extends StatelessWidget {
  /// Creates the surface behind [child], which is cut to its corners.
  const GlassSheetSurface({
    super.key,
    required this.child,
    this.solidity = 0,
    this.radius = AppRadii.sheet,
    this.contentUnderneath = true,
    this.presence,
  });

  /// The content of the sheet.
  final Widget child;

  /// How opaque the glass has become, 0 to 1. Drive it from the sheet's
  /// position: 0 up to about half height, 1 at full height, where the
  /// backdrop is no longer filtered.
  final double solidity;

  /// The radius of the top corners.
  final double radius;

  /// Whether the screen behind shows anything. See
  /// [GlassSurface.contentUnderneath].
  final bool contentUnderneath;

  /// Fades the material. See [GlassSurface.presence].
  final ValueListenable<double>? presence;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      shape: GlassRoundedShape(radius: radius, bleed: const GlassBleed(bottom: true)),
      material: GlassMaterial.sheet.solidified(solidity),
      contentUnderneath: contentUnderneath,
      presence: presence,
      clipChild: true,
      child: child,
    );
  }
}

/// The glass of a toast: a small capsule that floats over anything, throws a
/// shadow, and gives a little under a finger.
class GlassToastSurface extends StatelessWidget {
  /// Creates the surface behind [child].
  const GlassToastSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      AppSpacing.sheetPadding,
      AppSpacing.sm,
      AppSpacing.sm,
      AppSpacing.sm,
    ),
    this.presence,
  });

  /// The message and its action.
  final Widget child;

  /// The space around [child].
  final EdgeInsetsGeometry padding;

  /// Fades the material. See [GlassSurface.presence].
  final ValueListenable<double>? presence;

  /// The least height, so the capsule holds a full touch target.
  static const double minHeight = AppSizes.minTouch + AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      // Half the least height: a capsule for one line, a rounded card for more.
      shape: const GlassRoundedShape(radius: minHeight / 2),
      material: GlassMaterial.toast,
      interactive: true,
      pressStretch: 0.012,
      shadow: true,
      presence: presence,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: padding,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            heightFactor: 1,
            child: child,
          ),
        ),
      ),
    );
  }
}
