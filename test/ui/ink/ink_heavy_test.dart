// What keeps a very full page from being felt: work shared out over frames,
// stand-in pictures, and an eraser that redraws only where it rubs.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:disciline/domain/models/json.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:disciline/ui/ink/ink_outline.dart';
import 'package:disciline/ui/ink/ink_painters.dart';
import 'package:disciline/ui/ink/ink_smoother.dart';
import 'package:disciline/ui/ink/ink_tile_cache.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ink_fixtures.dart';

InkStroke _long(double y, {double phase = 0, InkBrush brush = InkBrush.pen}) => strokeOf(
  <InkPoint>[
    for (var i = 0; i <= 300; i++) InkPoint(10 + i * 1.26, y + 8 * math.sin(i / 9 + phase)),
  ],
  brush: brush,
  width: brush == InkBrush.pen ? 2.6 : 16,
);

void main() {
  test('a very full page is prepared over several frames', () {
    final viewport = InkViewport(page: const Size(400, 560))..layout(const Size(400, 560));
    addTearDown(viewport.dispose);
    final tiles = InkTileCache();
    addTearDown(tiles.clear);
    final strokes = <InkStroke>[for (var i = 0; i < 400; i++) _long(10 + i * 1.3, phase: i * 1.0)];
    tiles.update(strokes);
    var frames = 0, before = 0;
    bool frame() {
      final recorder = ui.PictureRecorder();
      final done = tiles.paint(
        Canvas(recorder),
        viewport: viewport,
        offset: Offset.zero,
        devicePixelRatio: 3,
      );
      recorder.endRecording().dispose();
      return done;
    }

    while (!frame()) {
      final made = tiles.outlineCount - before;
      expect(made * 301, lessThanOrEqualTo(InkTileCache.pointsPerPaint + 301));
      before = tiles.outlineCount;
      expect(++frames, lessThan(60));
    }
    expect(frames, greaterThan(3));
  });

  test('rubbing at a long line draws only the place again, and draws it right', () async {
    final ink = InkController(
      document: InkDocument(
        pageHeight: 400,
        strokes: <InkStroke>[
          for (var i = 0; i < 30; i++)
            _long(
              20 + i * 12,
              phase: i * 0.7,
              brush: i % 7 == 3 ? InkBrush.highlighter : InkBrush.pen,
            ),
        ],
      ),
    );
    addTearDown(ink.dispose);
    ink.viewport.layout(const Size(400, 400));
    ink
      ..tool = InkTool.eraser
      ..eraserWidth = 12;
    final tiles = InkTileCache();
    addTearDown(tiles.clear);
    Future<Pixels> shown() => Pixels.of(400, 400, (canvas) {
      tiles.update(ink.document.value.strokes, within: ink.takeErasedArea());
      while (!tiles.paint(
        canvas,
        viewport: ink.viewport,
        offset: inkPageOffset(ink.viewport, 1),
        devicePixelRatio: 1,
      )) {}
    });
    await shown();
    final random = math.Random(5);
    var clock = 0;
    for (var rub = 0; rub < 12; rub++) {
      var at = Offset(random.nextDouble() * 400, random.nextDouble() * 400);
      ink.beginStroke(InkSample(at, Duration(milliseconds: clock += 8)));
      for (var i = 0; i < 6; i++) {
        at += Offset(random.nextDouble() * 24 - 12, random.nextDouble() * 24 - 12);
        ink.extendStroke(InkSample(at, Duration(milliseconds: clock += 8)));
        tiles.strokesDrawn = 0;
        final mended = await shown();
        final fresh = await Pixels.of(400, 400, (canvas) {
          for (final stroke in ink.document.value.strokes) {
            canvas.drawPath(stroke.buildOutline(), InkStyle.paintOf(stroke.brush, stroke.color));
          }
        });
        // Points added beside a cut are rounded to a twentieth of a unit.
        expect(mended.differenceFrom(fresh), lessThan(60), reason: 'rub $rub, move $i');
        expect(tiles.strokesDrawn, lessThan(30));
      }
      ink.endStroke();
      if (rub.isOdd) {
        ink.undo();
        await shown();
      }
    }
  });

  test('reading and drawing in steps gives what doing it at once gives', () async {
    final document = InkDocument(
      strokes: <InkStroke>[
        for (var i = 0; i < 90; i++)
          _long(20 + i * 5, brush: i % 5 == 0 ? InkBrush.highlighter : InkBrush.pen),
      ],
    );
    final json = document.toJson();
    expect(InkRaster.isHeavy(json), isTrue);
    expect(InkRaster.isHeavy(InkDocument(strokes: <InkStroke>[_long(20)]).toJson()), isFalse);
    expect(await InkRaster.read(json), document);
    await expectLater(
      InkRaster.read(<String, Object?>{...json, 'v': 9}),
      throwsA(isA<ModelFormatException>()),
    );
    for (final tone in InkTone.values) {
      final picture = await InkRaster.picture(document, width: 400, tone: tone);
      expect((picture.width, picture.height), (400, 560));
      final stepped = await Pixels.fromImage(picture);
      final atOnce = await Pixels.of(400, 560, (canvas) {
        for (final stroke in document.strokes) {
          canvas.drawPath(
            stroke.buildOutline(),
            InkStyle.paintOf(stroke.brush, stroke.color, tone),
          );
        }
      });
      expect(stepped.differenceFrom(atOnce), lessThan(3));
    }
  });

  test('a stamp names the content and the paper', () {
    final one = InkDocument(strokes: <InkStroke>[_long(20)]);
    final same = InkDocument.fromJson(one.toJson());
    final other = InkDocument(strokes: <InkStroke>[_long(20.5)]);
    String stamp(InkDocument document, [InkTone tone = InkTone.dark]) =>
        InkRaster.stampOf(document.toJson(), tone);
    expect(stamp(same), stamp(one));
    expect(stamp(other), isNot(stamp(one)));
    expect(stamp(one, InkTone.light), isNot(stamp(one)));
    expect(InkRaster.stampOf(const <String, Object?>{}, InkTone.dark), isNotEmpty);
  });

  test('on white paper light ink turns dark and stays readable', () {
    double light(int color) => InkStyle.penOn(color, InkTone.light).computeLuminance();
    expect(light(InkStyle.white), lessThan(0.02));
    for (final color in InkStyle.penPalette) {
      // At least 3 to 1 against white.
      expect(1.05 / (light(color) + 0.05), greaterThan(3), reason: color.toRadixString(16));
      expect(InkStyle.penOn(color, InkTone.dark), Color(color));
    }
  });
}
