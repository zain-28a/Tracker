import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/notes/note_service.dart';
import '../../../data/services/undo_token.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_folder.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/entry_text.dart';
import 'note_text.dart';

/// What rows, tiles, menus and the editor do to notes, each with the toast
/// that takes it back. One or many notes at a time, one step to undo.
///
/// It keeps the [context] of a screen, which outlives the sheets opened from
/// it.
class NoteActions {
  /// Creates the actions for the screen at [context].
  const NoteActions(this.context);

  /// The screen.
  final BuildContext context;

  NoteService get _service => AppScope.of(context).notes;

  static List<String> _ids(Iterable<Note> notes) => <String>[for (final note in notes) note.id];

  /// Keeps [notes] at the top, or no longer.
  Future<void> pin(List<Note> notes, {required bool pinned}) => _run(
    notes,
    () => _service.setPinned(_ids(notes), pinned: pinned),
    (l10n, count, name) =>
        pinned ? l10n.notesPinnedToast(count, name) : l10n.notesUnpinnedToast(count, name),
  );

  /// Puts [notes] away, or takes them out again.
  Future<void> archive(List<Note> notes, {required bool archived}) => _run(
    notes,
    () => _service.setArchived(_ids(notes), archived: archived),
    (l10n, count, name) =>
        archived ? l10n.notesArchivedToast(count, name) : l10n.notesUnarchivedToast(count, name),
  );

  /// Files [notes] in [folder], or in none.
  Future<void> moveTo(List<Note> notes, NoteFolder? folder) => _run(
    notes,
    () => _service.moveToFolder(_ids(notes), folder?.id),
    (l10n, count, name) => folder == null
        ? l10n.notesMovedOutToast(count, name)
        : l10n.notesMovedToast(count, name, EntryText.isolate(folder.name)),
  );

  /// Gives [notes] a colour, or none.
  Future<void> color(List<Note> notes, int? color) => _run(
    notes,
    () => _service.setColor(_ids(notes), color),
    (l10n, count, name) => l10n.notesColoredToast(count, name),
  );

  /// Adds and removes tags.
  Future<void> tag(
    List<Note> notes, {
    Iterable<String> add = const <String>[],
    Iterable<String> remove = const <String>[],
  }) => _run(
    notes,
    () => _service.changeTags(_ids(notes), add: add, remove: remove),
    (l10n, count, name) => l10n.notesTaggedToast(count, name),
  );

  /// Links [note] to something, or takes a link away.
  Future<void> link(
    Note note, {
    Iterable<NoteLink> add = const <NoteLink>[],
    Iterable<NoteLink> remove = const <NoteLink>[],
  }) => _run(
    <Note>[note],
    () => _service.changeLinks(<String>[note.id], add: add, remove: remove),
    (l10n, count, name) =>
        add.isEmpty ? l10n.notesUnlinkedToast(name) : l10n.notesLinkedToast(name),
  );

  /// Deletes [notes].
  Future<void> delete(List<Note> notes) => _run(
    notes,
    () => _service.delete(_ids(notes)),
    (l10n, count, name) => l10n.notesDeletedToast(count, name),
  );

  /// Brings [note] back from the deleted ones.
  Future<void> restore(Note note) async {
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n, service = _service;
    final name = EntryText.isolate(NoteText.of(context).heading(note));
    AppScope.of(context).feedback.play(FeedbackToken.success);
    await service.restore(<String>[note.id]);
    toasts.show(
      UndoToastData(
        message: l10n.notesRestoredToast(name),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(service.delete(<String>[note.id])),
      ),
    );
  }

  Future<void> _run(
    List<Note> notes,
    Future<UndoToken> Function() action,
    String Function(AppLocalizations l10n, int count, String name) message,
  ) async {
    if (notes.isEmpty) return;
    // Looked up first: the screen may be gone afterwards.
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final name = EntryText.isolate(NoteText.of(context).heading(notes.first));
    final undo = await action();
    toasts.show(
      UndoToastData(
        message: message(l10n, notes.length, name),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(undo.undo()),
      ),
    );
  }
}
