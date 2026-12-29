// The notes in the library, the editor's screen and the quick note.

import 'package:disciline/domain/models/stored_record.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_page.dart';
import 'package:disciline/features/notes/editor/note_page_view.dart';
import 'package:disciline/features/notes/library/note_tile.dart';
import 'package:disciline/features/notes/library/notes_section.dart';
import 'package:disciline/features/notes/logic/note_library_controller.dart';
import 'package:disciline/features/notes/open_note.dart';
import 'package:disciline/features/notes/paper/note_image.dart';
import 'package:disciline/features/notes/today/quick_note_tile.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/back_gesture.dart';
import 'support.dart';

/// Leaves the open note, saving it.
Future<void> leave(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
  await settle(tester);
}

void main() {
  for (final language in <String>['en', 'ar']) {
    final l10n = stringsOf(language);

    group(language, () {
      testWidgets('write a note, tick an item, find it again', (tester) async {
        final harness = await openHarness(tester, language);
        await pumpScreen(tester, harness, const NotesSection());
        expect(find.text(l10n.notesEmpty), findsOneWidget);
        await tester.tap(find.bySemanticsLabel(l10n.notesNew).first);
        await settle(tester);
        await typeIn(tester, 0, 'Shop');
        await typeIn(tester, 1, 'bread');
        await tester.tap(find.bySemanticsLabel(l10n.notesChecklist));
        await settle(tester);
        await tester.tap(find.bySemanticsLabel(l10n.notesTick('bread')));
        await settle(tester);
        await leave(tester);
        final stored = (await storedNotes(tester, harness)).single;
        expect(stored.title, 'Shop');
        expect((stored.document.blocks.single as ChecklistBlock).items.single.isDone, isTrue);
        expect(find.byType(NoteTile), findsOneWidget);
        await tester.enterText(fields.first, 'BREAD');
        await settle(tester);
        expect(find.byType(NoteRow), findsOneWidget);
        await tester.enterText(fields.first, 'nothing');
        await settle(tester);
        expect(find.text(l10n.notesEmptySearch), findsOneWidget);
      });

      testWidgets('draw with a finger, and undo it', (tester) async {
        final harness = await openHarness(tester, language);
        await pumpScreen(tester, harness, const NotesSection());
        await tester.tap(find.bySemanticsLabel(l10n.notesNewDrawing));
        await settle(tester);
        expect(drawings, findsOneWidget);
        await tester.dragFrom(const Offset(100, 300), const Offset(120, 60));
        await tester.dragFrom(const Offset(100, 400), const Offset(120, 60));
        await settle(tester);
        await tester.tap(find.bySemanticsLabel(l10n.actionUndo));
        await settle(tester);
        await leave(tester);
        final ink = (await storedNotes(tester, harness)).single.document.blocks.single as InkBlock;
        expect(InkDocument.fromJson(ink.drawing).strokes, hasLength(1));
        // Its picture is made for the list, and kept.
        expect(find.byType(RawImage), findsWidgets);
      });

      testWidgets('a line becomes a task that the note is linked to', (tester) async {
        final harness = await openHarness(tester, language);
        await addNote(tester, harness, title: 'Plan', blocks: <NoteBlock>[para('a', 'call Sami')]);
        await pumpScreen(tester, harness, const NotesSection());
        await tester.tap(find.byType(NoteTile));
        await settle(tester);
        await tester.tap(fields.at(1));
        await tester.pump();
        final button = find.bySemanticsLabel(l10n.notesMakeTask);
        await tester.ensureVisible(button);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(button);
        await settle(tester);
        final task = await readTask(tester, harness, 'call Sami');
        expect((await storedNotes(tester, harness)).single.links, <NoteLink>[
          NoteLink.task(task.id),
        ]);
        await undo(tester, language);
        expect((await readTask(tester, harness, 'call Sami')).isDeleted, isTrue);
        expect((await storedNotes(tester, harness)).single.links, isEmpty);
      });

      testWidgets('choose several, archive them, take that back', (tester) async {
        final harness = await openHarness(tester, language);
        for (final title in <String>['A', 'B', 'C']) {
          await addNote(tester, harness, title: title);
        }
        await pumpScreen(tester, harness, const NotesSection());
        await tester.longPress(find.byType(NoteTile).first);
        await settle(tester);
        await tapText(tester, l10n.notesSelect);
        await tester.tap(find.byType(NoteTile).at(1));
        await settle(tester);
        expect(find.text(l10n.notesSelected(2)), findsOneWidget);
        // Back lets go of the selection first.
        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(find.text(l10n.notesSelected(2)), findsNothing);
        await tester.longPress(find.byType(NoteTile).first);
        await settle(tester);
        await tapText(tester, l10n.notesSelect);
        await tester.tap(find.byType(NoteTile).at(1));
        await settle(tester);
        await tapText(tester, l10n.notesActions);
        await tapText(tester, l10n.notesArchive);
        expect(find.byType(NoteTile), findsOneWidget);
        await undo(tester, language);
        expect(find.byType(NoteTile), findsNWidgets(3));
      });

      testWidgets('the quick note keeps a line at once', (tester) async {
        final harness = await openHarness(tester, language);
        await pumpScreen(tester, harness, const SingleChildScrollView(child: QuickNoteTile()));
        await tester.enterText(fields.first, 'remember this');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester);
        expect((await storedNotes(tester, harness)).single.heading, 'remember this');
        expect(find.byType(LinkedNoteRow), findsOneWidget);
      });
    });
  }

  testWidgets('the page grows out of its tile and goes back into it', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNote(tester, harness, title: 'One', blocks: <NoteBlock>[para('a', 'x')]);
    await pumpScreen(tester, harness, const NotesSection());
    final tile = tester.getRect(find.byType(PaperSheet));
    await tester.tap(find.byType(NoteTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final title = find.byType(EditableText).last;
    expect(tile.inflate(20).contains(tester.getTopLeft(title)), isTrue);
    await settle(tester);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    await leave(tester);
    expect(tester.getRect(find.byType(PaperSheet)), tile);
    expect(find.bySemanticsLabel('Back'), findsNothing);
  });

  testWidgets('the back gesture takes the page back toward its tile', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNote(tester, harness, title: 'One', blocks: <NoteBlock>[para('a', 'x')]);
    await pumpScreen(tester, harness, const NotesSection());
    final tile = tester.getRect(find.byType(PaperSheet));
    await tester.tap(find.byType(NoteTile));
    await settle(tester);
    double left() => tester.getTopLeft(find.byType(NotePageView)).dx;
    expect(left(), 0);
    await startBack(tester);
    await moveBack(tester, 0.4);
    expect(left(), closeTo(tile.left * 0.4, 0.5));
    await cancelBack(tester);
    await settle(tester);
    expect(left(), 0);
    await startBack(tester);
    await moveBack(tester, 0.4);
    await commitBack(tester);
    await settle(tester);
    expect(find.byType(NotePageView), findsNothing);
  });

  testWidgets('arrows lead from line to line, and Ctrl+Z takes typing back', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNote(tester, harness, title: 'T', blocks: <NoteBlock>[para('a', 'x'), para('b', 'y')]);
    await pumpScreen(tester, harness, const NotesSection());
    await tester.tap(find.byType(NoteTile));
    await settle(tester);
    bool focused(int index) => tester.widget<EditableText>(fields.at(index)).focusNode.hasFocus;
    await typeIn(tester, 2, 'yes');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(tester.widget<EditableText>(fields.at(2)).controller.text, endsWith('y'));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(focused(1), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(focused(0), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(focused(1), isTrue);
    await leave(tester);
  });

  testWidgets('two fingers on a drawing scroll the note', (tester) async {
    final harness = await openHarness(tester, 'en');
    late BuildContext context;
    await pumpScreen(
      tester,
      harness,
      Builder(
        builder: (inner) {
          context = inner;
          return const SizedBox.expand();
        },
      ),
    );
    final note = await addNote(
      tester,
      harness,
      blocks: <NoteBlock>[for (var i = 0; i < 12; i++) para('p$i', 'line $i'), inkBlock('i')],
    );
    if (!context.mounted) return;
    openNote(context, note).ignore();
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Draw'));
    await settle(tester);
    final before = tester.getTopLeft(drawings).dy;
    final one = await tester.startGesture(Offset(120, before + 60), pointer: 21);
    final two = await tester.startGesture(Offset(260, before + 60), pointer: 22);
    for (var i = 0; i < 10; i++) {
      await one.moveBy(const Offset(0, -10));
      await two.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await one.up();
    await two.up();
    await settle(tester);
    expect(tester.getTopLeft(drawings).dy, closeTo(before - 100, 12));
    await leave(tester);
    final ink = (await storedNotes(tester, harness)).single.document.blocks.last as InkBlock;
    expect(InkDocument.fromJson(ink.drawing).strokes, hasLength(1));
  });

  testWidgets('a note as a picture', (tester) async {
    final harness = await openHarness(tester, 'en');
    final note = await addNote(
      tester,
      harness,
      title: 'عنوان',
      blocks: <NoteBlock>[para('a', 'Text'), inkBlock('i')],
      edit: (note) => note.copyWith(
        page: const NotePage(paper: NotePaper.light, template: NoteTemplate.grid),
      ),
    );
    final bytes = await tester.runAsync(
      () => NoteImage.png(note, reading: TextDirection.ltr, images: harness.services.noteImages),
    );
    expect(bytes!.sublist(1, 4), 'PNG'.codeUnits);
  });

  test('orders: pinned first, titles across languages, wordless last', () {
    final at = DateTime.utc(2026, 12, 1);
    Note note(String title, {int day = 0, bool pinned = false}) => Note(
      id: '$title$day',
      title: title,
      document: NoteDocument(),
      createdAt: at.subtract(Duration(days: day)),
      updatedAt: at,
      editedAt: at.add(Duration(days: day)),
      isPinned: pinned,
    );
    final notes = <Note>[
      note('b'),
      note(''),
      note('إبرة', day: 1),
      note('a', day: 2),
      note('z', pinned: true),
    ];
    List<String> by(NoteSort sort) => <String>[
      for (final note in <Note>[...notes]..sort(NoteLibraryController.comparatorOf(sort)))
        note.title,
    ];
    expect(by(NoteSort.title), <String>['z', 'a', 'b', 'إبرة', '']);
    expect(by(NoteSort.edited).take(3), <String>['z', 'a', 'إبرة']);
    expect(by(NoteSort.created).last, 'a');
  });
}
