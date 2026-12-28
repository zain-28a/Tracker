import '../../domain/notes/note.dart';
import '../../domain/notes/note_folder.dart';
import '../repositories.dart';

/// The user's notes.
abstract interface class NoteRepository implements RecordRepository<Note> {
  /// Every live note, archived ones included, pinned first and then the
  /// latest edited.
  Stream<List<Note>> watchAll();

  /// One note, deleted or not; `null` when it does not exist.
  Stream<Note?> watch(String id);

  /// Changes the live notes with [ids] in one transaction: each becomes what
  /// [change] returns, and is left alone when that is `null`. Returns the
  /// changed notes as they were before.
  Future<List<Note>> updateEach(Iterable<String> ids, Note? Function(Note note) change);
}

/// The folders notes are filed in.
abstract interface class NoteFolderRepository implements RecordRepository<NoteFolder> {
  /// The live folders, in the user's order.
  Stream<List<NoteFolder>> watchAll();

  /// Sets the order, as `TrackerRepository.reorder` does.
  Future<void> reorder(List<String> orderedIds, DateTime at);
}
