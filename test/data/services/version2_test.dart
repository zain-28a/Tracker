// What the app of stage 2 left behind still opens: its database file, and its
// export, both with notes that hold every kind of block it knew.

import 'dart:convert';
import 'dart:io';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/features/notes/logic/note_editor_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_io.dart';

import '../../support/data_harness.dart';
import '../../support/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String, Object?> source;
  late String text;

  setUp(() async {
    text = await File('test/fixtures/version2.json').readAsString();
    source = jsonDecode(text) as Map<String, Object?>;
  });

  /// Every note as it was written, to the letter.
  void expectSame(List<Note> notes) {
    final written = <Object?, Object?>{
      for (final note in source['notes']! as List<Object?>)
        (note! as Map<String, Object?>)['id']: note,
    };
    expect(notes, hasLength(written.length));
    for (final note in notes) {
      expect(jsonDecode(jsonEncode(note.toJson())), written[note.id]);
    }
  }

  test('a database of version 2 opens as it is, and is not changed by looking', () async {
    final folder = await Directory.systemTemp.createTemp('version2');
    addTearDown(() => folder.delete(recursive: true));
    final file = await File('test/fixtures/version2.db').copy('${folder.path}/disciline.db');
    final repositories = SembastRepositories(await databaseFactoryIo.openDatabase(file.path));
    final notes = await repositories.notes.all();
    expectSame(notes);

    final app = testServices(
      clock: FixedClock(DateTime.utc(2026, 12, 29, 12)),
      repositories: repositories,
    );
    for (final note in notes) {
      final open = NoteEditorController(app, note, isStored: true);
      await open.close();
      open.dispose();
    }
    expectSame(await repositories.notes.all());

    // An edit changes that line and nothing else.
    final note = notes.firstWhere((note) => note.title.isNotEmpty);
    final open = NoteEditorController(app, note, isStored: true)
      ..focus('t2')
      ..typed('t2', 'Reviewed');
    await open.close();
    open.dispose();
    final edited = (await repositories.notes.get(note.id))!;
    expect((edited.document.block('t2')! as TextBlock).text.text, 'Reviewed');
    expect(edited.document.without('t2'), note.document.without('t2'));
    expect(edited.page, note.page);
    await repositories.close();
  });

  test('an export of version 2 imports whole', () async {
    final h = await DataHarness.open();
    expect(source['schemaVersion'], 2);
    await h.services.backupService.importJson(text);
    expectSame(await h.repositories.notes.all());
    expect((await h.repositories.noteFolders.all()).single.name, 'الجامعة');
    await h.repositories.close();
  });
}
