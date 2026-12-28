import 'package:disciline/domain/notes/document_editing.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart' show SequentialIds;

TextBlock text(String id, String content, [TextBlockStyle style = TextBlockStyle.paragraph]) =>
    TextBlock(id, style: style, text: StyledText(content));

ChecklistBlock checklist(String id, List<String> items) => ChecklistBlock(id, [
  for (final (i, item) in items.indexed) ChecklistItem('$id$i', text: StyledText(item)),
]);

const ImageBlock image = ImageBlock('img', imageId: 'pic', width: 4, height: 3);

/// One line per block: its style's first letter and its text.
List<String> show(NoteDocument document) => [
  for (final block in document.blocks)
    switch (block) {
      TextBlock(:final style, :final text) => '${style.name[0]}:${text.text}',
      ChecklistBlock(:final items) => 'c:${items.map((item) => item.text.text).join('|')}',
      ImageBlock() => 'image',
      InkBlock() => 'ink',
    },
];

void main() {
  late SequentialIds ids;
  setUp(() => ids = SequentialIds());

  test('blocks: insert, move, replace, remove', () {
    final document = NoteDocument([text('a', 'A'), text('b', 'B'), image]);
    expect(show(document.moving('img', 0)), ['image', 'p:A', 'p:B']);
    expect(show(document.moving('a', 1)), ['p:B', 'p:A', 'image']);
    expect(show(document.inserting(9, const InkBlock('i'))), ['p:A', 'p:B', 'image', 'ink']);
    expect(show(document.withBlock(text('b', 'X')).without('a')), ['p:X', 'image']);
    expect(document.moving('none', 0), same(document));
    expect(document.imageIds, {'pic'});
    expect(document.plainText, 'A\nB');
  });

  test('numbered items count within their run', () {
    const n = TextBlockStyle.numbered;
    final document = NoteDocument([
      text('a', '', n),
      text('b', '', n),
      text('c', ''),
      text('d', '', n),
    ]);
    expect(['a', 'b', 'c', 'd', 'x'].map(document.numberOf), [1, 2, null, 1, null]);
  });

  test('blank documents', () {
    expect(
      NoteDocument([
        text('a', ' '),
        checklist('c', ['']),
        const InkBlock('i'),
      ]).isBlank,
      isTrue,
    );
    expect(NoteDocument([image]).isBlank, isFalse);
    expect(
      NoteDocument([
        const InkBlock('i', {'s': <Object?>[]}),
      ]).isBlank,
      isFalse,
    );
  });

  group('Enter', () {
    DocumentEdit split(NoteDocument document, NoteCaret caret) =>
        document.splitAt(caret, ids.newId)!;

    test('splits a paragraph and keeps the style of a list', () {
      final edit = split(
        NoteDocument([text('a', 'onetwo', TextBlockStyle.bullet)]),
        const NoteCaret('a', 3),
      );
      expect(show(edit.document), ['b:one', 'b:two']);
      expect(edit.caret, const NoteCaret('id-1', 0));
    });

    test('goes on in a paragraph after a heading', () {
      final document = NoteDocument([text('a', 'Title', TextBlockStyle.heading)]);
      expect(show(split(document, const NoteCaret('a', 5)).document), ['h:Title', 'p:']);
      expect(show(split(document, const NoteCaret('a', 2)).document), ['h:Ti', 'h:tle']);
    });

    test('leaves a list from an empty item', () {
      final edit = split(
        NoteDocument([text('a', '', TextBlockStyle.numbered)]),
        const NoteCaret('a', 0),
      );
      expect(show(edit.document), ['p:']);
      expect(edit.caret, const NoteCaret('a', 0));
    });

    test('splits a checklist item; the tick stays with the words', () {
      final list = checklist('c', ['milk tea', 'x']).toggled('c0');
      final document = NoteDocument([list]);
      final middle = split(document, const NoteCaret('c', 4, itemId: 'c0'));
      expect(show(middle.document), ['c:milk| tea|x']);
      expect((middle.document.blocks.single as ChecklistBlock).doneCount, 1);
      expect(middle.caret, const NoteCaret('c', 0, itemId: 'id-1'));
      final start = split(document, const NoteCaret('c', 0, itemId: 'c0'));
      expect(show(start.document), ['c:|milk tea|x']);
      expect((start.document.blocks.single as ChecklistBlock).items[1].isDone, isTrue);
      expect(start.caret, const NoteCaret('c', 0, itemId: 'c0'));
    });

    test('an empty item in the middle parts the checklist', () {
      final edit = split(
        NoteDocument([
          checklist('c', ['a', '', 'b']),
        ]),
        const NoteCaret('c', 0, itemId: 'c1'),
      );
      expect(show(edit.document), ['c:a', 'p:', 'c:b']);
      expect(edit.document.blocks.map((b) => b.id).toSet(), hasLength(3));
      expect(edit.caret.blockId, edit.document.blocks[1].id);
    });

    test('does nothing on a picture', () {
      expect(NoteDocument([image]).splitAt(const NoteCaret('img', 0), ids.newId), isNull);
    });
  });

  group('Backspace at the start', () {
    DocumentEdit? merge(List<NoteBlock> blocks, NoteCaret caret) =>
        NoteDocument(blocks).mergeBackward(caret, ids.newId);

    test('takes the style off, then joins the text above', () {
      final first = merge([
        text('a', 'one'),
        text('b', 'two', TextBlockStyle.heading),
      ], const NoteCaret('b', 0))!;
      expect(show(first.document), ['p:one', 'p:two']);
      final second = first.document.mergeBackward(first.caret, ids.newId)!;
      expect(show(second.document), ['p:onetwo']);
      expect(second.caret, const NoteCaret('a', 3));
    });

    test('keeps the marks of both halves', () {
      final edit = merge([
        TextBlock('a', text: StyledText.styled('one', const {TextMarkType.bold})),
        TextBlock('b', text: StyledText.styled('two', const {TextMarkType.italic})),
      ], const NoteCaret('b', 0))!;
      expect((edit.document.blocks.single as TextBlock).text.marks, const [
        TextMark(TextMarkType.bold, 0, 3),
        TextMark(TextMarkType.italic, 3, 6),
      ]);
    });

    test('joins the last item of a checklist above', () {
      final edit = merge([
        checklist('c', ['a', 'b']),
        text('t', 'x'),
      ], const NoteCaret('t', 0))!;
      expect(show(edit.document), ['c:a|bx']);
      expect(edit.caret, const NoteCaret('c', 1, itemId: 'c1'));
    });

    test('in a checklist: joins the item above, and the first one leaves', () {
      final blocks = [
        checklist('c', ['a', 'b']),
      ];
      final joined = merge(blocks, const NoteCaret('c', 0, itemId: 'c1'))!;
      expect(show(joined.document), ['c:ab']);
      expect(joined.caret, const NoteCaret('c', 1, itemId: 'c0'));
      expect(show(merge(blocks, const NoteCaret('c', 0, itemId: 'c0'))!.document), ['p:a', 'c:b']);
    });

    test('does nothing at the top or below a picture', () {
      expect(merge([text('a', 'x')], const NoteCaret('a', 0)), isNull);
      expect(merge([image, text('a', 'x')], const NoteCaret('a', 0)), isNull);
    });
  });

  test('style buttons turn text into a checklist and back', () {
    var document = NoteDocument([text('a', 'milk'), text('b', 'tea')]);
    document = document.withChecklist('a', ids.newId);
    document = document.withChecklist('b', ids.newId);
    expect(show(document), ['c:milk|tea']);
    document = document.withStyle(document.blocks.single.id, TextBlockStyle.bullet, ids.newId);
    expect(show(document), ['b:milk', 'b:tea']);
  });

  test('checklist items move', () {
    final list = checklist('c', ['a', 'b', 'c']);
    expect(list.moving('c0', 2).plainText, 'b\nc\na');
    expect(list.moving('c2', 0).plainText, 'c\na\nb');
    expect(list.moving('none', 0), same(list));
  });
}
