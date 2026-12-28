import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ink_fixtures.dart';

const Key _canvas = Key('canvas');

void main() {
  late InkController ink;

  setUp(() {
    ink = InkController(document: InkDocument(pageWidth: 400, pageHeight: 400));
  });
  tearDown(() => ink.dispose());

  // The canvas sits at (200, 100), 400 by 400, so one page unit is a pixel.
  Future<void> pumpCanvas(WidgetTester tester, {MotionPolicy policy = MotionPolicy.full}) =>
      tester.pumpWidget(
        MotionPolicyScope(
          policy: policy,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox.square(
                dimension: 400,
                child: RepaintBoundary(
                  key: _canvas,
                  child: InkCanvas(controller: ink, semanticLabel: 'Drawing'),
                ),
              ),
            ),
          ),
        ),
      );

  Offset on(double x, double y) => Offset(200 + x, 100 + y);

  Future<void> sweep(
    WidgetTester tester,
    Offset from,
    Offset to, {
    PointerDeviceKind kind = PointerDeviceKind.touch,
    int buttons = kPrimaryButton,
  }) async {
    final gesture = await tester.startGesture(from, kind: kind, buttons: buttons);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(
        Offset.lerp(from, to, i / 10)!,
        timeStamp: Duration(milliseconds: i * 8),
      );
    }
    await gesture.up(timeStamp: const Duration(milliseconds: 90));
    await tester.pump();
  }

  List<InkStroke> strokes() => ink.document.value.strokes;

  Future<Pixels> pixels(WidgetTester tester) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_canvas));
    return (await tester.runAsync(() async => Pixels.fromImage(await boundary.toImage())))!;
  }

  testWidgets('a finger draws, and the stroke shows at once and stays', (tester) async {
    await pumpCanvas(tester);
    final gesture = await tester.startGesture(on(50, 100));
    await gesture.moveTo(on(200, 100));
    await tester.pump();
    expect((await pixels(tester)).at(120, 100), (255, 255, 255, 255));
    expect(strokes(), isEmpty);
    await gesture.up();
    await tester.pump();
    expect(strokes().single.right, closeTo(200, 0.1));
    expect(strokes().single.color, 0xFFFFFFFF);
    final after = await pixels(tester);
    expect(after.at(120, 100), (255, 255, 255, 255));
    expect(after.at(120, 140), (0, 0, 0, 255));
  });

  testWidgets('undo, redo and clear, each one step', (tester) async {
    await pumpCanvas(tester);
    var notified = 0;
    ink.addListener(() => notified++);
    await sweep(tester, on(50, 100), on(200, 100));
    expect(notified, 1, reason: 'a moving pen does not notify');
    await sweep(tester, on(50, 200), on(200, 200));
    ink.clear();
    expect(strokes(), isEmpty);
    ink.undo();
    expect(strokes(), hasLength(2));
    ink.undo();
    await tester.pump();
    expect(strokes(), hasLength(1));
    expect((await pixels(tester)).at(120, 200), (0, 0, 0, 255));
    ink.redo();
    expect(strokes(), hasLength(2));
    expect(ink.canRedo, isTrue);
  });

  testWidgets('erasing is one undoable step in both modes', (tester) async {
    ink.load(ink.document.value.copyWith(strokes: <InkStroke>[line(50, 100, 350, 100)]));
    await pumpCanvas(tester);
    ink.tool = InkTool.eraser;
    await sweep(tester, on(200, 50), on(200, 150));
    expect(strokes(), hasLength(2));
    ink.undo();
    expect(strokes(), hasLength(1));
    expect(ink.canUndo, isFalse);
    ink.eraserMode = InkEraserMode.stroke;
    await sweep(tester, on(200, 50), on(200, 150));
    expect(strokes(), isEmpty);
  });

  testWidgets('once a stylus is seen, a finger no longer draws', (tester) async {
    await pumpCanvas(tester);
    await sweep(tester, on(50, 100), on(200, 100), kind: PointerDeviceKind.stylus);
    expect(ink.stylusSeen, isTrue);
    await tester.pump(const Duration(seconds: 2));
    final late = await tester.createGesture();
    await late.down(on(50, 200), timeStamp: const Duration(seconds: 3));
    await late.moveTo(on(200, 200), timeStamp: const Duration(seconds: 4));
    await late.up(timeStamp: const Duration(seconds: 4));
    expect(strokes(), hasLength(1));
    ink.fingerMode = InkFingerMode.draw;
    final drawn = await tester.createGesture();
    await drawn.down(on(50, 200), timeStamp: const Duration(seconds: 5));
    await drawn.moveTo(on(200, 200), timeStamp: const Duration(seconds: 6));
    await drawn.up(timeStamp: const Duration(seconds: 6));
    expect(strokes(), hasLength(2));
  });

  testWidgets('a palm neither draws nor disturbs the pen', (tester) async {
    await pumpCanvas(tester);
    ink.fingerMode = InkFingerMode.draw;
    // The palm lands first and starts a mark; the pen ends it.
    final palm = await tester.startGesture(on(300, 300), pointer: 1);
    await palm.moveTo(on(310, 330));
    final pen = await tester.startGesture(on(50, 100), pointer: 2, kind: PointerDeviceKind.stylus);
    await palm.moveTo(on(330, 350));
    final knuckle = await tester.startGesture(on(350, 300), pointer: 3);
    await pen.moveTo(on(200, 100));
    await knuckle.moveTo(on(380, 320));
    await pen.up();
    await palm.up();
    await knuckle.up();
    await tester.pump();
    expect(strokes().single.bottom, closeTo(100, 0.1));
    expect(ink.viewport.zoom, 1);
  });

  testWidgets('the eraser end of a stylus erases whatever the tool', (tester) async {
    ink.load(ink.document.value.copyWith(strokes: <InkStroke>[line(50, 100, 350, 100)]));
    await pumpCanvas(tester);
    await sweep(tester, on(200, 50), on(200, 150), kind: PointerDeviceKind.invertedStylus);
    expect(strokes(), hasLength(2));
    expect(ink.tool, InkTool.pen);
  });

  testWidgets('pressure and tilt of a stylus are kept', (tester) async {
    await pumpCanvas(tester);
    PointerEvent at(double x, double pressure, int ms, {bool down = false}) {
      final time = Duration(milliseconds: ms);
      return down
          ? PointerDownEvent(
              pointer: 9,
              kind: PointerDeviceKind.stylus,
              position: on(x, 100),
              pressure: pressure,
              pressureMin: 0,
              tilt: math.pi / 4,
              timeStamp: time,
            )
          : PointerMoveEvent(
              pointer: 9,
              kind: PointerDeviceKind.stylus,
              position: on(x, 100),
              pressure: pressure,
              pressureMin: 0,
              tilt: math.pi / 4,
              timeStamp: time,
            );
    }

    await tester.sendEventToBinding(at(50, 0.1, 0, down: true));
    for (var i = 1; i <= 40; i++) {
      await tester.sendEventToBinding(at(50 + i * 5, 0.1 + i * 0.02, i * 8));
    }
    await tester.sendEventToBinding(
      PointerUpEvent(pointer: 9, kind: PointerDeviceKind.stylus, position: on(250, 100)),
    );
    final points = strokes().single.points.toList();
    expect(points.first.pressure, closeTo(0.1, 0.01));
    expect(points.last.pressure, greaterThan(0.75));
    expect(points.first.tilt, closeTo(0.5, 0.05));
  });

  testWidgets('two fingers pinch, taking back a mark just begun', (tester) async {
    await pumpCanvas(tester);
    final a = await tester.startGesture(on(150, 200), pointer: 1);
    await a.moveTo(on(147, 200));
    final b = await tester.startGesture(on(253, 200), pointer: 2);
    expect(ink.isInteracting, isFalse);
    await a.moveTo(on(94, 200));
    await b.moveTo(on(306, 200));
    expect(ink.viewport.zoom, closeTo(2, 0.01));
    expect(ink.viewport.toPage(const Offset(200, 200)).dx, closeTo(200, 0.5));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(strokes(), isEmpty);
    expect(ink.canUndo, isFalse);
    expect(ink.viewport.isMoving, isFalse);
    // Ink lands where the pen is, zoomed or not.
    final at = ink.viewport.toPage(const Offset(100, 100));
    await sweep(tester, on(100, 100), on(200, 100));
    expect(strokes().single.pointAt(0).x, closeTo(at.dx, 0.05));
  });

  testWidgets('past its limits the view gives, then springs back', (tester) async {
    for (final policy in <MotionPolicy>[MotionPolicy.full, MotionPolicy.minimal]) {
      ink.viewport.reset();
      await pumpCanvas(tester, policy: policy);
      final a = await tester.startGesture(on(100, 200), pointer: 1);
      final b = await tester.startGesture(on(300, 200), pointer: 2);
      await a.moveTo(on(170, 230));
      await b.moveTo(on(230, 230));
      expect(ink.viewport.zoom, inExclusiveRange(0.5, 1));
      await a.up();
      await b.up();
      if (policy == MotionPolicy.minimal) await tester.pump();
      if (policy != MotionPolicy.minimal) await tester.pumpAndSettle();
      expect(ink.viewport.zoom, 1);
      expect(ink.viewport.offset, Offset.zero);
      expect(ink.viewport.isMoving, isFalse);
    }
  });

  testWidgets('a flung page glides on and stops at its edge', (tester) async {
    await pumpCanvas(tester);
    ink.fingerMode = InkFingerMode.pan;
    ink.viewport.zoomBy(3, Offset.zero);
    await tester.flingFrom(on(300, 300), const Offset(-120, 0), 2500);
    final released = ink.viewport.offset.dx;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(ink.viewport.offset.dx, lessThan(released));
    await tester.pumpAndSettle();
    expect(ink.viewport.offset.dx, inInclusiveRange(-800, released));
    expect(strokes(), isEmpty);
  });

  testWidgets('a mouse draws, its other button moves, the wheel zooms', (tester) async {
    await pumpCanvas(tester);
    await sweep(tester, on(50, 100), on(200, 100), kind: PointerDeviceKind.mouse);
    expect(strokes(), hasLength(1));
    final mouse = TestPointer(7, PointerDeviceKind.mouse)..hover(on(200, 200));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(ink.viewport.zoom, closeTo(1.4, 0.01));
    final before = ink.viewport.offset;
    await sweep(
      tester,
      on(200, 200),
      on(150, 200),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    expect(ink.viewport.offset.dx, lessThan(before.dx));
    expect(strokes(), hasLength(1));
  });

  testWidgets('glideTo returns to the whole page', (tester) async {
    await pumpCanvas(tester);
    ink.viewport.zoomBy(4, const Offset(300, 300));
    ink.viewport.glideTo(1);
    await tester.pumpAndSettle();
    expect(ink.viewport.zoom, 1);
    expect(ink.viewport.offset, Offset.zero);
  });

  testWidgets('inside a list, the pen draws and an idle finger scrolls', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: ListView(
            controller: scroll,
            children: <Widget>[
              SizedBox(
                height: 800,
                child: InkCanvas(controller: ink, semanticLabel: 'Drawing'),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    );
    await sweep(tester, const Offset(400, 400), const Offset(400, 100));
    expect(scroll.offset, 0);
    expect(strokes(), hasLength(1));

    ink.fingerMode = InkFingerMode.pan;
    await sweep(tester, const Offset(400, 400), const Offset(400, 100));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(200));
    expect(strokes(), hasLength(1));
    expect(ink.viewport.zoom, 1);

    // Both fingers of a pinch are the canvas's, though the first came alone.
    scroll.jumpTo(0);
    await tester.pump();
    final a = await tester.startGesture(const Offset(300, 300), pointer: 21);
    final b = await tester.startGesture(const Offset(500, 300), pointer: 22);
    await a.moveTo(const Offset(200, 300));
    await b.moveTo(const Offset(600, 300));
    expect(ink.viewport.zoom, closeTo(2, 0.05));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
  });

  testWidgets('every background prints on the page', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(800, 600);
    addTearDown(tester.view.reset);
    await pumpCanvas(tester);
    for (final background in InkBackground.values) {
      ink.setBackground(background);
      await tester.pump();
      final page = await pixels(tester);
      var lit = 0;
      for (var y = 0; y < 400; y++) {
        for (var x = 0; x < 400; x++) {
          if (page.at(x, y).$1 > 4) lit++;
        }
      }
      expect(lit, switch (background) {
        InkBackground.plain => 0,
        InkBackground.ruled => 12 * 400,
        InkBackground.grid => 2 * 16 * 400 - 16 * 16,
        InkBackground.dotted => greaterThan(256),
      }, reason: background.name);
    }
    expect(ink.canUndo, isFalse);
  });

  testWidgets('says its label, ignores pointers when disabled, survives a swap', (tester) async {
    await pumpCanvas(tester);
    expect(find.bySemanticsLabel('Drawing'), findsOneWidget);
    final other = InkController();
    addTearDown(other.dispose);
    Widget host(InkController controller, {bool enabled = true}) => Directionality(
      textDirection: TextDirection.rtl,
      child: InkCanvas(controller: controller, semanticLabel: 'Drawing', enabled: enabled),
    );
    await tester.pumpWidget(host(ink, enabled: false));
    await sweep(tester, const Offset(300, 300), const Offset(400, 300));
    expect(strokes(), isEmpty);
    await tester.pumpWidget(host(ink));
    await tester.pumpWidget(host(other));
    await sweep(tester, const Offset(300, 300), const Offset(400, 300));
    expect(strokes(), isEmpty);
    expect(other.document.value.strokes, hasLength(1));
    tester.binding.handleAppLifecycleStateChanged(ui.AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(ui.AppLifecycleState.resumed);
    tester.binding.handleMemoryPressure();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a preview keeps the proportions of the page', (tester) async {
    final document = InkDocument(
      pageWidth: 400,
      pageHeight: 200,
      strokes: <InkStroke>[line(0, 100, 400, 100, width: 8)],
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 200,
            child: RepaintBoundary(
              key: _canvas,
              child: InkPreview(document: document, semanticLabel: 'Drawing'),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(_canvas)), const Size(200, 100));
    expect((await pixels(tester)).at(100, 50), (255, 255, 255, 255));
  });
}
