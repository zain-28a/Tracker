import 'dart:typed_data';

import 'package:idb_shim/idb_browser.dart';

import 'note_image_store.dart';

/// Creates the store for the browser.
NoteImageStore createNoteImageStore() => _IndexedDbNoteImageStore();

/// A database apart from the user's other data, read picture by picture.
class _IndexedDbNoteImageStore implements NoteImageStore {
  static const String _store = 'images';

  late final Future<Database> _database = idbFactoryBrowser.open(
    'disciline_note_images.db',
    version: 1,
    onUpgradeNeeded: (event) => event.database.createObjectStore(_store),
  );

  Future<T> _run<T>(String mode, Future<T> Function(ObjectStore store) act) async {
    final transaction = (await _database).transaction(_store, mode);
    final result = await act(transaction.objectStore(_store));
    await transaction.completed;
    return result;
  }

  @override
  Future<Uint8List?> read(String id) => _run(
    idbModeReadOnly,
    (store) async => switch (await store.getObject(id)) {
      final Uint8List bytes => bytes,
      final List<Object?> bytes => Uint8List.fromList(bytes.cast<int>()),
      _ => null,
    },
  );

  @override
  Future<void> write(String id, Uint8List bytes) =>
      _run(idbModeReadWrite, (store) async => await store.put(bytes, id));

  @override
  Future<Set<String>> ids() => _run(
    idbModeReadOnly,
    (store) async => <String>{for (final key in await store.getAllKeys()) key.toString()},
  );

  @override
  Future<void> remove(Set<String> ids) => _run(idbModeReadWrite, (store) async {
    for (final id in ids) {
      await store.delete(id);
    }
  });
}
