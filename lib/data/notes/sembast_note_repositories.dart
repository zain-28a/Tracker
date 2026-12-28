import 'package:sembast/sembast.dart';

import '../../domain/notes/note.dart';
import '../../domain/notes/note_folder.dart';
import '../sembast/sembast_records.dart';
import 'note_repository.dart';

/// [NoteRepository] on sembast, in the store `notes` of the app's database.
class SembastNoteRepository extends SembastRecords<Note> implements NoteRepository {
  /// Uses the open [database].
  SembastNoteRepository(Database database) : super(database, 'notes', Note.fromJson);

  @override
  Stream<List<Note>> watchAll() => watchWhere(SembastRecords.live, sort: Note.compare);

  @override
  Stream<Note?> watch(String id) => store.record(id).onSnapshot(db).map((snapshot) {
    if (snapshot == null) return null;
    try {
      return Note.fromJson(snapshot.value, 'notes.$id');
    } on FormatException {
      return null;
    }
  });

  @override
  Future<List<Note>> updateEach(Iterable<String> ids, Note? Function(Note note) change) =>
      db.transaction((txn) async {
        final before = <Note>[];
        final snapshots = await store.records(ids.toSet()).getSnapshots(txn);
        for (final note in decodeAll(snapshots.nonNulls)) {
          final next = note.deletedAt == null ? change(note) : null;
          if (next == null) continue;
          await store.record(note.id).put(txn, next.toJson());
          before.add(note);
        }
        return before;
      });
}

/// [NoteFolderRepository] on sembast, in the store `noteFolders`.
class SembastNoteFolderRepository extends SembastRecords<NoteFolder>
    implements NoteFolderRepository {
  /// Uses the open [database].
  SembastNoteFolderRepository(Database database)
    : super(database, 'noteFolders', NoteFolder.fromJson);

  @override
  Stream<List<NoteFolder>> watchAll() => watchWhere(SembastRecords.live, sort: NoteFolder.compare);

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) => applyOrder(orderedIds, at);
}
