import 'package:flutter/widgets.dart';

import '../depth/floating_surface.dart';
import 'app_sheet.dart';
import 'sheet_view.dart';

/// The route behind `showAppSheet`. The route owns opening, closing and the
/// barrier; [SheetView] owns every movement.
class AppSheetRoute extends PopupRoute<Object?> {
  /// Creates the route showing [page].
  AppSheetRoute({
    required AppSheetPage page,
    required this.barrierLabel,
    required this.surfaceBuilder,
  }) : page = ValueNotifier<AppSheetPage>(page);

  /// The content on show.
  final ValueNotifier<AppSheetPage> page;

  /// The material of the sheet.
  final FloatingSurfaceBuilder surfaceBuilder;

  @override
  final String barrierLabel;

  static final Expando<AppSheetRoute> _open = Expando<AppSheetRoute>('open sheet');

  /// The sheet open in [navigator], if any. One on its way out does not count.
  static AppSheetRoute? openIn(NavigatorState navigator) {
    final route = _open[navigator];
    return route != null && route.isActive ? route : null;
  }

  /// Swaps the content; the previous content's caller gets `null`.
  void replacePage(AppSheetPage next) {
    final previous = page.value;
    page.value = next;
    changedInternalState();
    previous.result.complete(null);
  }

  @override
  bool get barrierDismissible => page.value.dismissible;

  // Drawn by the sheet, so that it follows the finger.
  @override
  Color? get barrierColor => null;

  @override
  Duration get transitionDuration => Duration.zero;

  /// How long the route waits for the sheet to leave. The spring that closes
  /// it aims below the screen and is past the edge well before this.
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 420);

  @override
  void install() {
    super.install();
    _open[navigator!] = this;
  }

  @override
  void didComplete(Object? result) {
    super.didComplete(result);
    final navigator = this.navigator;
    if (navigator != null && _open[navigator] == this) _open[navigator] = null;
    final completer = page.value.result;
    if (!completer.isCompleted) completer.complete(result);
  }

  @override
  void dispose() {
    page.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> _) =>
      SheetView(route: this);
}
