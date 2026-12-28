import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/notes/note_folder_service.dart';
import 'package:disciline/data/notes/note_service.dart';
import 'package:disciline/data/notes/sembast_note_repositories.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/data/services/service_context.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_filter.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart' show SequentialIds, dec;

void main() {
  late SembastRepositories database;
  late SembastNoteRepository repository;
  late FixedClock clock;
  late NoteService service;
  late NoteFolderService folders;

  setUp(() async {
    database = await SembastRepositories.inMemory();
    repository = SembastNoteRepository(database.database);
    clock = FixedClock(DateTime(2026, 12, 10, 12));
    final ids = SequentialIds();
    service = NoteService(repository: repository, clock: clock, ids: ids);
    folders = NoteFolderService(
      repository: SembastNoteFolderRepository(database.database),
      clock: clock,
      ids: ids,
    );
  });
  tearDown(() => database.close());

  Future<Note> add(String title) async {
    clock.advance(const Duration(minutes: 1));
    return service.save(service.draft().copyWith(title: title));
  }

  Future<Note> stored(Note note) async => (await repository.get(note.id))!;
  Future<List<String>> titles([NoteFilter filter = const NoteFilter()]) async => [
    for (final note in await service.watch(filter).first) note.title,
  ];

  test('a blank draft is never stored', () async {
    final draft = service.draft(folderId: 'f');
    expect(draft.document.blocks.single, isA<TextBlock>());
    await service.saveContent(draft);
    expect(await repository.all(), isEmpty);
    await service.saveContent(draft.copyWith(title: 'x'));
    expect((await stored(draft)).folderId, 'f');
  });

  test('autosave keeps what changed elsewhere, and stamps only changes', () async {
    final opened = await add('Old');
    await service.setPinned([opened.id], pinned: true);
    clock.advance(const Duration(minutes: 5));
    await service.saveContent(opened);
    expect((await stored(opened)).editedAt, opened.editedAt, reason: 'nothing was written');

    final document = NoteDocument([TextBlock('t', text: StyledText('body'))]);
    final saved = await service.saveContent(opened.copyWith(document: document));
    expect(saved.isPinned, isTrue);
    expect(saved.document, document);
    expect(saved.editedAt, clock.now().toUtc());
    expect(await stored(opened), saved);
  });

  test('filing a note does not make it look edited', () async {
    final first = await add('First');
    await add('Second');
    await service.setColor([first.id], 7);
    final after = await stored(first);
    expect(after.color, 7);
    expect(after.editedAt, first.editedAt);
    expect(after.updatedAt.isAfter(first.updatedAt), isTrue);
    expect(await titles(), ['Second', 'First']);
  });

  test('bulk changes are undone as one, and later edits survive', () async {
    final a = await add('A');
    final b = await add('B');
    final undo = await service.changeTags([a.id, b.id], add: ['#uni']);
    expect(await titles(const NoteFilter(tag: 'uni')), ['B', 'A']);
    expect(await service.watchTags().first, const [TagCount('uni', 2)]);
    await service.saveContent(a.copyWith(title: 'A2'));
    await undo.undo();
    expect(await titles(const NoteFilter(tag: 'uni')), isEmpty);
    expect((await stored(a)).title, 'A2');
  });

  test('archive, folder, tags and links', () async {
    final a = await add('A');
    final ids = [a.id];
    final archive = await service.setArchived(ids, archived: true);
    expect(await titles(), isEmpty);
    expect(await titles(const NoteFilter(archived: true)), ['A']);
    await archive.undo();
    await service.moveToFolder(ids, 'f');
    expect(await titles(const NoteFilter(folderId: 'f')), ['A']);
    await service.moveToFolder(ids, null);
    await service.changeTags(ids, add: ['x', 'y']);
    await service.changeTags(ids, remove: ['X']);
    final link = NoteLink.day(dec(4));
    await service.changeLinks(ids, add: [link, const NoteLink.task('t')]);
    await service.changeLinks(ids, remove: [const NoteLink.task('t')]);
    final after = await stored(a);
    expect((after.folderId, after.isArchived), (null, false));
    expect(after.tags, ['y']);
    expect(after.links, [link]);
  });

  test('delete, undo, restore, purge', () async {
    final a = await add('A');
    final undo = await service.delete([a.id]);
    expect(await titles(), isEmpty);
    expect(
      () => service.saveContent(a.copyWith(title: 'x')),
      throwsA(isA<RecordNotFoundException>()),
    );
    await undo.undo();
    expect(await titles(), ['A']);

    await service.saveContent(
      a.copyWith(
        document: NoteDocument([const ImageBlock('i', imageId: 'pic', width: 1, height: 1)]),
      ),
    );
    await service.delete([a.id]);
    expect((await service.watchDeleted().first).single.id, a.id);
    expect(await service.usedImageIds(), {'pic'}, reason: 'the note can still be restored');
    clock.advance(const Duration(days: 31));
    await service.purgeDeletedBefore(clock.now().subtract(const Duration(days: 30)));
    expect(await repository.all(includeDeleted: true), isEmpty);
    expect(await service.usedImageIds(), isEmpty);
  });

  test('a drawing comes back as it was given', () async {
    const drawing = <String, Object?>{
      'v': 1,
      's': [
        {'c': '_ib', 'w': 1.5, 'x': null},
      ],
    };
    final a = await service.saveContent(
      service.draft().copyWith(document: NoteDocument([const InkBlock('i', drawing)])),
    );
    final block = (await stored(a)).document.blocks.single as InkBlock;
    expect(block, const InkBlock('i', drawing));
    expect(await service.watch().first, [a]);
    expect(await repository.watch(a.id).first, a);
  });

  test('folders: create, rename, order, delete with undo', () async {
    Future<List<String>> names() async => [
      for (final folder in await folders.watchAll().first) folder.name,
    ];
    final a = await folders.create(' A ');
    final b = await folders.create('B');
    await folders.rename(a.id, 'Uni');
    await folders.reorder([b.id, a.id]);
    expect(await names(), ['B', 'Uni']);

    final note = await add('N');
    await service.moveToFolder([note.id], a.id);
    final undo = await folders.delete(a.id);
    expect(await names(), ['B']);
    expect(await titles(NoteFilter.unfiled({b.id})), ['N']);
    await undo.undo();
    expect(await names(), ['B', 'Uni']);
    expect(await titles(NoteFilter(folderId: a.id)), ['N']);
    expect(() => folders.rename('none', 'x'), throwsA(isA<RecordNotFoundException>()));
  });
}
