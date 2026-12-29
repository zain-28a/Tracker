// Notes for the widget tests. The clock reads noon on Thursday, 10 December
// 2026.

import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/features/notes/logic/line_controller.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tasks/support.dart';

export '../tasks/support.dart';

/// A paragraph.
TextBlock para(String id, String text, [TextBlockStyle style = TextBlockStyle.paragraph]) =>
    TextBlock(id, style: style, text: StyledText(text));

/// A drawing of one line.
InkBlock inkBlock(String id, {double y = 100}) => InkBlock(
  id,
  InkDocument(
    pageHeight: 384,
    strokes: <InkStroke>[
      InkStroke(
        brush: InkBrush.pen,
        color: 0xFFFFFFFF,
        width: 6,
        points: <InkPoint>[InkPoint(40, y), InkPoint(360, y)],
      ),
    ],
  ).toJson(),
);

/// Stores a note.
Future<Note> addNote(
  WidgetTester tester,
  DataHarness harness, {
  String title = '',
  List<NoteBlock> blocks = const <NoteBlock>[],
  Note Function(Note note)? edit,
}) => db(tester, () {
  final service = harness.services.notes;
  final note = service.draft().copyWith(title: title, document: NoteDocument(blocks));
  return service.save(edit == null ? note : edit(note));
});

/// Every stored note.
Future<List<Note>> storedNotes(WidgetTester tester, DataHarness harness) =>
    db(tester, () => harness.repositories.notes.all());

/// The fields of the open note, the title first.
Finder get fields => find.byType(EditableText);

/// The drawings of the open note, apart from the ink over its page.
Finder get drawings =>
    find.byWidgetPredicate((widget) => widget is InkCanvas && widget.moves == null);

/// The field of the line that reads [text].
Finder lineOf(String text) => find.byWidgetPredicate(
  (widget) => widget is EditableText && widget.controller.text == '${LineTextController.mark}$text',
);

/// Types [text] over what the field at [index] holds, as a keyboard does.
Future<void> typeIn(WidgetTester tester, int index, String text) async {
  await tester.showKeyboard(fields.at(index));
  tester.testTextInput.enterText('${LineTextController.mark}$text');
  await tester.pump();
}

/// A body of [blocks].
NoteDocument noteOf(List<NoteBlock> blocks) => NoteDocument(blocks);
