import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'note_image_store.dart';

/// Creates the store for devices.
NoteImageStore createNoteImageStore() => FileNoteImageStore(() async {
  final support = await getApplicationSupportDirectory();
  return Directory(p.join(support.path, 'note_images'));
});

/// One file per picture, named by its id, in a folder of the app.
class FileNoteImageStore implements NoteImageStore {
  /// Creates the store in the folder that [open] finds.
  FileNoteImageStore(this.open);

  /// Finds the folder.
  final Future<Directory> Function() open;

  late final Future<Directory> _folder = open().then((folder) => folder.create(recursive: true));

  Future<File> _file(String id) async => File(p.join((await _folder).path, id));

  @override
  Future<Uint8List?> read(String id) async {
    if (!NoteImageStore.isValidId(id)) return null;
    final file = await _file(id);
    return await file.exists() ? await file.readAsBytes() : null;
  }

  @override
  Future<void> write(String id, Uint8List bytes) async {
    if (!NoteImageStore.isValidId(id)) throw ArgumentError.value(id, 'id');
    final file = await _file(id);
    // Under another name first, so that there is never half a picture.
    final draft = File('${file.path}.part');
    await draft.writeAsBytes(bytes, flush: true);
    await draft.rename(file.path);
  }

  @override
  Future<Set<String>> ids() async => <String>{
    await for (final file in (await _folder).list())
      if (NoteImageStore.isValidId(p.basename(file.path))) p.basename(file.path),
  };

  @override
  Future<void> remove(Set<String> ids) async {
    for (final id in ids.where(NoteImageStore.isValidId)) {
      final file = await _file(id);
      if (await file.exists()) await file.delete();
    }
  }
}
