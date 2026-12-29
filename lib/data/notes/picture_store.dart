import 'dart:typed_data';

import 'picture_store_io.dart' if (dart.library.js_interop) 'picture_store_web.dart';

/// Keeps pictures of drawings between visits, so that a list of notes does not
/// have to draw them again.
///
/// Everything in it can be made again from the notes: it is never exported,
/// and losing it costs only time. A failure to read or write is therefore no
/// error, just a missing picture.
abstract interface class PictureStore {
  /// The store of this platform: files in the cache folder on devices, a
  /// database of its own in the browser. It opens on first use.
  factory PictureStore.platform() => createPictureStore();

  /// The picture kept under [key], if it is still the one named [stamp].
  Future<Uint8List?> read(String key, String stamp);

  /// Keeps [bytes] under [key] in place of what was there.
  Future<void> write(String key, String stamp, Uint8List bytes);

  /// Drops every picture whose key is not in [keys].
  Future<void> keepOnly(Set<String> keys);
}

/// A [PictureStore] that forgets everything with the app. For tests.
class MemoryPictureStore implements PictureStore {
  final Map<String, (String, Uint8List)> _pictures = <String, (String, Uint8List)>{};

  /// The keys held now.
  Iterable<String> get keys => _pictures.keys;

  @override
  Future<Uint8List?> read(String key, String stamp) async => switch (_pictures[key]) {
    (final String kept, final Uint8List bytes) when kept == stamp => bytes,
    _ => null,
  };

  @override
  Future<void> write(String key, String stamp, Uint8List bytes) async =>
      _pictures[key] = (stamp, bytes);

  @override
  Future<void> keepOnly(Set<String> keys) async =>
      _pictures.removeWhere((key, _) => !keys.contains(key));
}
