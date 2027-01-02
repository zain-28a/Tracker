import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../domain/models/models.dart';
import '../../ui/controls/controls.dart';
import 'entry_form.dart';
import 'entry_text.dart';

/// Deletes [entry] and offers to undo it.
Future<void> deleteEntry(BuildContext context, EntryForm form, Entry entry) async {
  final toasts = UndoToastHost.of(context);
  final l10n = EntryText.of(context).l10n;
  final undo = await form.delete(entry);
  toasts.show(
    UndoToastData(
      message: l10n.entryDeleted,
      undoLabel: l10n.actionUndo,
      onUndo: () => unawaited(undo.undo()),
    ),
  );
}

/// The day's entries, the last logged first. Tap one to edit it, swipe it
/// away to delete it.
class EntryList extends StatelessWidget {
  /// Lists the entries of [form].
  const EntryList({super.key, required this.form});

  /// The sheet's state.
  final EntryForm form;

  @override
  Widget build(BuildContext context) {
    final text = EntryText.of(context);
    return GroupedList(
      header: text.l10n.entryListTitle,
      children: <Widget>[
        for (final entry in form.logs)
          SwipeActionRow(
            key: ValueKey<String>(entry.id),
            endAction: SwipeAction(
              icon: (color) => Icon(Icons.delete_outline_rounded, color: color, size: 22),
              label: text.l10n.actionDelete,
              removesRow: true,
              onTriggered: () => unawaited(deleteEntry(context, form, entry)),
            ),
            child: _row(context, text, entry),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, EntryText text, Entry entry) {
    final tracker = form.tracker;
    String? write(FieldDefinition field) {
      final value = entry.values[field.id];
      if (value == null || value.type != field.type) return null;
      final phrase = text.value(field, value);
      return phrase.isEmpty ? null : phrase;
    }

    final primary = tracker.primaryField;
    final value = primary == null ? null : entry.values[primary.id];
    final title = value is TimeRangeValue
        ? text.duration(value.duration)
        : (primary == null ? null : write(primary));
    final details = <String>[
      if (entry.filled != null) text.l10n.autoFillEntry,
      if (value is TimeRangeValue) write(primary!)!,
      for (final field in tracker.fields)
        if (field.id != tracker.primaryFieldId) ?write(field),
    ];
    // An entry logged later for this day has no time of its own to show.
    final onDay = AppScope.of(context).logicalDay.dateOf(entry.loggedAt.toLocal()) == entry.day;
    return GroupedRow(
      leading: ColorDot(color: Color(tracker.color)),
      title: title ?? details.firstOrNull ?? text.time(entry.loggedAt),
      subtitle: details.isEmpty ? null : details.join(' · '),
      value: onDay && entry.filled == null && value is! TimeRangeValue
          ? text.time(entry.loggedAt)
          : null,
      showChevron: true,
      semanticLabel: text.l10n.entryEditRow(<String>[?title, ...details].join(', ')),
      onPressed: () => form.edit(entry),
    );
  }
}
