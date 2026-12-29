import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/stored_record.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_document.dart';
import '../../../ui/controls/controls.dart';
import 'note_page_view.dart';

/// An open note, to read, write and draw in. Push it with `openNote` or
/// `createNote`.
class NoteEditorScreen extends StatefulWidget {
  /// Opens the stored [note].
  const NoteEditorScreen.of(Note this.note, {super.key})
    : noteId = null,
      folderId = null,
      draws = false;

  /// Opens the stored note with the id [noteId].
  const NoteEditorScreen.byId(String this.noteId, {super.key})
    : note = null,
      folderId = null,
      draws = false;

  /// Begins a new note in [folderId]. With [draws] the pen is in hand.
  const NoteEditorScreen.fresh({super.key, this.folderId, this.draws = false})
    : note = null,
      noteId = null;

  /// The note, when the caller has it.
  final Note? note;

  /// The id of the note to look up.
  final String? noteId;

  /// The folder a new note begins in.
  final String? folderId;

  /// Whether a new note is a drawing.
  final bool draws;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final AppServices _app = AppScope.of(context);
  late final Future<Note?> _loaded = _app.repositories.notes.get(widget.noteId!);
  late final Note _fresh = _draft();

  Note _draft() {
    final draft = _app.notes.draft(folderId: widget.folderId);
    return widget.draws
        ? draft.copyWith(document: NoteDocument(<NoteBlock>[InkBlock(_app.ids.newId())]))
        : draft;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.note case final note?) return NotePageView(note: note, isStored: true);
    if (widget.noteId == null) {
      return NotePageView(note: _fresh, isStored: false, draws: widget.draws);
    }
    return FutureBuilder<Note?>(
      future: _loaded,
      builder: (context, snapshot) {
        final note = snapshot.data;
        // Local storage answers within a frame or two: no spinner, no flash.
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(backgroundColor: AppColors.black);
        }
        if (note == null || note.isDeleted) {
          return Scaffold(
            backgroundColor: AppColors.black,
            body: Center(
              child: EmptyState(
                message: context.l10n.notesGone,
                actionLabel: context.l10n.actionBack,
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }
        return NotePageView(note: note, isStored: true);
      },
    );
  }
}
