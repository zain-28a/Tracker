import 'dart:io';

import 'package:disciline/data/temporary_files_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the copies of picked files go, the rest of the cache stays', () async {
    final cache = await Directory.systemTemp.createTemp('disciline_cache');
    addTearDown(() => cache.delete(recursive: true));
    for (final path in <String>[
      'file_picker/a/backup.json',
      '0f8fad5b-d9cb-469f-a165-70867728950e/photo.jpg',
      'scaled_photo.jpg',
      'note_pictures/n~1.png',
      'other.bin',
    ]) {
      await (await File('${cache.path}/$path').create(recursive: true)).writeAsString('x');
    }
    await deletePickedFilesIn(cache);
    final left = <String>{
      await for (final entry in cache.list()) entry.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
    };
    expect(left, <String>{'note_pictures', 'other.bin'});
    await deletePickedFilesIn(Directory('${cache.path}/none'));
  });
}
