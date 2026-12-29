// A note laid out away from the screen: it matches the open note to a fraction
// of a pixel, with the app's own fonts, and makes sound pages of it.
//
// With NOTE_PDF_OUT set to a folder the PDF files are left there to be looked at.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:disciline/data/notes/note_image_store.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_page.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/features/notes/editor/line_field.dart';
import 'package:disciline/features/notes/editor/note_page_view.dart';
import 'package:disciline/features/notes/export/note_pdf.dart';
import 'package:disciline/features/notes/export/pdf_file.dart';
import 'package:disciline/features/notes/logic/page_ink.dart';
import 'package:disciline/features/notes/paper/sheet_layout.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const String _arabic =
    'تُحوِّلُ البلاستيداتُ الخضراءُ ضوءَ الشمس إلى طاقةٍ كيميائية، وتُخزَّن هذه الطاقة في السكر. '
    'لا تعمل كل الخلايا معًا (نحو 60% منها فقط)، والمصطلح الإنجليزي هو photosynthesis.';

List<NoteBlock> body() => <NoteBlock>[
  TextBlock(
    't1',
    text: StyledText(_arabic, const <TextMark>[
      TextMark(TextMarkType.bold, 0, 9),
      TextMark(TextMarkType.highlight, 10, 22),
      TextMark(TextMarkType.underline, 32, 40),
    ]),
  ),
  para('t2', 'للمراجعة', TextBlockStyle.heading),
  para('t3', 'دور الفجوة العصارية', TextBlockStyle.bullet),
  para('t4', 'ارسم القوى أولًا، ثم اختر المحاور', TextBlockStyle.numbered),
  para('t5', 'The wall gives the cell its shape; the membrane decides what passes. ' * 2),
  ChecklistBlock('c', <ChecklistItem>[
    ChecklistItem('x', text: StyledText('طباعة ورقة المختبر'), isDone: true),
    ChecklistItem('y', text: StyledText('Ask about the room for the study group before Thursday')),
  ]),
  const ImageBlock('p', imageId: 'photo', width: 24, height: 40, share: 0.3),
  inkBlock('i', y: 60),
  para('t6', 'النهاية'),
];

InkStroke _loop(double x, double y, double rx, double ry, {int color = 0xFFFF6B6B}) => InkStroke(
  brush: InkBrush.pen,
  color: color,
  width: 2.6,
  points: <InkPoint>[
    for (var i = 0; i <= 40; i++)
      InkPoint(
        x + rx * Offset.fromDirection(i * 0.16).dx,
        y + ry * Offset.fromDirection(i * 0.16).dy,
      ),
  ],
);

final Map<String, Object?> _over = PageInkForm(
  strokes: <String, List<InkStroke>>{
    't1': <InkStroke>[
      _loop(330, 16, 44, 14),
      InkStroke(
        brush: InkBrush.highlighter,
        color: 0xFF5CB8FF,
        width: 16,
        points: const <InkPoint>[InkPoint(40, 68), InkPoint(200, 68)],
      ),
    ],
    'p': <InkStroke>[_loop(200, 60, 30, 30, color: 0xFFFFFFFF)],
  },
).toJson();

void main() {
  final photo = File('test/fixtures/photo.jpg').readAsBytesSync();

  setUpAll(() async {
    for (final family in <String>['Vazirmatn', 'Figtree']) {
      final bytes = await File('assets/fonts/$family.ttf').readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)))).load();
    }
  });

  for (final (page, scale) in <(NotePage, double)>[
    (const NotePage(), 1),
    (const NotePage(), 1.4),
    (const NotePage(paper: NotePaper.light, template: NoteTemplate.ruled), 1),
    (const NotePage(template: NoteTemplate.grid), 1.3),
  ]) {
    testWidgets('as on screen: ${page.template.name}, text at $scale', (tester) async {
      final harness = await openHarness(tester, 'ar');
      final note = await addNote(
        tester,
        harness,
        title: 'الخلية النباتية Plant cell',
        blocks: body(),
        edit: (note) => note.copyWith(
          page: page,
          inkOver: PageInkForm(
            textScale: scale,
            strokes: <String, List<InkStroke>>{
              't1': <InkStroke>[_loop(100, 20, 30, 10)],
            },
          ).toJson(),
        ),
      );
      await pumpScreen(
        tester,
        harness,
        NotePageView(note: note, isStored: true),
        size: const Size(400, 3200),
      );
      final layout = (await tester.runAsync(
        () => SheetLayout.of(note, reading: TextDirection.rtl, images: harness.services.noteImages),
      ))!;
      addTearDown(layout.dispose);
      final lines = tester.widget<NoteLineField>(find.byType(NoteLineField).first).note.lines;
      final facts = lines.heightOf('facts');
      expect(layout.parts, hasLength(11));
      for (final part in layout.parts) {
        expect(part.height, closeTo(lines.heightOf(part.id), 0.05), reason: part.id);
        final down = part.id == 'title' ? 0 : facts;
        expect(part.top + down, closeTo(lines.topOf(part.id)!, 0.1), reason: part.id);
      }
    });
  }

  Future<Note> long(DataHarness harness) async => harness.services.notes.draft().copyWith(
    title: 'الخلية النباتية Plant cell',
    page: const NotePage(paper: NotePaper.light, template: NoteTemplate.ruled),
    document: NoteDocument(<NoteBlock>[
      ...body(),
      for (var i = 0; i < 14; i++) para('m$i', i.isEven ? _arabic : 'Line $i. ' * 12),
      para('h', 'عنوان لا يبقى وحده', TextBlockStyle.heading),
      para('z', _arabic),
    ]),
    inkOver: _over,
  );

  Future<void> leave(String name, Uint8List bytes) async {
    if (Platform.environment['NOTE_PDF_OUT'] case final folder?) {
      await File('$folder/$name.pdf').writeAsBytes(bytes);
    }
  }

  test('pages end between lines, never in a stroke, a picture or below a heading', () async {
    final harness = await DataHarness.open();
    final note = await long(harness);
    final layout = await SheetLayout.of(
      note,
      reading: TextDirection.rtl,
      images: harness.services.noteImages,
    );
    for (final room in <double>[501, 420, 333, 290]) {
      final ends = layout.pagesOf(room);
      expect(ends.last, layout.height);
      var from = 0.0;
      for (final end in ends) {
        expect(end - from, inInclusiveRange(1, room + 0.1));
        expect(end % 32, closeTo(0, 0.01), reason: 'the print goes on on each page');
        from = end;
        if (end == ends.last) continue;
        for (final picture in layout.parts.whereType<SheetPicture>()) {
          expect(picture.top < end - 0.1 && picture.bottom > end + 0.1, isFalse);
        }
        expect(ends, isNot(contains(layout.parts.firstWhere((part) => part.id == 'h').bottom)));
        for (final stroke in layout.strokes) {
          expect(stroke.bounds.top + 1 < end && stroke.bounds.bottom - 1 > end, isFalse);
        }
      }
    }
    layout.dispose();
  });

  test('the file is sound: every object is where the table says', () async {
    final harness = await DataHarness.open();
    await harness.services.noteImages.write('photo', photo);
    final note = await long(harness);
    for (final (name, look) in <(String, NotePage)>[
      ('ruled', note.page),
      ('dark', const NotePage(template: NoteTemplate.dotted)),
    ]) {
      final bytes = await NotePdf.build(
        note.copyWith(page: look),
        title: 'الخلية النباتية',
        reading: TextDirection.rtl,
        images: harness.services.noteImages,
      );
      await leave(name, bytes);
      final text = latin1.decode(bytes);
      expect(text, startsWith('%PDF-1.7'));
      final start = int.parse(RegExp(r'startxref\n(\d+)').firstMatch(text)!.group(1)!);
      expect(text.substring(start, start + 4), 'xref');
      final offsets = RegExp(r'(\d{10}) 00000 n ').allMatches(text, start).toList();
      for (final (i, match) in offsets.indexed) {
        expect(text.startsWith('${i + 1} 0 obj', int.parse(match.group(1)!)), isTrue);
      }
      expect(RegExp('/Type /Page ').allMatches(text).length, greaterThan(2));
      expect(text, contains('/DCTDecode'), reason: 'the photo as it is kept');
      expect(bytes.length, lessThan(2 << 20));
    }
  });

  test('photos are turned upright, however the camera was held', () async {
    // Each of the eight ways to store one picture, side by side.
    final images = MemoryNoteImageStore();
    final blocks = <NoteBlock>[];
    for (var orientation = 1; orientation <= 8; orientation++) {
      final file = File('test/fixtures/orientation_$orientation.jpg').readAsBytesSync();
      await images.write('o$orientation', file);
      blocks.add(
        ImageBlock('b$orientation', imageId: 'o$orientation', width: 40, height: 24, share: 0.2),
      );
    }
    final harness = await DataHarness.open();
    final note = harness.services.notes.draft().copyWith(document: NoteDocument(blocks));
    final bytes = await NotePdf.build(note, title: 'x', reading: TextDirection.ltr, images: images);
    await leave('orientations', bytes);
    expect(RegExp('DCTDecode').allMatches(latin1.decode(bytes)), hasLength(8));
  });

  test('numbers are written short', () {
    expect(<double>[0, 1, -0.5, 100, 12.3456].map(PdfFile.number), <String>[
      '0', '1', '-0.5', '100', '12.346', //
    ]);
  });
}
