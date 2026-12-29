import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../ui/sheets/app_sheet.dart';

final Expando<Future<void>> _latest = Expando<Future<void>>('entry sheet flow');

/// Opens one page of the logging flow and completes when the **sheet** has
/// closed, not when the page is swapped for the next one.
///
/// The flow (quick add, entry, timer, "another timer is live") lives in one
/// sheet: calling this while the sheet is open cross-fades its content.
Future<void> openFlowPage(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  WidgetBuilder? footer,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  var awaited = showAppSheet<void>(
    context,
    title: title,
    builder: builder,
    footer: footer,
    barrierLabel: context.l10n.actionClose,
  );
  _latest[navigator] = awaited;
  await awaited;
  // A page that was replaced completes at once; follow what replaced it.
  for (var next = _latest[navigator]; !identical(next, awaited); next = _latest[navigator]) {
    awaited = next!;
    await awaited;
  }
}

/// Lives as long as its page is mounted, closing animation included, and
/// disposes what the body and the footer share.
class PageOwner extends StatefulWidget {
  /// Shows [child] and calls [onDispose] when the page is gone.
  const PageOwner({super.key, required this.onDispose, required this.child});

  /// Releases the shared objects.
  final VoidCallback onDispose;

  /// The body of the page.
  final Widget child;

  @override
  State<PageOwner> createState() => _PageOwnerState();
}

class _PageOwnerState extends State<PageOwner> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
