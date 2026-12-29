// Pictures in notes: making them fit, keeping them, exporting them.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:disciline/data/notes/jpeg.dart';
import 'package:disciline/data/notes/note_image_store.dart';
import 'package:disciline/data/notes/note_image_store_io.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/features/notes/images/image_intake.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';

Future<Uint8List> png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xFF336699), ui.BlendMode.src);
  final image = await recorder.endRecording().toImage(width, height);
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final photo = File('test/fixtures/photo.jpg').readAsBytesSync();

  bool holds(Uint8List bytes, String text) => latin1.decode(bytes).contains(text);

  test('the notes of the camera go, the picture and its orientation stay', () async {
    final info = JpegInfo.read(photo)!;
    expect((info.width, info.height, info.components, info.orientation), (40, 24, 3, 6));
    expect(holds(photo, 'CameraMaker'), isTrue);
    final clean = JpegInfo.withoutNotes(photo);
    expect(holds(clean, 'CameraMaker'), isFalse);
    expect(clean.length, lessThan(photo.length));
    expect(JpegInfo.read(clean)!.orientation, 6);
    final taken = (await ImageIntake.take(photo))!;
    expect((taken.width, taken.height), (24, 40), reason: 'upright');
    expect(taken.bytes, clean);
    expect(JpegInfo.withoutNotes(clean), clean);
  });

  test('a large picture is made smaller, what is none is refused', () async {
    final taken = (await ImageIntake.take(await png(3200, 800)))!;
    expect((taken.width, taken.height), (1600, 400));
    final small = await png(300, 200);
    expect((await ImageIntake.take(small))!.bytes, small);
    expect(await ImageIntake.take(Uint8List.fromList(utf8.encode('not a picture'))), isNull);
    expect(await ImageIntake.take(Uint8List(0)), isNull);
  });

  test('files: whole or not at all, and never outside the folder', () async {
    final folder = await Directory.systemTemp.createTemp('note_images');
    addTearDown(() => folder.delete(recursive: true));
    final store = FileNoteImageStore(() async => Directory('${folder.path}/images'));
    expect(await store.read('a'), isNull);
    await store.write('a', photo);
    await store.write('b', photo);
    expect(await store.read('a'), photo);
    expect(await store.ids(), <String>{'a', 'b'});
    await expectLater(store.write('../c', photo), throwsArgumentError);
    expect(await store.read('../images/a'), isNull);
    await sweepNoteImages(store, () async => <String>{'b', 'elsewhere'});
    expect(await store.ids(), <String>{'b'});
  });

  test('an export carries the pictures of notes to another device', () async {
    final from = await DataHarness.open(), to = await DataHarness.open();
    await from.services.noteImages.write('pic', photo);
    await from.services.noteImages.write('unused', photo);
    const block = ImageBlock('p', imageId: 'pic', width: 24, height: 40, share: 0.5);
    final Note note = await from.services.notes.save(
      from.services.notes.draft().copyWith(document: NoteDocument(<NoteBlock>[block])),
    );
    final text = await from.services.backupService.exportJson();
    await to.services.backupService.importJson(text);
    expect((await to.repositories.notes.get(note.id))!.document.blocks.single, block);
    expect(await to.services.noteImages.ids(), <String>{'pic'});
    expect(await to.services.noteImages.read('pic'), photo);
    expect(ExportCodec.decode(text), await from.services.backupService.bundle());

    final broken = (jsonDecode(text) as Map<String, Object?>)
      ..['noteImages'] = <Object?>[
        <String, Object?>{'id': 'pic', 'data': '%%%'},
      ];
    expect(
      () => ExportCodec.decode(jsonEncode(broken)),
      throwsA(isA<ImportException>().having((e) => e.path, 'path', contains('noteImages[0].data'))),
    );
  });
}
