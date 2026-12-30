import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Deletes the copies of picked files in the cache of the app.
Future<void> deletePickedFiles() async {
  // Elsewhere the folder is not the app's own.
  if (!Platform.isAndroid && !Platform.isIOS) return;
  try {
    await deletePickedFilesIn(await getTemporaryDirectory());
  } on Exception {
    return;
  }
}

/// `file_picker` has folders of its own. `image_picker` makes one for each picture,
/// named by a UUID, and puts the smaller copy beside them.
final RegExp _picked = RegExp(
  r'^(file_picker|file_picker_save|scaled_.*|image_picker.*|'
  r'[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})$',
);

/// Deletes them in [cache].
Future<void> deletePickedFilesIn(Directory cache) async {
  if (!await cache.exists()) return;
  await for (final entry in cache.list(followLinks: false)) {
    if (!_picked.hasMatch(p.basename(entry.path))) continue;
    try {
      await entry.delete(recursive: true);
    } on FileSystemException {
      continue;
    }
  }
}
