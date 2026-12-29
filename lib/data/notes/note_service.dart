import '../../core/time/clock.dart';
import '../../domain/ids.dart';
import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/notes/note.dart';
import '../../domain/notes/note_block.dart';
import '../../domain/notes/note_document.dart';
import '../../domain/notes/note_filter.dart';
import '../agenda/serial_queue.dart';
import '../services/service_context.dart';
import '../services/undo_token.dart';
import 'note_repository.dart';

/// The use cases on notes. Screens write through this, so that dates are
/// stamped and the parts of a note that a change is not about stay as they
/// are, even while an editor holds an older copy.
///
/// The changes that take several ids act on all of them as one step and can
/// be undone as one. Undoing puts back only what the change touched.
class NoteService {
  /// Creates the service.
  NoteService({required this._repository, required this._clock, required this._ids});

  final NoteRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  late final SerialQueue _queue = SerialQueue.of(_repository);

  DateTime get _now => _clock.now().toUtc();

  /// The notes that [filter] lets through, in list order.
  Stream<List<Note>> watch([NoteFilter filter = const NoteFilter()]) =>
      _repository.watchAll().map(filter.apply);

  /// The tags on notes that are not archived, the most used first.
  Stream<List<TagCount>> watchTags() => watch().map(TagCount.of);

  /// The deleted notes, most recently deleted first.
  Stream<List<Note>> watchDeleted() => _repository.watchDeleted();

  /// A new note with one empty paragraph, not stored yet. It is stored by
  /// the first [saveContent] or [save] that finds something in it, so an
  /// editor opened and closed leaves nothing behind.
  Note draft({
    String? folderId,
    Iterable<String> tags = const <String>[],
    Iterable<NoteLink> links = const <NoteLink>[],
  }) {
    final now = _now;
    return Note(
      id: _ids.newId(),
      document: NoteDocument(<NoteBlock>[TextBlock(_ids.newId())]),
      folderId: folderId,
      tags: tags,
      links: links,
      createdAt: now,
      updatedAt: now,
      editedAt: now,
    );
  }

  /// Stores the title, body, ink and paper of [note], and nothing else of it when it
  /// is already stored: this is what the editor's autosave calls. A blank new
  /// note is not stored, and neither is content that has not changed.
  ///
  /// Returns the note as stored, or [note] when nothing was. Throws
  /// [RecordNotFoundException] when it has been deleted.
  Future<Note> saveContent(Note note) => _save(
    note,
    (stored) => stored.copyWith(
      title: note.title,
      document: note.document,
      page: note.page,
      inkOver: note.inkOver,
    ),
  );

  /// Stores all of [note]: title, body, folder, tags, links, colour, pin and
  /// archive. Otherwise as [saveContent].
  Future<Note> save(Note note) =>
      _save(note, (stored) => note.copyWith(createdAt: stored.createdAt, deletedAt: null));

  Future<Note> _save(Note note, Note Function(Note stored) merge) => _queue.run(() async {
    final now = _now;
    final stored = await _repository.get(note.id);
    if (stored == null) {
      if (note.isBlank) return note;
      final created = note.copyWith(updatedAt: now, editedAt: now);
      await _repository.save(created);
      return created;
    }
    if (stored.isDeleted) throw RecordNotFoundException('note', note.id);
    final merged = merge(stored).copyWith(updatedAt: stored.updatedAt, editedAt: stored.editedAt);
    if (merged == stored) return stored;
    final contentChanged =
        merged.title != stored.title ||
        merged.document != stored.document ||
        !sameJson(merged.inkOver, stored.inkOver);
    final saved = merged.copyWith(updatedAt: now, editedAt: contentChanged ? now : null);
    await _repository.save(saved);
    return saved;
  });

  /// Keeps the notes at the top of their lists, or no longer.
  Future<UndoToken> setPinned(Iterable<String> ids, {required bool pinned}) => _change(
    ids,
    (note) => note.copyWith(isPinned: pinned),
    (note, before) => note.copyWith(isPinned: before.isPinned),
  );

  /// Archives the notes, or takes them out of the archive.
  Future<UndoToken> setArchived(Iterable<String> ids, {required bool archived}) {
    final now = _now;
    return _change(
      ids,
      (note) =>
          note.isArchived == archived ? note : note.copyWith(archivedAt: archived ? now : null),
      (note, before) => note.copyWith(archivedAt: before.archivedAt),
    );
  }

  /// Files the notes in the folder [folderId], or in none.
  Future<UndoToken> moveToFolder(Iterable<String> ids, String? folderId) => _change(
    ids,
    (note) => note.copyWith(folderId: folderId),
    (note, before) => note.copyWith(folderId: before.folderId),
  );

  /// Gives the notes a [color], or none.
  Future<UndoToken> setColor(Iterable<String> ids, int? color) => _change(
    ids,
    (note) => note.copyWith(color: color),
    (note, before) => note.copyWith(color: before.color),
  );

  /// Adds and removes tags on the notes.
  Future<UndoToken> changeTags(
    Iterable<String> ids, {
    Iterable<String> add = const <String>[],
    Iterable<String> remove = const <String>[],
  }) => _change(
    ids,
    (note) => note.copyWith(
      tags: <String>[
        for (final tag in note.tags)
          if (!remove.any((other) => NoteTags.same(tag, other))) tag,
        ...add,
      ],
    ),
    (note, before) => note.copyWith(tags: before.tags),
  );

  /// Adds and removes links on the notes.
  Future<UndoToken> changeLinks(
    Iterable<String> ids, {
    Iterable<NoteLink> add = const <NoteLink>[],
    Iterable<NoteLink> remove = const <NoteLink>[],
  }) {
    final gone = remove.toSet();
    return _change(
      ids,
      (note) => note.copyWith(
        links: <NoteLink>[
          for (final link in note.links)
            if (!gone.contains(link)) link,
          ...add,
        ],
      ),
      (note, before) => note.copyWith(links: before.links),
    );
  }

  /// Deletes the notes. They stay in "recently deleted" for 30 days.
  Future<UndoToken> delete(Iterable<String> ids) => _queue.run(() async {
    final live = <String>[
      for (final id in ids.toSet())
        if (await _repository.get(id) case final note? when !note.isDeleted) id,
    ];
    await _repository.softDelete(live, _now);
    return UndoToken(() => restore(live));
  });

  /// Brings deleted notes back.
  Future<void> restore(Iterable<String> ids) => _queue.run(() => _repository.restore(ids, _now));

  /// Removes for good the notes deleted before [cutoff].
  Future<void> purgeDeletedBefore(DateTime cutoff) =>
      _queue.run(() => _repository.purgeDeletedBefore(cutoff));

  /// The keys of the pictures any note names, deleted notes included. A
  /// stored picture outside this set can go. Clean up when the app starts,
  /// not while an editor may hold a picture its note has not saved yet.
  Future<Set<String>> usedImageIds() => _queue.run(
    () async => <String>{
      for (final note in await _repository.all(includeDeleted: true)) ...note.document.imageIds,
    },
  );

  /// Applies [change] to the notes with [ids]. Undoing applies [revert] to
  /// each, with the note as it was, so that later edits to it survive.
  Future<UndoToken> _change(
    Iterable<String> ids,
    Note Function(Note note) change,
    Note Function(Note note, Note before) revert,
  ) => _queue.run(() async {
    final now = _now;
    final before = await _repository.updateEach(ids, (note) {
      final next = change(note);
      return next == note ? null : next.copyWith(updatedAt: now);
    });
    return UndoToken(
      () => _queue.run(() async {
        final originals = <String, Note>{for (final note in before) note.id: note};
        final at = _now;
        await _repository.updateEach(
          originals.keys,
          (note) => revert(note, originals[note.id]!).copyWith(updatedAt: at),
        );
      }),
    );
  });
}
