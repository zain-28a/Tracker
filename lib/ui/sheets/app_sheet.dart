import 'dart:async';

import 'package:flutter/widgets.dart';

import '../depth/floating_surface.dart';
import 'sheet_detent.dart';
import 'sheet_route.dart';

export 'sheet_detent.dart' show SheetDetent;

/// Moves or closes the sheet that a widget is in. Get it with [of].
abstract interface class AppSheetController {
  /// The detent the sheet rests at or is heading for.
  SheetDetent get detent;

  /// Springs to [detent], or the nearest one the sheet has.
  void animateTo(SheetDetent detent);

  /// Closes the sheet; the future of `showAppSheet` completes with [result].
  void close([Object? result]);

  /// The controller of the sheet around [context].
  static AppSheetController of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppSheetScope>();
    assert(scope != null, 'No app sheet above this context.');
    return scope!.controller;
  }
}

/// Carries the [AppSheetController] to the content of a sheet.
class AppSheetScope extends InheritedWidget {
  /// Provides [controller] to [child].
  const AppSheetScope({super.key, required this.controller, required super.child});

  /// The sheet's controller.
  final AppSheetController controller;

  @override
  bool updateShouldNotify(AppSheetScope oldWidget) => controller != oldWidget.controller;
}

/// One content of a sheet, with the future its caller waits on.
class AppSheetPage {
  /// Describes a content.
  AppSheetPage({
    required this.builder,
    required this.detents,
    required this.initialDetent,
    required this.dismissible,
    this.title,
    this.footer,
    this.ownScroll = false,
  }) : assert(detents.isNotEmpty, 'A sheet needs a detent'),
       assert(
         !ownScroll || !detents.contains(SheetDetent.compact),
         'A body that scrolls by itself has no height of its own',
       );

  /// Builds the scrolling body.
  final WidgetBuilder builder;

  /// The heading, already localised.
  final String? title;

  /// Builds what stays pinned under the body: the main button, usually.
  final WidgetBuilder? footer;

  /// Whether the body fills the sheet and scrolls by itself.
  final bool ownScroll;

  /// The heights the sheet can rest at.
  final Set<SheetDetent> detents;

  /// The height it opens at.
  final SheetDetent initialDetent;

  /// Whether a drag down or a tap outside closes the sheet.
  final bool dismissible;

  /// Completes when this content is closed or replaced.
  final Completer<Object?> result = Completer<Object?>();
}

/// Opens a sheet from the bottom of the screen.
///
/// The sheet springs up to [initialDetent], follows the finger, and settles
/// at the detent its momentum points to, or closes. The back button, Escape
/// and a tap outside close it too. It stays above the keyboard. [builder]
/// gives the body, which scrolls by itself when it is taller than the sheet:
/// give it a plain column, not a list view. [footer] stays pinned below.
///
/// A long body can build its rows lazily instead: with [ownScroll] it gets the
/// whole room under the title, and one scroll view in it with `primary: true`
/// shares its drags with the sheet. Such a sheet has no compact detent.
///
/// There is one sheet at a time: calling this while a sheet is open cross-
/// fades the open sheet to the new content and completes the first future
/// with `null`.
///
/// [barrierLabel] is what assistive technology reads for closing the sheet.
/// The material comes from [surfaceBuilder], else from the nearest
/// [FloatingSurfaceScope].
///
/// A `PopScope` in the content can veto closing, by any of these ways.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  required String barrierLabel,
  String? title,
  WidgetBuilder? footer,
  Set<SheetDetent> detents = const <SheetDetent>{SheetDetent.compact},
  SheetDetent? initialDetent,
  bool dismissible = true,
  bool ownScroll = false,
  FloatingSurfaceBuilder? surfaceBuilder,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final page = AppSheetPage(
    builder: builder,
    title: title,
    footer: footer,
    ownScroll: ownScroll,
    detents: detents,
    initialDetent:
        initialDetent ??
        detents.reduce((SheetDetent a, SheetDetent b) => a.index < b.index ? a : b),
    dismissible: dismissible,
  );

  final open = AppSheetRoute.openIn(navigator);
  if (open != null) {
    open.replacePage(page);
  } else {
    unawaited(
      navigator.push(
        AppSheetRoute(
          page: page,
          barrierLabel: barrierLabel,
          surfaceBuilder: surfaceBuilder ?? FloatingSurfaceScope.of(context),
        ),
      ),
    );
  }
  return await page.result.future as T?;
}
