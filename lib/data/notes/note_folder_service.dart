import '../../core/time/clock.dart';
import '../../domain/ids.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/notes/note_folder.dart';
import '../agenda/serial_queue.dart';
import '../services/service_context.dart';
import '../services/undo_token.dart';
import 'note_repository.dart';

/// The use cases on note folders.
class NoteFolderService {
  /// Creates the service.
  NoteFolderService({required this._repository, required this._clock, required this._ids});

  final NoteFolderRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  late final SerialQueue _queue = SerialQueue.of(_repository);

  DateTime get _now => _clock.now().toUtc();

  /// The folders, in the user's order.
  Stream<List<NoteFolder>> watchAll() => _repository.watchAll();

  /// Creates a folder named [name] at the end of the list.
  Future<NoteFolder> create(String name) => _queue.run(() async {
    final now = _now;
    final others = await _repository.all();
    final last = others.fold<int>(-1, (max, f) => f.sortOrder > max ? f.sortOrder : max);
    final folder = NoteFolder(
      id: _ids.newId(),
      name: name.trim(),
      sortOrder: last + 1,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.save(folder);
    return folder;
  });

  /// Renames the folder [id].
  Future<void> rename(String id, String name) => _queue.run(() async {
    final folder = await _repository.get(id);
    if (folder == null || folder.isDeleted) throw RecordNotFoundException('note folder', id);
    await _repository.save(folder.copyWith(name: name.trim(), updatedAt: _now));
  });

  /// Sets the order of the folders.
  Future<void> reorder(List<String> orderedIds) =>
      _queue.run(() => _repository.reorder(orderedIds, _now));

  /// Deletes the folder [id] and keeps its notes: they count as being in no
  /// folder, and are back in it if this is undone.
  Future<UndoToken> delete(String id) => _queue.run(() async {
    await _repository.softDelete(<String>[id], _now);
    return UndoToken(() => restore(id));
  });

  /// Brings the deleted folder [id] back.
  Future<void> restore(String id) => _queue.run(() => _repository.restore(<String>[id], _now));

  /// Removes for good what was deleted before [cutoff].
  Future<void> purgeDeletedBefore(DateTime cutoff) =>
      _queue.run(() => _repository.purgeDeletedBefore(cutoff));
}
