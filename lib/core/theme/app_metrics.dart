import 'package:flutter/widgets.dart';

/// Corner radii, in logical pixels, from the approved mock.
abstract final class AppRadii {
  /// Bento tiles.
  static const double tile = 26;

  /// Things nested in a tile: the tile radius minus the tile padding.
  static const double tileInner = tile - AppSpacing.tilePadding;

  /// Text fields and other large wells.
  static const double field = 16;

  /// The track of a segmented control.
  static const double segment = 12;

  /// The thumb of a segmented control: the track radius minus its 3 px padding.
  static const double segmentThumb = 9;

  /// The top corners of a sheet.
  static const double sheet = 34;

  /// The bottom corners of the top bar.
  static const double topBar = 30;

  /// The bottom bar capsule: half its height.
  static const double bottomBar = AppSizes.bottomBarHeight / 2;

  /// Progress tracks.
  static const double track = 4;

  /// Capsules: pills, chips and capsule buttons.
  static const double pill = 999;

  /// [tile] as a [BorderRadius].
  static const BorderRadius tileBorder = BorderRadius.all(Radius.circular(tile));

  /// [tileInner] as a [BorderRadius].
  static const BorderRadius tileInnerBorder = BorderRadius.all(Radius.circular(tileInner));

  /// [field] as a [BorderRadius].
  static const BorderRadius fieldBorder = BorderRadius.all(Radius.circular(field));

  /// [pill] as a [BorderRadius].
  static const BorderRadius pillBorder = BorderRadius.all(Radius.circular(pill));
}

/// Spacing steps, in logical pixels.
abstract final class AppSpacing {
  /// 2: hairline gaps.
  static const double xxs = 2;

  /// 4: between a figure and its unit.
  static const double xs = 4;

  /// 8: between related items.
  static const double sm = 8;

  /// 12: the bento gap between tiles.
  static const double md = 12;

  /// 16: the screen's side margin.
  static const double lg = 16;

  /// 24: between groups.
  static const double xl = 24;

  /// 32: between sections.
  static const double xxl = 32;

  /// The gap between two tiles.
  static const double tileGap = md;

  /// The padding inside a tile.
  static const double tilePadding = 14;

  /// The margin between the screen edge and its content.
  static const double screenMargin = lg;

  /// The padding inside a sheet, left and right.
  static const double sheetPadding = 18;
}

/// Fixed sizes of the chrome and of touch targets, in logical pixels.
abstract final class AppSizes {
  /// Height of the top bar below the status bar.
  static const double topBarHeight = 60;

  /// Height of the bottom bar capsule.
  static const double bottomBarHeight = 66;

  /// How far the bottom bar floats above the bottom of the screen.
  static const double bottomBarFloat = 16;

  /// The margin between the bottom bar and the sides of the screen.
  static const double bottomBarInset = 14;

  /// Diameter of the round add button.
  static const double addButton = 62;

  /// How far the add button rises above the bar's top edge.
  static const double addButtonRise = 19;

  /// The even gap between the add button and the cradle that wraps it.
  static const double addButtonGap = 6;

  /// The smallest touch target.
  static const double minTouch = 44;

  /// Small round buttons inside tiles.
  static const double roundButton = 34;

  /// The avatar button in the top bar.
  static const double avatar = 32;

  /// Height of a progress track.
  static const double progressTrack = 7;

  /// The widest a phone layout grows before the laptop layout takes over.
  static const double compactMaxWidth = 600;
}
