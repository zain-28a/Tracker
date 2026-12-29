import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../domain/agenda/series_editor.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';

/// Asks how far a change of something repeating goes, when [scopes] offers
/// more than one answer; with one, it answers itself. Completes with `null`
/// when the user closes the question, and then nothing should happen.
Future<EditScope?> showScopeSheet(
  BuildContext context, {
  required List<EditScope> scopes,
  String? title,
}) async {
  if (scopes.length == 1) return scopes.single;
  UndoToastHost.maybeOf(context)?.dismiss();
  final l10n = context.l10n;
  return showAppSheet<EditScope>(
    context,
    title: title ?? l10n.planningScopeTitle,
    barrierLabel: l10n.actionClose,
    builder: (context) => GroupedList(
      children: <Widget>[
        for (final scope in scopes)
          GroupedRow(
            title: switch (scope) {
              EditScope.thisOne => l10n.planningScopeOne,
              EditScope.thisAndFollowing => l10n.planningScopeFollowing,
              EditScope.all => l10n.planningScopeAll,
            },
            onPressed: () => AppSheetController.of(context).close(scope),
          ),
      ],
    ),
  );
}
