import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'picture_store.dart';

/// Creates the store for devices.
PictureStore createPictureStore() => _FilePictureStore();

/// One file per picture, `<key>~<stamp>.png`. The system may clear the folder
/// when it is short of space, which is fine.
class _FilePictureStore implements PictureStore {
  late final Future<Directory> _folder = () async {
    final cache = await getApplicationCacheDirectory();
    return Directory(p.join(cache.path, 'note_pictures')).create(recursive: true);
  }();

  static String _name(String key, String stamp) => '$key~$stamp.png';

  static String? _keyOf(String path) {
    final name = p.basename(path);
    final end = name.lastIndexOf('~');
    return end < 0 ? null : name.substring(0, end);
  }

  @override
  Future<Uint8List?> read(String key, String stamp) async {
    try {
      final file = File(p.join((await _folder).path, _name(key, stamp)));
      return await file.exists() ? await file.readAsBytes() : null;
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> write(String key, String stamp, Uint8List bytes) async {
    try {
      final folder = await _folder;
      final target = p.join(folder.path, _name(key, stamp));
      // Under another name first, so that a reader never meets half a file.
      final draft = File('$target.part');
      await draft.writeAsBytes(bytes);
      await draft.rename(target);
      await for (final other in folder.list()) {
        if (_keyOf(other.path) == key && other.path != target) await other.delete();
      }
    } on Exception {
      return;
    }
  }

  @override
  Future<void> keepOnly(Set<String> keys) async {
    try {
      await for (final file in (await _folder).list()) {
        if (!keys.contains(_keyOf(file.path))) await file.delete();
      }
    } on Exception {
      return;
    }
  }
}
