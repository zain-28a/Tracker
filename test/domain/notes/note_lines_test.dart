// Edits that reach over several lines of a note.

import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_lines.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var count = 0;
  String newId() => 'n${count++}';
  setUp(() => count = 0);

  final document = NoteDocument(<NoteBlock>[
    TextBlock('a', style: TextBlockStyle.heading, text: StyledText('Heading')),
    TextBlock(
      'b',
      text: StyledText('سطر عربي', const <TextMark>[TextMark(TextMarkType.bold, 0, 3)]),
    ),
    const ImageBlock('p', imageId: 'x', width: 4, height: 3),
    ChecklistBlock('l', <ChecklistItem>[
      ChecklistItem('x', text: StyledText('milk'), isDone: true),
      ChecklistItem('y', text: StyledText('tea')),
      ChecklistItem('z', text: StyledText('salt')),
    ]),
    TextBlock('c', text: StyledText('end')),
  ]);
  final lines = NoteLines.of(document);

  String show(NoteDocument document) => <String>[
    for (final block in document.blocks)
      switch (block) {
        TextBlock() => '${block.id}/${block.style.name}:${block.text.text}',
        ChecklistBlock() =>
          '${block.id}[${block.items.map((i) => '${i.id}${i.isDone ? '+' : ''}:${i.text.text}').join(',')}]',
        _ => block.id,
      },
  ].join(' ');

  test('there and back changes nothing', () {
    expect(lines.toDocument(newId), document);
    expect(count, 0);
  });

  test('taking out joins the ends', () {
    expect(
      show(lines.without((line: 'a', offset: 4), (line: 'y', offset: 1)).toDocument(newId)),
      'a/heading:Headea l[z:salt] c/paragraph:end',
    );
    expect(
      show(lines.without((line: 'x', offset: 2), (line: 'c', offset: 0)).toDocument(newId)),
      'a/heading:Heading b/paragraph:سطر عربي p l[x+:miend]',
    );
    final all = lines.without((line: 'a', offset: 0), (line: 'c', offset: 3)).toDocument(newId);
    expect(show(all), 'a/heading:');
  });

  test('a cut-out keeps its styles and what stands between', () {
    final cut = lines.between((line: 'b', offset: 1), (line: 'x', offset: 2));
    expect(NoteLines.plainText(cut), 'طر عربي\nmi');
    expect(cut, hasLength(3));
    expect((cut.first as NoteTextLine).text.marks, const <TextMark>[
      TextMark(TextMarkType.bold, 0, 2),
    ]);
  });

  test('putting in parts the line', () {
    final (next, end) = lines.inserting(
      (line: 'c', offset: 1),
      <NoteLineRow>[
        NoteTextLine('i', LineKind.bullet, StyledText('X')),
        NoteTextLine('j', LineKind.bullet, StyledText('Y')),
      ],
      newId,
    );
    expect(show(next.toDocument(newId)), endsWith('c/paragraph:eX j/bullet:Ynd'));
    expect(end, (line: 'j', offset: 1));
    final (one, after) = lines.inserting(
      (line: 'c', offset: 1),
      <NoteLineRow>[NoteTextLine('i', LineKind.bullet, StyledText('X'))],
      newId,
    );
    expect(show(one.toDocument(newId)), endsWith('c/paragraph:eXnd'));
    expect(after, (line: 'c', offset: 2));
    final (picture, below) = lines.inserting(
      (line: 'c', offset: 1),
      <NoteLineRow>[NoteOtherRow(const ImageBlock('q', imageId: 'x', width: 4, height: 3))],
      newId,
    );
    expect(show(picture.toDocument(newId)), endsWith('c/paragraph:e q n0/paragraph:nd'));
    expect(below, (line: 'n0', offset: 0));
  });

  test('changing kinds breaks up and joins checklists, and keeps the ids', () {
    NoteLines turn(NoteLines from, Set<String> ids, LineKind kind) =>
        from.changing(ids, (line) => line.copyWith(kind: kind));
    final parted = turn(lines, <String>{'y'}, LineKind.paragraph).toDocument(newId);
    expect(show(parted), endsWith('l[x+:milk] y/paragraph:tea n0[z:salt] c/paragraph:end'));
    final joined = turn(NoteLines.of(parted), <String>{'y', 'c'}, LineKind.check);
    expect(show(joined.toDocument(newId)), endsWith('l[x+:milk,y:tea] n0[z:salt,c:end]'));
  });
}
