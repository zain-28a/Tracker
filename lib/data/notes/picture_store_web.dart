import 'dart:typed_data';

import 'package:sembast/blob.dart';
import 'package:sembast_web/sembast_web.dart';

import 'picture_store.dart';

/// Creates the store for the browser.
PictureStore createPictureStore() => _IndexedDbPictureStore();

/// A database apart from the user's data, so that opening the app never waits
/// for pictures.
class _IndexedDbPictureStore implements PictureStore {
  late final Future<Database> _database = databaseFactoryWeb.openDatabase(
    'disciline_note_pictures.db',
  );
  final StoreRef<String, Map<String, Object?>> _store = stringMapStoreFactory.store('pictures');

  @override
  Future<Uint8List?> read(String key, String stamp) async {
    try {
      final kept = await _store.record(key).get(await _database);
      final bytes = kept?['bytes'];
      return kept?['stamp'] == stamp && bytes is Blob ? bytes.bytes : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String key, String stamp, Uint8List bytes) async {
    try {
      await _store.record(key).put(await _database, <String, Object?>{
        'stamp': stamp,
        'bytes': Blob(bytes),
      });
    } on Object {
      return;
    }
  }

  @override
  Future<void> keepOnly(Set<String> keys) async {
    try {
      final database = await _database;
      final gone = (await _store.findKeys(database)).where((key) => !keys.contains(key));
      await _store.records(gone).delete(database);
    } on Object {
      return;
    }
  }
}
