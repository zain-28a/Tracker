import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import 'entry_body.dart';
import 'entry_form.dart';
import 'sheet_flow.dart';

/// Opens the sheet that logs an entry for the tracker with [trackerId].
///
/// [day] is any instant inside the logical day the entry belongs to; when
/// `null` the entry is for the current logical day. The future completes when
/// the sheet has closed.
///
/// With [entryId] the sheet opens on that entry's own day, whatever [day]
/// says, and edits the entry at once. If the entry is gone meanwhile, the
/// sheet opens as it would without it.
///
/// Called while a sheet is open, it takes the place of that sheet's content.
/// Does nothing when the tracker no longer exists.
Future<void> showEntrySheet(
  BuildContext context, {
  required String trackerId,
  DateTime? day,
  String? entryId,
}) async {
  final services = AppScope.of(context);
  final form = await EntryForm.open(
    services,
    trackerId: trackerId,
    day: day == null ? null : services.logicalDay.dateOf(day),
    entryId: entryId,
  );
  if (form == null) return;
  if (!context.mounted) {
    form.dispose();
    return;
  }
  await openFlowPage(
    context,
    title: form.tracker.name,
    builder: (_) => PageOwner(
      onDispose: form.dispose,
      child: EntryBody(form: form),
    ),
    footer: (_) => EntryFooter(form: form),
  );
}
