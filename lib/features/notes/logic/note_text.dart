import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/l10n/l10n.dart';
import '../../../core/time/logical_day.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../planning/planning_text.dart';

/// Writes about notes in the current language.
class NoteText {
  /// The writer for [context], as things stand now.
  NoteText.of(BuildContext context)
    : l10n = context.l10n,
      planning = PlanningText.of(context),
      _locale = Localizations.localeOf(context).languageCode;

  /// The strings.
  final AppLocalizations l10n;

  /// Days and times.
  final PlanningText planning;

  final String _locale;

  /// What a note is called: its title or first line, or what it is.
  String heading(Note note) {
    final heading = note.heading;
    if (heading.isNotEmpty) return heading;
    return note.document.blocks.any((block) => block is InkBlock)
        ? l10n.notesUntitledDrawing
        : l10n.notesUntitled;
  }

  /// When something happened, short: the time today, else "Yesterday" or
  /// "28 December", with the year when it is not this one.
  String when(DateTime instant) {
    final local = instant.toLocal(), now = planning.now;
    final date = LogicalDate(local.year, local.month, local.day);
    final today = LogicalDate(now.year, now.month, now.day);
    return switch (today.differenceInDays(date)) {
      0 => planning.timeOf(local),
      1 => l10n.planningYesterday,
      _ =>
        '${local.day} ${DateFormat.MMMM(_locale).format(local)}'
            '${local.year == now.year ? '' : ' ${local.year}'}',
    };
  }
}
