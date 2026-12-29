// Ink over the text of a note: what it stands on, and that it stays there.

import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_page.dart';
import 'package:disciline/features/notes/editor/note_page_view.dart';
import 'package:disciline/features/notes/logic/note_editor_controller.dart';
import 'package:disciline/features/notes/logic/page_ink.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Ink over a page: one short line on each of [ids], [y] units below its top.
Map<String, Object?> inkOn(Map<String, double> ids) => PageInkForm(
  strokes: <String, List<InkStroke>>{
    for (final MapEntry(key: id, value: y) in ids.entries)
      id: <InkStroke>[
        InkStroke(
          brush: InkBrush.pen,
          color: 0xFFFF6B6B,
          width: 3,
          points: <InkPoint>[InkPoint(30, y), InkPoint(120, y)],
        ),
      ],
  },
).toJson();

void main() {
  late DataHarness harness;

  Future<Note> show(
    WidgetTester tester,
    Note note, {
    Size size = const Size(400, 860),
    double textScale = 1,
    bool draws = false,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(
      tester,
      harness,
      NotePageView(
        key: ValueKey<Object>((size, textScale, note.id)),
        note: note,
        isStored: true,
        draws: draws,
      ),
      size: size,
    );
    await settle(tester);
    return note;
  }

  InkCanvas over(WidgetTester tester) => tester.widget<InkCanvas>(
    find.byWidgetPredicate((widget) => widget is InkCanvas && widget.moves != null),
  );

  /// The strokes over the page, where they are on the screen now.
  List<double> onScreen(WidgetTester tester) {
    final canvas = over(tester);
    final box = tester.renderObject<RenderBox>(find.byWidget(canvas));
    final ink = canvas.controller;
    return <double>[
      for (final stroke in ink.shownStrokes)
        box.localToGlobal(ink.viewport.toView(Offset(0, stroke.top))).dy,
    ];
  }

  double topOf(WidgetTester tester, String text) => tester.getTopLeft(lineOf(text)).dy;

  Future<Note> stored(
    WidgetTester tester, {
    required List<NoteBlock> blocks,
    Map<String, Object?> ink = const <String, Object?>{},
    NotePage page = const NotePage(),
  }) async {
    harness = await openHarness(tester, 'en');
    return addNote(
      tester,
      harness,
      title: 'Title',
      blocks: blocks,
      edit: (note) => note.copyWith(inkOver: ink, page: page),
    );
  }

  testWidgets('a finger with the pen draws over the text, and it is stored with its line', (
    tester,
  ) async {
    final note = await stored(
      tester,
      blocks: <NoteBlock>[para('a', 'first line'), para('b', 'second line')],
    );
    await show(tester, note, draws: true);
    final line = tester.getRect(fields.at(2));
    final gesture = await tester.startGesture(line.centerLeft + const Offset(10, 0));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(60, 2));
    await gesture.up();
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    final kept = (await storedNotes(tester, harness)).single;
    final form = PageInkForm.fromJson(kept.inkOver);
    expect(form.strokes.keys, <String>['b']);
    expect(form.strokes['b']!.single.top, inInclusiveRange(5, 30));
    expect(lineOf('first line'), findsOneWidget, reason: 'the text is as it was');
  });

  testWidgets('ink goes with its line when the text above grows and shrinks', (tester) async {
    final note = await stored(
      tester,
      blocks: <NoteBlock>[para('a', 'above'), para('b', 'marked')],
      ink: inkOn(<String, double>{'b': 20}),
    );
    await show(tester, note);
    double gap() => onScreen(tester).single - topOf(tester, 'marked');
    final before = gap(), top = topOf(tester, 'marked');
    expect(before, closeTo(17.5, 1.5));
    await typeIn(tester, 1, 'above and ' * 20);
    // In the very frame in which the text moved.
    expect(topOf(tester, 'marked'), greaterThan(top + 40));
    expect(gap(), closeTo(before, 0.1));
    await tester.pump();
    expect(gap(), closeTo(before, 0.1));
    await typeIn(tester, 1, '');
    await tester.pump();
    expect(topOf(tester, 'marked'), closeTo(top, 0.1));
    expect(gap(), closeTo(before, 0.1));
  });

  testWidgets('lines break alike under the ink at every width and text size', (tester) async {
    final text = 'A paragraph long enough to break into several lines on a phone. ' * 4;
    final note = await stored(
      tester,
      blocks: <NoteBlock>[para('a', text), para('b', 'marked')],
      ink: inkOn(<String, double>{'a': 70, 'b': 12}),
    );
    final seen = <double>[];
    for (final (size, scale) in <(Size, double)>[
      (const Size(400, 860), 1.0),
      (const Size(360, 740), 1.0),
      (const Size(390, 844), 1.6),
      (const Size(1280, 800), 1.0),
    ]) {
      await show(tester, note, size: size, textScale: scale);
      final long = tester.getRect(lineOf(text));
      final width = size.width > 560 ? 560 : size.width;
      seen.add(long.height / width);
      final marks = onScreen(tester);
      expect((marks.first - long.top) / width, closeTo(67.5 / 400, 0.003), reason: '$size $scale');
      expect((marks.last - topOf(tester, 'marked')) / width, closeTo(9 / 400, 0.004));
      await tester.pumpWidget(const SizedBox());
    }
    for (final height in seen) {
      expect(height, closeTo(seen.first, 0.001));
    }
  });

  testWidgets('scrolling carries the ink, and a stylus draws while a finger scrolls', (
    tester,
  ) async {
    final note = await stored(
      tester,
      blocks: <NoteBlock>[for (var i = 0; i < 60; i++) para('l$i', 'line $i')],
      ink: inkOn(<String, double>{'l4': 10, 'l50': 10}),
    );
    await show(tester, note);
    final before = onScreen(tester).first - topOf(tester, 'line 4');
    await tester.drag(lineOf('line 8'), const Offset(0, -60));
    await tester.pump();
    expect(onScreen(tester).first - topOf(tester, 'line 4'), closeTo(before, 0.1));

    final at = tester.getCenter(lineOf('line 12'));
    final pen = await tester.startGesture(at, kind: PointerDeviceKind.stylus);
    await pen.moveBy(const Offset(0, 50));
    await tester.pump();
    await pen.moveBy(const Offset(0, 50));
    await pen.up();
    await settle(tester);
    expect(over(tester).controller.document.value.strokes, hasLength(3));
    // Long after the pen: a touch right beside it would be a palm.
    var now = const Duration(seconds: 5);
    Future<void> swipe(double by) async {
      now += const Duration(seconds: 1);
      final finger = await tester.createGesture();
      await finger.down(const Offset(200, 500), timeStamp: now);
      for (var i = 0; i < 10; i++) {
        now += const Duration(milliseconds: 16);
        await finger.moveBy(Offset(0, by / 10), timeStamp: now);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up(timeStamp: now);
    }

    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final offset = position.pixels;
    await tester.pump(const Duration(seconds: 1));
    await swipe(-200);
    await settle(tester);
    expect(over(tester).controller.document.value.strokes, hasLength(3));
    expect(position.pixels, greaterThan(offset));
    // Far down, ink on a line that was never on screen before is in its place.
    for (var i = 0; i < 20 && lineOf('line 50').evaluate().isEmpty; i++) {
      await swipe(-120);
      await settle(tester);
    }
    expect(onScreen(tester)[1] - topOf(tester, 'line 50'), closeTo(before, 0.1));
  });

  testWidgets('the lasso moves ink over the text to another line, which then carries it', (
    tester,
  ) async {
    final note = await stored(
      tester,
      blocks: <NoteBlock>[for (var i = 0; i < 12; i++) para('l$i', 'line $i')],
      ink: inkOn(<String, double>{'l2': 12}),
    );
    await show(tester, note, draws: true);
    await tester.tap(find.bySemanticsLabel('Select ink'));
    await settle(tester);
    expect(find.text('Circle the ink to select it'), findsOneWidget);
    // A tap on the ink is enough.
    final y = onScreen(tester).single;
    await tester.tapAt(Offset(70, y));
    await settle(tester);
    expect(find.bySemanticsLabel('Copy'), findsOneWidget);
    final hand = await tester.startGesture(Offset(70, y));
    final by = topOf(tester, 'line 7') - topOf(tester, 'line 2');
    await hand.moveBy(Offset(0, by / 2));
    await tester.pump();
    await hand.moveBy(Offset(0, by / 2));
    await hand.up();
    await settle(tester);
    final strokes = over(tester).controller.document.value.strokes;
    expect(strokes.single.anchor, 'l7');
    expect(strokes.single.fromAnchor.top, closeTo(12, 0.6));
    await tester.tap(find.bySemanticsLabel('Copy'));
    await tester.tap(find.bySemanticsLabel('Delete'));
    await settle(tester);
    expect(over(tester).controller.document.value.strokes, isEmpty);
    await tester.tap(find.bySemanticsLabel('Paste'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Undo'));
    await tester.tap(find.bySemanticsLabel('Undo'));
    await settle(tester);
    expect(over(tester).controller.document.value.strokes.single.anchor, 'l7');
  });

  group('without a screen', () {
    late NoteEditorController note;

    setUp(() async => harness = await DataHarness.open());

    Future<void> open(List<NoteBlock> blocks, Map<String, Object?> ink) async {
      final draft = harness.services.notes.draft();
      note = NoteEditorController(
        harness.services,
        draft.copyWith(document: draft.document, inkOver: ink).copyWith(document: noteOf(blocks)),
        isStored: false,
      );
      addTearDown(note.dispose);
    }

    Set<String> anchors() => <String>{for (final stroke in note.over.strokes) stroke.anchor!};

    test('ink finds a new hold when its line goes, and undo gives the old one back', () async {
      await open(<NoteBlock>[
        para('a', 'one'),
        para('b', ''),
        para('c', 'three'),
      ], inkOn(<String, double>{'c': 10}));
      final before = note.over.toJson();
      note
        ..focus('c', 0)
        ..typed('c', 'three');
      // The empty line above took the words in, and their ink with them.
      expect(note.document.blocks, hasLength(2));
      expect(anchors(), <String>{'b'});
      expect(note.over.strokes.single.fromAnchor.top, 10);
      note
        ..focus('b', 0)
        ..typed('b', 'three');
      expect(anchors(), <String>{'a'});
      note
        ..undo()
        ..undo();
      expect(note.over.toJson(), before);
      note
        ..redo()
        ..redo();
      expect(anchors(), <String>{'a'});
    });

    test('turning a line into an item and back keeps its ink', () async {
      await open(<NoteBlock>[para('a', 'one')], inkOn(<String, double>{'a': 10}));
      note
        ..focus('a')
        ..toggleChecklist();
      expect(anchors(), <String>{note.currentLine!});
      note.toggleChecklist();
      expect(anchors(), <String>{note.currentLine!});
      expect(note.over.strokes.single.fromAnchor.top, 10);
    });

    test('ink of a newer version is kept as it is', () async {
      const newer = <String, Object?>{'v': 9, 'x': 1};
      await open(<NoteBlock>[para('a', 'one')], newer);
      expect(note.over.isUnreadable, isTrue);
      expect(note.over.toJson(), newer);
    });

    test('one undo over ink and text', () async {
      await open(<NoteBlock>[para('a', 'one'), para('b', 'two')], const <String, Object?>{});
      final ink = note.over.ink;
      void draw(double y) => ink.paste(<InkStroke>[
        InkStroke(
          brush: InkBrush.pen,
          color: 0xFFFFFFFF,
          width: 2,
          points: const <InkPoint>[InkPoint(10, 10), InkPoint(50, 10)],
        ),
      ], Offset(100, y));
      draw(90);
      note.typed('a', 'one more');
      draw(60);
      expect(note.over.strokes, hasLength(2));
      note.undo();
      expect(note.over.strokes, hasLength(1));
      note.undo();
      expect(note.document.plainText, 'one\ntwo');
      note.undo();
      expect(note.over.isEmpty, isTrue);
      note
        ..redo()
        ..redo()
        ..redo();
      expect(note.over.strokes, hasLength(2));
      expect(note.canRedo, isFalse);
    });
  });
}
