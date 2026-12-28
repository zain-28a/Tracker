import 'package:flutter/widgets.dart';

/// Opens the sheet that logs an entry for the tracker with [trackerId].
///
/// [day] is any instant inside the logical day the entry belongs to; when
/// `null` the entry is for the current logical day. The future completes when
/// the sheet has closed.
Future<void> showEntrySheet(
  BuildContext context, {
  required String trackerId,
  DateTime? day,
}) async {}
