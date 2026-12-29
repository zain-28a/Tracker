// The open note without its screen: typing, undo over text and ink, saving.

import 'package:disciline/data/notes/sembast_note_repositories.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_page.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/features/notes/logic/ink_pad.dart';
import 'package:disciline/features/notes/logic/line_controller.dart';
import 'package:disciline/features/notes/logic/note_editor_controller.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:disciline/ui/ink/ink_smoother.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/test_app.dart';
import 'support.dart' show inkBlock, para;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DataHarness harness;
  late NoteEditorController note;

  Future<void> open(List<NoteBlock> blocks, {String title = '', bool stored = false}) async {
    var draft = harness.services.notes.draft().copyWith(
      title: title,
      document: NoteDocument(blocks),
    );
    if (stored) draft = await harness.services.notes.save(draft);
    note = NoteEditorController(harness.services, draft, isStored: stored);
    addTearDown(note.dispose);
  }

  setUp(() async => harness = await DataHarness.open());

  /// What the keyboard does: the field changes, then says so.
  void type(String id, String text, {int? caret, bool marked = true}) {
    final whole = '${marked ? LineTextController.mark : ''}$text';
    note.line(id).controller.value = TextEditingValue(
      text: whole,
      selection: TextSelection.collapsed(
        offset: caret == null ? whole.length : caret + (marked ? 1 : 0),
      ),
    );
    note.typed(id, whole);
  }

  List<String> texts() => <String>[
    for (final block in note.document.blocks)
      '${switch (block) {
        TextBlock(:final style) => style.name[0],
        ChecklistBlock() => 'c',
        _ => 'i',
      }}:${block.plainText.replaceAll('\n', '|')}',
  ];

  void draw(InkController ink, double y, {double from = 40, double to = 200}) {
    ink.viewport.layout(const Size(400, 576));
    ink
      ..beginStroke(InkSample(Offset(from, y), Duration.zero))
      ..extendStroke(InkSample(Offset(to, y), const Duration(milliseconds: 16)))
      ..endStroke();
  }

  test('a line break parts a line, and a paste of several lines parts it often', () async {
    await open(<NoteBlock>[para('a', 'one two')]);
    note.focus('a');
    type('a', 'one\n two', caret: 4);
    expect(texts(), <String>['p:one', 'p: two']);
    expect(note.line(note.currentLine!).controller.caret, 0);
    final second = note.currentLine!;
    type(second, 'x\ny\nz two', caret: 5);
    expect(texts(), <String>['p:one', 'p:x', 'p:y', 'p:z two']);
    expect(note.line(note.currentLine!).controller.caret, 1);
  });

  test('Backspace at the start joins the line above', () async {
    await open(<NoteBlock>[para('a', 'one'), para('b', 'two')]);
    note.focus('b', 0);
    type('b', 'two', caret: 0, marked: false);
    expect(texts(), <String>['p:onetwo']);
    expect(note.currentLine, 'a');
    expect(note.line('a').controller.caret, 3);
    // At the very top the caret moves into the title.
    type('a', 'onetwo', caret: 0, marked: false);
    expect(note.currentLine, NoteLine.title);
    expect(texts(), <String>['p:onetwo']);
  });

  test('what replaces the whole line is an edit, not a Backspace', () async {
    await open(<NoteBlock>[para('a', 'one'), para('b', 'two')]);
    note.focus('b');
    type('b', 'new', marked: false);
    expect(texts(), <String>['p:one', 'p:new']);
    expect(note.line('b').controller.text, '${LineTextController.mark}new');
  });

  test('lists grow with Enter and end with an empty item', () async {
    await open(<NoteBlock>[para('a', '')]);
    note.focus('a');
    type('a', '[] ');
    expect(texts(), <String>['c:']);
    type(note.currentLine!, 'milk');
    type(note.currentLine!, 'milk\n');
    type(note.currentLine!, 'tea');
    expect(texts(), <String>['c:milk|tea']);
    type(note.currentLine!, 'tea\n');
    type(note.currentLine!, '\n');
    expect(texts(), <String>['c:milk|tea', 'p:']);
    type(note.currentLine!, '- ');
    expect(texts(), <String>['c:milk|tea', 'b:']);
  });

  test('an item of a checklist becomes text without breaking up the list', () async {
    await open(<NoteBlock>[
      ChecklistBlock('l', <ChecklistItem>[
        for (final id in <String>['x', 'y', 'z']) ChecklistItem(id, text: StyledText(id)),
      ]),
    ]);
    note
      ..focus('y')
      ..toggleChecklist();
    expect(texts(), <String>['c:x', 'p:y', 'c:z']);
    note.toggleChecklist();
    expect(texts(), <String>['c:x|y', 'c:z']);
  });

  test('styles: on a selection, and on what is typed next', () async {
    await open(<NoteBlock>[para('a', 'one two')]);
    note.focus('a');
    note.line('a').controller.select(0, 3);
    note.toggleMark(TextMarkType.bold);
    expect(note.activeMarks, <TextMarkType>{TextMarkType.bold});
    expect((note.document.blocks.single as TextBlock).text.marks, const <TextMark>[
      TextMark(TextMarkType.bold, 0, 3),
    ]);
    note
      ..focus('a')
      ..toggleMark(TextMarkType.italic);
    expect(note.activeMarks, <TextMarkType>{TextMarkType.italic});
    type('a', 'one two!');
    type('a', 'one two!?');
    expect(
      (note.document.blocks.single as TextBlock).text.marks,
      contains(const TextMark(TextMarkType.italic, 7, 9)),
    );
  });

  test('one undo over words, paper and ink', () async {
    await open(<NoteBlock>[para('a', '')]);
    note.focus('a');
    type('a', 'w');
    type('a', 'words');
    note.startDrawing();
    final block = note.document.blocks.last as InkBlock;
    final ink = note.pad(block).ink!;
    draw(ink, 100);
    draw(ink, 200);
    note.page = const NotePage(paper: NotePaper.light);
    note.undo();
    expect(note.page.isLight, isFalse);
    note.undo();
    expect(ink.document.value.strokes, hasLength(1));
    note.undo();
    expect(ink.document.value.strokes, isEmpty);
    note.undo();
    expect(note.document.plainText, '');
    expect(note.canUndo, isFalse);
    while (note.canRedo) {
      note.redo();
    }
    expect(note.document.plainText, 'words');
    expect(ink.document.value.strokes, hasLength(2));
    expect(note.page.isLight, isTrue);
    expect((await note.flush()).document.blocks, hasLength(2));
  });

  test('the paper goes on as the pen nears its end, and is trimmed when stored', () async {
    await open(<NoteBlock>[para('a', 'text')]);
    note.startDrawing();
    final pad = note.pad(note.document.blocks.last as InkBlock);
    expect(pad.size.height, InkPad.leastHeight);
    draw(pad.ink!, 500);
    expect(pad.size.height, greaterThan(InkPad.leastHeight));
    expect(pad.size.height % InkPad.heightStep, 0);
    pad.growTo(InkPad.mostHeight);
    draw(pad.ink!, 575);
    expect(note.document.blocks.whereType<InkBlock>(), hasLength(1));
    pad.ink!.viewport.moveTo(1, Offset(0, 576 - InkPad.mostHeight));
    draw(pad.ink!, 560);
    expect(note.document.blocks.whereType<InkBlock>(), hasLength(2));
    final stored = await note.flush();
    expect(stored.document.blocks.whereType<InkBlock>(), hasLength(1));
    pad.ink!.undo();
    final trimmed = pad.drawing['h']! as double;
    expect(trimmed, 96 * 7);
  });

  test('a stylus takes over from the keyboard, and is remembered', () async {
    await open(<NoteBlock>[inkBlock('i')], stored: true);
    final ink = note.pad(note.document.blocks.single as InkBlock).ink!;
    expect(ink.fingerDraws, isFalse);
    ink.stylusSeen = true;
    draw(ink, 50);
    expect(note.tools.isDrawing, isTrue);
    expect(ink.fingerDraws, isFalse, reason: 'with a pen in use a finger scrolls');
    note.tools.fingerScrolls = false;
    expect(ink.fingerDraws, isTrue);
    await note.close();
    expect(harness.services.settings.value.notes.stylusSeen, isTrue);
  });

  test('a blank note leaves nothing, and one that was emptied goes', () async {
    await open(<NoteBlock>[para('a', '')]);
    note.startDrawing();
    expect(await note.close(), isNull);
    expect(await harness.repositories.notes.all(includeDeleted: true), isEmpty);

    await open(<NoteBlock>[para('a', 'x')], stored: true);
    note.focus('a');
    type('a', '');
    expect(await note.close(), isNull);
    expect(await harness.repositories.notes.all(), isEmpty);
  });

  test('saving keeps what was filed meanwhile', () async {
    await open(<NoteBlock>[para('a', 'x')], stored: true);
    await harness.services.notes.setPinned(<String>[note.note.id], pinned: true);
    note.focus('a');
    type('a', 'xy');
    await note.flush();
    final Note stored = (await harness.repositories.notes.all()).single;
    expect((stored.isPinned, stored.heading), (true, 'xy'));
  });

  test('a drawing of a newer version is kept as it is', () async {
    await open(<NoteBlock>[
      para('a', 'x'),
      const InkBlock('i', <String, Object?>{'v': 99, 'w': 400, 'h': 192, 'zz': 1}),
    ], stored: true);
    final block = note.document.blocks.last as InkBlock;
    expect(note.pad(block).isUnreadable, isTrue);
    note.focus('a');
    type('a', 'xy');
    expect((await note.flush()).document.blocks.last, block);
  });

  test('what could not be stored is stored on the next try', () async {
    final repositories = _FullDisk(harness.repositories.database);
    final services = testServices(clock: harness.clock, repositories: repositories);
    final stored = await services.notes.save(
      services.notes.draft().copyWith(document: NoteDocument(<NoteBlock>[para('a', 'one')])),
    );
    note = NoteEditorController(services, stored, isStored: true);
    addTearDown(note.dispose);
    type('a', 'one two');
    repositories.notes.isFull = true;
    await expectLater(note.flush(), throwsStateError);
    repositories.notes.isFull = false;
    await note.flush();
    expect((await repositories.notes.get(stored.id))!.document.plainText, 'one two');
  });
}

/// A database that at times has no room for a note.
class _FullDisk extends SembastRepositories {
  _FullDisk(super.database);

  late final _Notes _notes = _Notes(database);

  @override
  _Notes get notes => _notes;
}

class _Notes extends SembastNoteRepository {
  _Notes(super.database);

  bool isFull = false;

  @override
  Future<void> save(Note record) => isFull ? throw StateError('disk full') : super.save(record);
}
