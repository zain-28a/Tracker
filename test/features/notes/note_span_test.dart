// Selections that reach over the lines of a note: by mouse, by keyboard and by
// touch, and what is done with them.

import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_lines.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/features/notes/editor/line_field.dart';
import 'package:disciline/features/notes/editor/note_page_view.dart';
import 'package:disciline/features/notes/logic/line_controller.dart';
import 'package:disciline/features/notes/logic/note_editor_controller.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  late NoteEditorController note;
  String clipboard = '';

  setUp(() {
    clipboard = '';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map<Object?, Object?>)['text']! as String;
        }
        if (call.method == 'Clipboard.getData') return <String, Object?>{'text': clipboard};
        if (call.method == 'Clipboard.hasStrings') return <String, Object?>{'value': true};
        return null;
      },
    );
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );

  final blocks = <NoteBlock>[
    para('a', 'first line'),
    TextBlock(
      'b',
      text: StyledText('سطر عربي طويل', const <TextMark>[TextMark(TextMarkType.bold, 0, 3)]),
    ),
    ChecklistBlock('l', <ChecklistItem>[
      ChecklistItem('x', text: StyledText('milk'), isDone: true),
      ChecklistItem('y', text: StyledText('tea')),
    ]),
    para('c', 'last line'),
  ];

  Future<void> open(WidgetTester tester, [List<NoteBlock>? body, String language = 'en']) async {
    final harness = await openHarness(tester, language);
    final stored = await addNote(tester, harness, title: 'Title', blocks: body ?? blocks);
    await pumpScreen(tester, harness, NotePageView(note: stored, isStored: true));
    note = tester.widget<NoteLineField>(find.byType(NoteLineField).first).note;
  }

  /// Where the caret stands at [offset] in the line [id], on the screen.
  Offset at(String id, int offset) {
    final render = note.line(id).render!;
    return render.localToGlobal(
      render.getLocalRectForCaret(TextPosition(offset: offset + 1)).center,
    );
  }

  String words() => note.document.plainText;

  Future<void> drag(
    WidgetTester tester,
    Offset from,
    Offset to, {
    PointerDeviceKind kind = PointerDeviceKind.mouse,
  }) async {
    final hand = await tester.startGesture(from, kind: kind);
    await tester.pump(const Duration(milliseconds: 20));
    for (var i = 1; i <= 8; i++) {
      await hand.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await hand.up();
    await settle(tester);
  }

  /// What a keyboard sends for a letter at the caret.
  Future<void> press(WidgetTester tester, String letter) async {
    final line = note.line(note.currentLine!);
    final caret = line.controller.selection.extentOffset, text = line.controller.text;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: text.substring(0, caret) + letter + text.substring(caret),
        selection: TextSelection.collapsed(offset: caret + letter.length),
      ),
    );
    await settle(tester);
  }

  testWidgets('the mouse draws over lines, and Delete takes them out at once', (tester) async {
    await open(tester);
    await drag(tester, at('a', 6), at('y', 2));
    expect(note.spanEnds, ((line: 'a', offset: 6), (line: 'y', offset: 2)));
    expect(note.spanIn('b'), (0, 13));
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await settle(tester);
    expect(words(), 'first a\nlast line');
    expect(note.span.value, isNull);
    expect((note.currentLine, note.line('a').controller.caret), ('a', 6));
    note.undo();
    await settle(tester);
    expect(words(), 'first line\nسطر عربي طويل\nmilk\ntea\nlast line');
  });

  testWidgets('typing replaces the selection, also upward and with an Arabic end', (tester) async {
    await open(tester);
    await drag(tester, at('b', 4), at('a', 6));
    expect(note.span.value!.base.line, 'b');
    await press(tester, 'X');
    expect(words(), startsWith('first Xعربي طويل\nmilk'));
    expect(note.line('a').controller.caret, 7);
    await press(tester, 'y');
    expect(words(), startsWith('first Xyعربي طويل\nmilk'));
  });

  testWidgets('styles go on all of it and off again', (tester) async {
    await open(tester);
    await drag(tester, at('a', 6), at('y', 2));
    await tester.tap(find.bySemanticsLabel('Bold'));
    await settle(tester);
    expect(note.activeMarks, contains(TextMarkType.bold));
    expect((note.document.blocks.first as TextBlock).text.marks, const <TextMark>[
      TextMark(TextMarkType.bold, 6, 10),
    ]);
    await tester.tap(find.bySemanticsLabel('Checklist'));
    await settle(tester);
    expect(note.document.blocks, hasLength(2), reason: 'one list, and the last line');
    expect(note.span.value, isNotNull, reason: 'it can be styled further');
    await tester.tap(find.bySemanticsLabel('Checklist'));
    await tester.tap(find.bySemanticsLabel('Bold'));
    await settle(tester);
    expect(note.document.blocks.whereType<TextBlock>(), hasLength(5));
    for (final block in note.document.blocks.cast<TextBlock>()) {
      expect(block.text.marks, isEmpty);
    }
    for (var i = 0; i < 4; i++) {
      note.undo();
    }
    await settle(tester);
    expect(note.document, noteOf(blocks));
  });

  testWidgets('cut and paste keep the styles, and plain text comes in as lines', (tester) async {
    await open(tester);
    await drag(tester, at('b', 0), at('x', 4));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(tester);
    expect(clipboard, 'سطر عربي طويل\nmilk');
    expect(words(), 'first line\ntea\nlast line');
    note.focus('c');
    await settle(tester);
    // As a browser or the system's bar pastes: into the field.
    await press(tester, clipboard);
    expect(words(), 'first line\ntea\nlast lineسطر عربي طويل\nmilk');
    final rows = NoteLines.of(note.document).rows.cast<NoteTextLine>();
    expect(rows[3].text.marks, const <TextMark>[TextMark(TextMarkType.bold, 9, 12)]);
    expect((rows[4].kind, rows[4].isDone), (LineKind.check, true));
    note.undo();
    await settle(tester);
    expect(words(), 'first line\ntea\nlast line');
    note
      ..select((line: 'a', offset: 0), (line: 'c', offset: 9))
      ..pasteText('one\r\ntwo');
    await settle(tester);
    expect(words(), 'one\ntwo');
  });

  testWidgets('Shift with the arrows goes on into the next line, Ctrl+A takes all', (tester) async {
    await open(tester);
    note.focus('a', 6);
    await settle(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(note.span.value!.extent.line, 'b');
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    // Left to right: one letter on.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await settle(tester);
    expect(note.spanEnds, ((line: 'a', offset: 6), (line: 'y', offset: 1)));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await settle(tester);
    expect(note.span.value, isNull);
    expect((note.currentLine, note.line('y').controller.caret), ('y', 1));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    expect(note.spanEnds, ((line: 'a', offset: 0), (line: 'c', offset: 9)));
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await settle(tester);
    expect(words(), '');
    expect(note.title, 'Title');
  });

  for (final language in <String>['en', 'ar']) {
    testWidgets('$language: a finger draws a handle on into other lines', (tester) async {
      await open(tester, null, language);
      await tester.longPressAt(at('a', 8));
      await settle(tester);
      expect(note.line('a').controller.range, (6, 10));
      // The handle of the field itself, below the end of its selection.
      final render = note.line('a').render!;
      final end = render.localToGlobal(
        render.getLocalRectForCaret(const TextPosition(offset: 11)).bottomCenter,
      );
      await drag(tester, end + const Offset(6, 10), at('b', 4), kind: PointerDeviceKind.touch);
      expect(note.spanEnds, ((line: 'a', offset: 6), (line: 'b', offset: 4)));
      final l10n = stringsOf(language);
      expect(find.text(l10n.notesCopy), findsOneWidget);
      await tester.tap(find.text(l10n.notesCopy));
      await settle(tester);
      expect(clipboard, 'line\nسطر ');

      // Now the handles are the layer's own.
      final box = note.line('b').render!;
      final second = box.localToGlobal(
        box.getLocalRectForCaret(const TextPosition(offset: 5)).bottomCenter,
      );
      await drag(
        tester,
        second + const Offset(-4, 9),
        at('y', 3) + const Offset(-4, 9),
        kind: PointerDeviceKind.touch,
      );
      expect(note.spanEnds!.$2.line, 'y');
      await tester.tapAt(at('c', 3));
      await settle(tester);
      expect(note.span.value, isNull);
      expect(note.currentLine, 'c');
    });
  }

  testWidgets('what stands between goes with it, and undo brings it back', (tester) async {
    await open(tester, <NoteBlock>[
      para('a', 'one'),
      const ImageBlock('p', imageId: 'none', width: 40, height: 24, share: 0.4),
      inkBlock('i'),
      para('b', 'two'),
    ]);
    note.selectEverything();
    await settle(tester);
    expect(note.blocksInSpan, <String>{'p', 'i'});
    final text = note.copySpan();
    note.deleteSpan();
    await settle(tester);
    expect(note.document.blocks, hasLength(1));
    note.undo();
    await settle(tester);
    expect(
      <String>[for (final block in note.document.blocks) block.id],
      <String>['a', 'p', 'i', 'b'],
    );
    note
      ..focus('b')
      ..pasteText(text);
    await settle(tester);
    expect(note.document.blocks, hasLength(7));
    expect(note.document.blocks[5], isA<InkBlock>());
    expect(note.pad(note.document.blocks[5] as InkBlock).ink!.document.value.strokes, hasLength(1));
  });

  testWidgets('from the title down, the rest of the last line stays text', (tester) async {
    await open(tester);
    note
      ..select((line: NoteLine.title, offset: 2), (line: 'c', offset: 5))
      ..deleteSpan();
    await settle(tester);
    expect((note.title, words()), ('Ti', 'line'));
  });
}
