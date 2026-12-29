import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/theme/app_metrics.dart';
import 'glass_geometry.dart';
import 'glass_optics.dart';
import 'glass_surface.dart';

/// Shadows that keep text readable on the clear refractive tier, whatever
/// scrolls beneath it. Add them to the style of any label on a bar.
const List<Shadow> glassTextShadows = <Shadow>[
  Shadow(color: Color(0xFF000000), offset: Offset(0, 1), blurRadius: 3),
  Shadow(color: Color(0xFF000000), blurRadius: 8),
];

/// The top bar: glass hanging from above the screen.
///
/// It has no top edge; only its bottom edge and corners are optical. Content
/// sits below the status bar, [leading] at the left and [trailing] at the
/// right in both languages (owner decision 41). Place it at the top of a
/// [Stack], full width, and give the scroll view under it [heightOf] of top
/// padding.
class GlassTopBar extends StatelessWidget {
  /// Creates the bar.
  const GlassTopBar({
    super.key,
    this.leading,
    this.trailing,
    this.contentUnderneath = true,
    this.density = 0,
  });

  /// From 0, clear glass, to 1, none of what is behind it. For a bar over a
  /// white page, where clear glass turns to grey.
  final double density;

  /// The wordmark or a title, at the left.
  final Widget? leading;

  /// The avatar or an action, at the right.
  final Widget? trailing;

  /// Whether content has scrolled under the bar. See
  /// [GlassSurface.contentUnderneath].
  final bool contentUnderneath;

  /// The outline: open at the top.
  static const GlassShape shape = GlassRoundedShape(
    radius: AppRadii.topBar,
    bleed: GlassBleed(top: true),
  );

  /// The height of the bar with the status bar above its content.
  static double heightOf(BuildContext context) =>
      AppSizes.topBarHeight + MediaQuery.viewPaddingOf(context).top;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context);
    return GeometryLtr(
      child: GlassSurface(
        shape: shape,
        material: GlassMaterial.topBar.solidified(density),
        contentUnderneath: contentUnderneath,
        interactive: true,
        child: SizedBox(
          height: AppSizes.topBarHeight + inset.top,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg + AppSpacing.xs + inset.left,
              inset.top,
              AppSpacing.lg + inset.right,
              0,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: leading),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The shape and placement of the bottom bar and its add button.
///
/// A capsule, flat along the bottom, whose top edge wraps round the button:
/// the cradle is concentric with it and an even gap away. Two thirds of the
/// button sit inside the bar and a third rises above it.
abstract final class GlassBottomBarShape {
  /// The centre of the button and of the cradle, below the bar's top edge.
  static const double centerY = AppSizes.addButton / 2 - AppSizes.addButtonRise;

  /// The radius of the cradle: the button's plus the gap.
  static const double cradleRadius = AppSizes.addButton / 2 + AppSizes.addButtonGap;

  /// The bar with the part of the button that rises above it.
  static const double height = AppSizes.bottomBarHeight + AppSizes.addButtonRise;

  /// The width to leave free in the middle of the tab row.
  static const double centerGap = 104;

  /// The outline of the bar.
  static const GlassShape shape = GlassCradleShape(
    cradleRadius: cradleRadius,
    centerY: centerY,
    smoothing: 7,
  );

  /// The button's restrained light on the glass and along the cradle.
  static const GlassLamp lamp = GlassLamp(center: Offset(0, centerY));

  /// Where the bar is inside a frame of [width].
  static Rect barRect(double width) =>
      Rect.fromLTWH(0, AppSizes.addButtonRise, width, AppSizes.bottomBarHeight);

  /// Where the button is inside a frame of [width].
  static Rect buttonRect(double width) =>
      Rect.fromLTWH((width - AppSizes.addButton) / 2, 0, AppSizes.addButton, AppSizes.addButton);
}

/// The bottom bar's glass with a slot for the tab row and one for the button.
///
/// It is [GlassBottomBarShape.height] tall and as wide as it is allowed to
/// be. Touches in the empty corners beside the button, above the bar, pass
/// through to the content below.
class GlassBottomBar extends StatelessWidget {
  /// Creates the bar. [child] is the row of tabs; leave
  /// [GlassBottomBarShape.centerGap] free in its middle.
  const GlassBottomBar({
    super.key,
    required this.child,
    required this.button,
    this.contentUnderneath = true,
  });

  /// The tab row, laid out over the glass, left to right in both languages.
  final Widget child;

  /// The round add button; given exactly the size of [AppSizes.addButton].
  final Widget button;

  /// Whether content has scrolled under the bar. See
  /// [GlassSurface.contentUnderneath].
  final bool contentUnderneath;

  @override
  Widget build(BuildContext context) {
    return GeometryLtr(
      child: SizedBox(
        height: GlassBottomBarShape.height,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: AppSizes.bottomBarHeight,
              child: GlassSurface(
                shape: GlassBottomBarShape.shape,
                material: GlassMaterial.bottomBar,
                lamp: GlassBottomBarShape.lamp,
                contentUnderneath: contentUnderneath,
                interactive: true,
                child: child,
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox.square(dimension: AppSizes.addButton, child: button),
            ),
          ],
        ),
      ),
    );
  }
}
