import 'package:flutter/widgets.dart';

/// The notes. **Plug in here**: fill in the parts that exist, for example
/// `const NotesSlot(library: _buildNotes, today: _buildQuickNote, create: _createNote)`,
/// with top-level functions.
const NotesSlot notesSlot = NotesSlot();

/// What the notes add to the app.
@immutable
class NotesSlot {
  /// Creates the slot; a part left out is not shown.
  const NotesSlot({this.library, this.today, this.create});

  /// Builds the Notes part of the Library: a scroll view padded with
  /// `ShellMetrics.scrollPadding`, whose first child is a `LibraryTabs`.
  final WidgetBuilder? library;

  /// Builds the quick note, the last section of Today: one tile, as wide as
  /// it is given.
  final WidgetBuilder? today;

  /// Begins a new note, from the add sheet. The sheet has closed by then and
  /// `context` is that of the shell.
  final void Function(BuildContext context)? create;
}
