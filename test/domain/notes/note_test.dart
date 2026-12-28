import 'dart:convert';

import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_filter.dart';
import 'package:disciline/domain/notes/note_folder.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart' show dec, fixtureInstant;

Note note(
  String id, {
  String title = '',
  String body = '',
  String? folderId,
  List<String> tags = const [],
  List<NoteLink> links = const [],
  bool isPinned = false,
  bool archived = false,
  int edited = 0,
}) => Note(
  id: id,
  title: title,
  document: NoteDocument([TextBlock('$id-t', text: StyledText(body))]),
  folderId: folderId,
  tags: tags,
  links: links,
  isPinned: isPinned,
  archivedAt: archived ? fixtureInstant : null,
  createdAt: fixtureInstant,
  updatedAt: fixtureInstant,
  editedAt: fixtureInstant.add(Duration(minutes: edited)),
);

void main() {
  test('a note with every kind of block survives JSON', () {
    final full = Note(
      id: 'n',
      title: 'ملاحظة',
      document: NoteDocument([
        TextBlock(
          'a',
          style: TextBlockStyle.heading,
          text: StyledText('عنوان', const [TextMark(TextMarkType.highlight, 0, 2)]),
        ),
        ChecklistBlock('b', [ChecklistItem('i', text: StyledText('x'), isDone: true)]),
        const ImageBlock('c', imageId: 'pic', width: 40, height: 30, caption: 'cap'),
        const InkBlock('d', {
          'v': 1,
          's': [
            {'c': 'abc', 'w': 2.5},
          ],
        }),
      ]),
      folderId: 'f',
      tags: const ['جامعة'],
      links: [const NoteLink.task('t'), const NoteLink.tracker('r'), NoteLink.day(dec(3))],
      color: 5,
      isPinned: true,
      archivedAt: fixtureInstant,
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
      editedAt: fixtureInstant,
      deletedAt: fixtureInstant,
    );
    final read = Note.fromJson(jsonDecode(jsonEncode(full.toJson())));
    expect(read, full);
    expect(read.links.last.day, dec(3));
  });

  test('ink drawings compare by content', () {
    InkBlock ink(num x) => InkBlock('d', {
      's': [
        {
          'p': [1, x],
        },
      ],
    });
    expect(ink(2), ink(2));
    expect(ink(2), isNot(ink(3)));
  });

  test('bad blocks name their place', () {
    final json = note('n').toJson();
    json['blocks'] = [
      {'id': 'a', 'type': 'hologram'},
    ];
    expect(
      () => Note.fromJson(json, 'notes[1]'),
      throwsA(isA<ModelFormatException>().having((e) => e.path, 'path', 'notes[1].blocks[0].type')),
    );
  });

  test('folders survive JSON', () {
    final folder = NoteFolder(
      id: 'f',
      name: 'Uni',
      sortOrder: 2,
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
    );
    expect(NoteFolder.fromJson(jsonDecode(jsonEncode(folder.toJson()))), folder);
  });

  test('tags are cleaned and kept once', () {
    expect(note('n', tags: ['#جامعة', ' جامعه ', 'Deep  work', 'deep_WORK', '#', '']).tags, [
      'جامعة',
      'Deep_work',
    ]);
    expect(note('n', tags: ['أهل']).hasTag('اهل'), isTrue);
  });

  test('heading falls back on the first line with words', () {
    expect(note('n', title: ' T ', body: 'x').heading, 'T');
    expect(note('n', body: '\n  first\nsecond').heading, 'first');
    expect(note('n').heading, '');
    expect(note('n').isBlank, isTrue);
  });

  test('filters and order', () {
    final notes = [
      note('old', folderId: 'f'),
      note('new', edited: 5, tags: ['Uni']),
      note('pin', isPinned: true, folderId: 'gone'),
      note('arch', archived: true, folderId: 'f'),
      note('day', edited: 3, links: [NoteLink.day(dec(1))], folderId: 'f'),
      note('del').copyWith(deletedAt: fixtureInstant),
    ];
    List<String> ids(NoteFilter filter) => filter.apply(notes).map((n) => n.id).toList();
    expect(ids(const NoteFilter()), ['pin', 'new', 'day', 'old']);
    expect(ids(const NoteFilter(folderId: 'f')), ['day', 'old']);
    expect(ids(const NoteFilter(tag: 'uni')), ['new']);
    expect(ids(NoteFilter(link: NoteLink.day(dec(1)))), ['day']);
    expect(ids(const NoteFilter(archived: true)), ['arch']);
    expect(ids(const NoteFilter.unfiled({'f'})), ['pin', 'new']);
  });

  test('tag counts merge spellings and show the latest', () {
    final counts = TagCount.of([
      note('a', tags: ['جامعه', 'gym']),
      note('b', tags: ['جامعة'], edited: 1),
    ]);
    expect(counts, const [TagCount('جامعة', 2), TagCount('gym', 1)]);
  });
}
