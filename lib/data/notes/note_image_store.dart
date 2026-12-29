import 'dart:typed_data';

import 'note_image_store_io.dart' if (dart.library.js_interop) 'note_image_store_web.dart';

/// Keeps the pictures the user put into notes, each under the `imageId` of its
/// `ImageBlock`.
///
/// They are the user's data, unlike what a `PictureStore` holds: they are part
/// of the export, and a failure to write one is thrown. They lie apart from the
/// other records, one by one, because the database of the app holds everything
/// it has in memory.
abstract interface class NoteImageStore {
  /// The store of this platform: files in the app's own folder on devices, an
  /// IndexedDB of its own in the browser. It opens on first use.
  factory NoteImageStore.platform() => createNoteImageStore();

  /// The picture [id], or `null` when there is none.
  Future<Uint8List?> read(String id);

  /// Keeps [bytes] as the picture [id].
  Future<void> write(String id, Uint8List bytes);

  /// The ids of all pictures kept.
  Future<Set<String>> ids();

  /// Removes the pictures [ids].
  Future<void> remove(Set<String> ids);

  static final RegExp _safe = RegExp(r'^[A-Za-z0-9_-]{1,80}$');

  /// Whether [id] can name a picture. Ids also come from imported files and
  /// become the names of files.
  static bool isValidId(String id) => _safe.hasMatch(id);
}

/// Removes pictures that no note names any more. [usedIds] is asked after the
/// pictures were counted, so one that is put into a note meanwhile is safe.
Future<void> sweepNoteImages(NoteImageStore store, Future<Set<String>> Function() usedIds) async {
  final kept = await store.ids();
  if (kept.isEmpty) return;
  final unused = kept.difference(await usedIds());
  if (unused.isNotEmpty) await store.remove(unused);
}

/// A [NoteImageStore] that forgets everything with the app. For tests.
class MemoryNoteImageStore implements NoteImageStore {
  final Map<String, Uint8List> _images = <String, Uint8List>{};

  @override
  Future<Uint8List?> read(String id) async => _images[id];

  @override
  Future<void> write(String id, Uint8List bytes) async => _images[id] = bytes;

  @override
  Future<Set<String>> ids() async => _images.keys.toSet();

  @override
  Future<void> remove(Set<String> ids) async => ids.forEach(_images.remove);
}
