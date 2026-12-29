// Pictures in an open note: put in, resized, moved, taken out.

import 'dart:io';

import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/features/notes/editor/note_page_view.dart';
import 'package:disciline/features/notes/editor/picture_area.dart';
import 'package:disciline/features/notes/images/image_source.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'page_ink_test.dart' show inkOn;
import 'support.dart';

class _Files implements NoteImageSource {
  _Files(this.files);

  final List<Uint8List> files;

  @override
  Future<List<Uint8List>> pick() async => files;
}

void main() {
  final photo = File('test/fixtures/photo.jpg').readAsBytesSync();

  for (final (language, add) in <(String, String)>[('en', 'Add pictures'), ('ar', 'إضافة صور')]) {
    testWidgets('$language: pictures from the device stand below the caret', (tester) async {
      final harness = await openHarness(tester, language);
      final before = NoteImageSource.current;
      addTearDown(() => NoteImageSource.current = before);
      NoteImageSource.current = _Files(<Uint8List>[photo, Uint8List(3)]);
      final note = await addNote(
        tester,
        harness,
        blocks: <NoteBlock>[para('a', 'one'), para('b', 'two')],
      );
      await pumpScreen(tester, harness, NotePageView(note: note, isStored: true));
      await tester.showKeyboard(fields.at(1));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(add));
      await settle(tester);
      await settle(tester);
      expect(find.byType(PictureArea), findsOneWidget);
      // The other file was none.
      expect(find.text(stringsOf(language).notesPictureFailed(1)), findsOneWidget);
      final blocks = (await storedNotes(tester, harness)).single.document.blocks;
      final image = blocks[1] as ImageBlock;
      expect((blocks[0].id, blocks[2].id), ('a', 'b'));
      expect((image.width, image.height), (24, 40));
      expect(
        await tester.runAsync(() => harness.services.noteImages.read(image.imageId)),
        isNotNull,
      );
    });
  }

  testWidgets('resize, move, delete, and take it all back', (tester) async {
    final harness = await openHarness(tester, 'en');
    await tester.runAsync(() => harness.services.noteImages.write('pic', photo));
    final note = await addNote(
      tester,
      harness,
      blocks: <NoteBlock>[
        para('a', 'one'),
        const ImageBlock('p', imageId: 'pic', width: 40, height: 24, share: 0.5),
        para('b', 'two'),
      ],
      edit: (note) => note.copyWith(inkOver: inkOn(<String, double>{'p': 58})),
    );
    await pumpScreen(
      tester,
      harness,
      NotePageView(note: note, isStored: true),
      size: const Size(400, 860),
    );
    Finder picture() => find.byType(Image);
    List<String> order() => <String>[
      for (final block
          in tester
              .widget<PictureArea>(find.byType(PictureArea, skipOffstage: false).first)
              .note
              .document
              .blocks)
        block.id,
    ];
    expect(tester.getSize(picture()), const Size(180, 108));
    await tester.tap(picture());
    await settle(tester);
    final over = tester.widget<PictureArea>(find.byType(PictureArea)).note.over;
    expect(over.strokes.single.width, 3);

    final corner = tester.getBottomRight(picture());
    final hand = await tester.startGesture(corner - const Offset(6, 6));
    for (var i = 0; i < 20; i++) {
      await hand.moveBy(const Offset(9, 5.4));
      await tester.pump();
    }
    await hand.up();
    await settle(tester);
    final wide = tester.getSize(picture());
    expect(wide.width, greaterThan(300));
    expect(wide.aspectRatio, closeTo(40 / 24, 0.01));
    expect(over.strokes.single.width, closeTo(3 * wide.width / 180, 0.01));

    await tester.tap(find.bySemanticsLabel('Move down'));
    await settle(tester);
    expect(order(), <String>['a', 'b', 'p']);
    await tester.tap(find.bySemanticsLabel('Delete'));
    await settle(tester);
    expect(find.byType(PictureArea), findsNothing);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.bySemanticsLabel('Undo'));
      await settle(tester);
    }
    expect(order(), <String>['a', 'p', 'b']);
    expect(tester.getSize(picture()), const Size(180, 108));
    expect(over.strokes.single.anchor, 'p');
    expect(over.strokes.single.width, 3);

    // Backspace below it chooses it, and once more takes it out.
    await tester.tap(lineOf('two'));
    await settle(tester);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: 'two', selection: TextSelection.collapsed(offset: 0)),
    );
    await settle(tester);
    expect(find.bySemanticsLabel('Move up'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await settle(tester);
    expect(find.byType(PictureArea), findsNothing);
  });
}
