import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/theme/app_metrics.dart';
import '../../ui/controls/undo_toast.dart';
import '../../ui/glass/glass.dart';
import 'shell_scope.dart';

/// Where content goes between the two floating bars, for the tab screens.
abstract final class ShellMetrics {
  /// The widest the content of a tab grows, side margins included. On a
  /// laptop it stays centred at this width instead of stretching.
  static const double contentMaxWidth = 1080;

  /// The widest the bottom bar grows.
  static const double bottomBarMaxWidth = 440;

  /// The window width from which the sidebar takes the place of the bars.
  static const double sidebarFrom = 1000;

  /// The width of the sidebar.
  static const double sidebarWidth = 232;

  /// The space between a bar and the first or last tile.
  static const double barGap = AppSpacing.lg;

  /// How far the bottom bar floats above the bottom of the screen.
  static double bottomBarOffset(BuildContext context) =>
      AppSizes.bottomBarFloat + MediaQuery.viewPaddingOf(context).bottom;

  /// The padding of a tab's scroll view, for a view [width] wide: content
  /// starts clear of the top bar, ends clear of the bottom bar and of a toast
  /// while there is one, and is
  /// centred when the screen is wide. The scroll view itself stays as wide as
  /// the screen, so that the mouse wheel works anywhere on it.
  ///
  /// What a screen hangs under the top bar itself is counted in; see
  /// [ShellInset].
  ///
  /// Beside the sidebar there are no bars, and the content only keeps clear of
  /// the edges.
  static EdgeInsets scrollPadding(BuildContext context, double width) {
    final safe = MediaQuery.viewPaddingOf(context);
    final centred = (width - contentMaxWidth) / 2;
    final bars = !(ShellScope.maybeOf(context)?.hasSidebar ?? false);
    return EdgeInsets.fromLTRB(
      math.max(safe.left, centred) + AppSpacing.screenMargin,
      (bars ? GlassTopBar.heightOf(context) + barGap : safe.top + AppSpacing.xl) +
          ShellInset.topOf(context),
      math.max(safe.right, centred) + AppSpacing.screenMargin,
      (bars
              ? bottomBarOffset(context) + GlassBottomBarShape.height + barGap
              : safe.bottom + AppSpacing.xl) +
          UndoToastHost.clearanceOf(context),
    );
  }
}
