import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../domain/notes/note.dart';
import '../notes/library/notes_section.dart';
import '../notes/linked_notes.dart';
import '../notes/open_note.dart';
import '../notes/today/quick_note_tile.dart';

/// The notes.
const NotesSlot notesSlot = NotesSlot(
  library: _buildNotes,
  today: _buildQuickNote,
  create: _createNote,
  draw: _createDrawing,
  linked: _buildLinkedNotes,
);

Widget _buildNotes(BuildContext context) => const NotesSection();

Widget _buildQuickNote(BuildContext context) => const QuickNoteTile();

Widget _buildLinkedNotes(BuildContext context, NoteLink link) => LinkedNotes(link: link);

void _createNote(BuildContext context) => unawaited(createNote(context));

void _createDrawing(BuildContext context) => unawaited(createNote(context, draws: true));

/// What the notes add to the app.
@immutable
class NotesSlot {
  /// Creates the slot; a part left out is not shown.
  const NotesSlot({this.library, this.today, this.create, this.draw, this.linked});

  /// Builds the Notes part of the Library: a scroll view padded with
  /// `ShellMetrics.scrollPadding`, whose first child is a `LibraryTitle`.
  final WidgetBuilder? library;

  /// Builds the quick note, the last section of Today: one tile, as wide as
  /// it is given.
  final WidgetBuilder? today;

  /// Begins a new note, from the add sheet. The sheet has closed by then and
  /// `context` is that of the shell.
  final void Function(BuildContext context)? create;

  /// Begins a new note with the pen in hand, as [create] does.
  final void Function(BuildContext context)? draw;

  /// Lists the notes linked to a task or a tracker, on its page. It is empty
  /// while there are none.
  final Widget Function(BuildContext context, NoteLink link)? linked;
}
