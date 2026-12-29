// A page full of writing: 1500 strokes of 100 points. What counts is how much
// is drawn again, which unlike a time is the same on every machine.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:disciline/ui/ink/ink.dart';
import 'package:disciline/ui/ink/ink_eraser.dart';
import 'package:disciline/ui/ink/ink_outline.dart';
import 'package:disciline/ui/ink/ink_painters.dart';
import 'package:disciline/ui/ink/ink_tile_cache.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ink_fixtures.dart';

void main() {
  InkStroke squiggle(math.Random random, {int points = 100, InkBrush brush = InkBrush.pen}) {
    final x = random.nextDouble() * 360, y = random.nextDouble() * 520;
    final phase = random.nextDouble() * 6;
    return strokeOf(<InkPoint>[
      for (var i = 0; i < points; i++)
        InkPoint(x + i * 35 / points, y + 10 * math.sin(i * 14 / points + phase)),
    ], brush: brush);
  }

  List<InkStroke> page() {
    final random = math.Random(3);
    return <InkStroke>[for (var i = 0; i < 1500; i++) squiggle(random)];
  }

  bool paint(InkTileCache tiles, InkViewport viewport, {double ratio = 3}) {
    final recorder = ui.PictureRecorder();
    final complete = tiles.paint(
      Canvas(recorder),
      viewport: viewport,
      offset: inkPageOffset(viewport, ratio),
      devicePixelRatio: ratio,
    );
    recorder.endRecording().dispose();
    return complete;
  }

  test('an edit on a full page draws little again', () {
    final viewport = InkViewport(page: const Size(400, 560))..layout(const Size(400, 560));
    addTearDown(viewport.dispose);
    final tiles = InkTileCache();
    addTearDown(tiles.clear);
    var strokes = page();
    tiles.update(strokes);
    while (!paint(tiles, viewport)) {}
    int cost(List<InkStroke> next) {
      strokes = next;
      tiles
        ..strokesDrawn = 0
        ..update(next);
      expect(paint(tiles, viewport), isTrue);
      return tiles.strokesDrawn;
    }

    expect(cost(strokes), 0);
    expect(cost(oneErasure(strokes)), lessThan(300), reason: 'one movement of the eraser');
    // Twelve pictures make the page; a line across it meets most of them.
    expect(cost(<InkStroke>[...strokes, line(10, 10, 390, 550)]), lessThanOrEqualTo(12));
    final short = line(100, 100, 130, 110);
    final before = strokes;
    expect(cost(<InkStroke>[...strokes, short]), 1);
    expect(cost(before), lessThan(80), reason: 'undoing a short stroke');
  });

  test('pictures that are mended show what drawing afresh shows', () async {
    final random = math.Random(8);
    final viewport = InkViewport(page: const Size(400, 560))..layout(const Size(400, 560));
    addTearDown(viewport.dispose);
    final tiles = InkTileCache();
    addTearDown(tiles.clear);
    InkStroke any() => squiggle(
      random,
      points: 24,
      brush: random.nextInt(4) == 0 ? InkBrush.highlighter : InkBrush.pen,
    );
    var strokes = <InkStroke>[for (var i = 0; i < 80; i++) any()];
    final earlier = <List<InkStroke>>[strokes];
    for (var step = 0; step < 60; step++) {
      strokes = switch (random.nextInt(6)) {
        < 2 => <InkStroke>[...strokes, any()],
        2 => earlier[random.nextInt(earlier.length)],
        3 => step % 20 == 0 ? const <InkStroke>[] : <InkStroke>[...strokes, any(), any()],
        _ => () {
          final at = Offset(random.nextDouble() * 400, random.nextDouble() * 560);
          return InkEraserSweep(
                from: at,
                to: at + const Offset(40, 9),
                radius: 9,
              ).apply(strokes, InkEraserMode.partial) ??
              strokes;
        }(),
      };
      earlier.add(strokes);
      tiles.update(strokes);
      // Several edits may come between two frames.
      if (random.nextInt(3) == 0) continue;
      final mended = await Pixels.of(400, 560, (canvas) {
        tiles.paint(canvas, viewport: viewport, offset: Offset.zero, devicePixelRatio: 1);
      });
      final fresh = await Pixels.of(400, 560, (canvas) {
        for (final stroke in strokes) {
          canvas.drawPath(stroke.buildOutline(), InkStyle.paintOf(stroke.brush, stroke.color));
        }
      });
      expect(mended.differenceFrom(fresh), lessThan(16), reason: 'step $step');
    }
  });

  testWidgets('drawing on a full page repaints the live layer alone', (tester) async {
    final ink = InkController(
      document: InkDocument(pageWidth: 400, pageHeight: 560, strokes: page()),
    );
    addTearDown(ink.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 400,
            height: 560,
            child: InkCanvas(controller: ink, semanticLabel: 'Drawing'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final painted = <Type>[];
    var builds = 0;
    debugOnProfilePaint = (object) {
      if (object is RenderCustomPaint) painted.add(object.painter.runtimeType);
    };
    debugOnRebuildDirtyWidget = (_, _) => builds++;
    final gesture = await tester.startGesture(const Offset(250, 100));
    await tester.pump();
    for (var i = 1; i <= 50; i++) {
      await gesture.moveBy(const Offset(4, 5), timeStamp: Duration(milliseconds: i * 8));
      await tester.pump(const Duration(milliseconds: 8));
    }
    final whileDrawing = List<Type>.of(painted);
    final buildsWhileDrawing = builds;
    painted.clear();
    await gesture.up();
    await tester.pump();
    debugOnProfilePaint = null;
    debugOnRebuildDirtyWidget = null;
    expect(whileDrawing.toSet(), <Type>{InkLivePainter});
    expect(whileDrawing, hasLength(51));
    expect(buildsWhileDrawing, 0);
    expect(painted, contains(InkFinishedPainter));
    expect(ink.document.value.strokes, hasLength(1501));
  });
}

/// One small movement of the eraser over the middle of the page.
List<InkStroke> oneErasure(List<InkStroke> strokes) => InkEraserSweep(
  from: const Offset(200, 280),
  to: const Offset(203, 282),
  radius: 6,
).apply(strokes, InkEraserMode.partial)!;
