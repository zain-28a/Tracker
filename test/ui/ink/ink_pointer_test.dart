// Pointers that misbehave: taken away in mid-stroke, joined by others, or
// still down when the canvas goes.

import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ink_fixtures.dart';

void main() {
  late InkController ink;

  setUp(() => ink = InkController(document: InkDocument(pageWidth: 400, pageHeight: 400)));
  tearDown(() => ink.dispose());

  // The canvas sits at (200, 100), 400 by 400, so one page unit is a pixel.
  Widget host({bool enabled = true, bool shown = true, Key? canvasKey, WidgetBuilder? beside}) =>
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            if (beside != null) Builder(builder: beside),
            if (shown)
              Center(
                child: SizedBox.square(
                  dimension: 400,
                  child: InkCanvas(
                    key: canvasKey,
                    controller: ink,
                    semanticLabel: 'Drawing',
                    enabled: enabled,
                  ),
                ),
              ),
          ],
        ),
      );

  Offset on(double x, double y) => Offset(200 + x, 100 + y);
  List<InkStroke> strokes() => ink.document.value.strokes;

  testWidgets('a cancelled finger takes its mark back, a cancelled pen keeps it', (tester) async {
    await tester.pumpWidget(host());
    final finger = await tester.startGesture(on(50, 50));
    await finger.moveTo(on(150, 50));
    await finger.cancel();
    expect(strokes(), isEmpty);
    expect(ink.canUndo, isFalse);
    expect(ink.isInteracting, isFalse);
    expect(ink.live.stroke, isNull);

    final pen = await tester.startGesture(on(50, 90), kind: PointerDeviceKind.stylus);
    await pen.moveTo(on(150, 90));
    await pen.cancel();
    expect(strokes().single.right, closeTo(150, 0.1));
    expect(ink.isInteracting, isFalse);
  });

  testWidgets('a cancelled erasure puts everything back', (tester) async {
    final before = <InkStroke>[line(50, 100, 350, 100), line(50, 200, 350, 200)];
    ink.load(ink.document.value.copyWith(strokes: before));
    await tester.pumpWidget(host());
    ink.tool = InkTool.eraser;
    final finger = await tester.startGesture(on(200, 50));
    await finger.moveTo(on(200, 250));
    expect(strokes(), hasLength(4));
    await finger.cancel();
    expect(strokes(), before);
    expect(ink.canUndo, isFalse);
  });

  testWidgets('a second finger late in a stroke is ignored until lifted', (tester) async {
    await tester.pumpWidget(host());
    final first = await tester.createGesture(pointer: 1);
    await first.down(on(50, 50));
    await first.moveTo(on(150, 50), timeStamp: const Duration(milliseconds: 300));
    final second = await tester.createGesture(pointer: 2);
    await second.down(on(300, 300), timeStamp: const Duration(milliseconds: 310));
    await second.moveTo(on(340, 340), timeStamp: const Duration(milliseconds: 320));
    await first.moveTo(on(250, 50), timeStamp: const Duration(milliseconds: 330));
    await first.up(timeStamp: const Duration(milliseconds: 340));
    await second.moveTo(on(380, 380), timeStamp: const Duration(milliseconds: 350));
    await second.up(timeStamp: const Duration(milliseconds: 360));
    expect(strokes().single.bottom, closeTo(50, 0.1));
    expect(strokes().single.right, closeTo(250, 0.1));
    expect(ink.viewport.zoom, 1);
  });

  testWidgets('a mouse takes over from a finger that moves the page', (tester) async {
    await tester.pumpWidget(host());
    ink
      ..fingerMode = InkFingerMode.pan
      ..viewport.zoomBy(2, Offset.zero);
    final finger = await tester.startGesture(on(300, 300), pointer: 1);
    await finger.moveTo(on(250, 250));
    await finger.moveTo(on(200, 200));
    final offset = ink.viewport.offset;
    expect(offset, isNot(Offset.zero));
    final mouse = await tester.startGesture(on(50, 50), pointer: 2, kind: PointerDeviceKind.mouse);
    await mouse.moveTo(on(100, 50));
    await finger.moveTo(on(150, 150));
    await mouse.moveTo(on(150, 50));
    expect(ink.viewport.offset, offset, reason: 'the page must rest under the stroke');
    await finger.up();
    await mouse.up();
    await tester.pumpAndSettle();
    expect(strokes().single.bottom - strokes().single.top, lessThan(0.1));
    expect(ink.viewport.isMoving, isFalse);
  });

  testWidgets('a finger laid on a gliding page stops it', (tester) async {
    await tester.pumpWidget(host());
    ink
      ..fingerMode = InkFingerMode.pan
      ..viewport.zoomBy(5, Offset.zero);
    await tester.flingFrom(on(350, 200), const Offset(-120, 0), 3000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final finger = await tester.startGesture(on(200, 200), pointer: 5);
    final caught = ink.viewport.offset;
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(ink.viewport.offset, caught);
    await finger.up();
    await tester.pumpAndSettle();
    expect(ink.viewport.offset, caught);
    expect(ink.viewport.isMoving, isFalse);
  });

  testWidgets('a canvas that goes in mid-stroke leaves nothing hanging', (tester) async {
    ink.load(ink.document.value.copyWith(strokes: <InkStroke>[line(50, 100, 350, 100)]));
    // The screen around it rebuilds on the drawing, as a save indicator does.
    Widget beside(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[ink, ink.document, ink.viewport]),
      builder: (_, _) => const SizedBox(),
    );
    for (final without in <Widget>[
      host(shown: false, beside: beside),
      host(enabled: false, beside: beside),
    ]) {
      ink.tool = InkTool.eraser;
      await tester.pumpWidget(host(beside: beside));
      final finger = await tester.startGesture(on(200, 50));
      await finger.moveTo(on(200, 150));
      expect(ink.isInteracting, isTrue);
      await tester.pumpWidget(without);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(ink.isInteracting, isFalse);
      expect(ink.live.eraser, isNull);
      expect(strokes(), hasLength(1));
      await finger.up();

      // The same for a page still gliding.
      await tester.pumpWidget(host(beside: beside));
      ink
        ..fingerMode = InkFingerMode.pan
        ..viewport.zoomBy(5, Offset.zero);
      await tester.flingFrom(on(350, 200), const Offset(-120, 0), 3000);
      await tester.pump(const Duration(milliseconds: 20));
      expect(ink.viewport.isMoving, isTrue);
      await tester.pumpWidget(without);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(ink.viewport.isMoving, isFalse);
      ink
        ..fingerMode = InkFingerMode.automatic
        ..viewport.reset();
    }
  });

  testWidgets('a canvas that replaces another keeps its smooth moves', (tester) async {
    await tester.pumpWidget(host(canvasKey: const ValueKey<int>(1)));
    await tester.pumpWidget(host(canvasKey: const ValueKey<int>(2)));
    ink.viewport.zoomBy(4, Offset.zero);
    ink.viewport.glideTo(1);
    expect(ink.viewport.zoom, 4, reason: 'it glides, it does not jump');
    await tester.pumpAndSettle();
    expect(ink.viewport.zoom, 1);
  });

  testWidgets('screen and drawing may go together in mid-stroke', (tester) async {
    final own = InkController();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Owner(controller: own),
      ),
    );
    final finger = await tester.startGesture(const Offset(300, 300));
    await finger.moveTo(const Offset(400, 300));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
    await finger.up();
  });
}

/// A screen that owns its controller, as a note screen does.
class _Owner extends StatefulWidget {
  const _Owner({required this.controller});

  final InkController controller;

  @override
  State<_Owner> createState() => _OwnerState();
}

class _OwnerState extends State<_Owner> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      InkCanvas(controller: widget.controller, semanticLabel: 'Drawing');
}
