import 'dart:math' as math;
import 'dart:ui';

import 'package:disciline/ui/ink/ink.dart';
import 'package:disciline/ui/ink/ink_live.dart';
import 'package:disciline/ui/ink/ink_outline.dart';
import 'package:disciline/ui/ink/ink_painters.dart';
import 'package:disciline/ui/ink/ink_smoother.dart';
import 'package:disciline/ui/ink/ink_tile_cache.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ink_fixtures.dart';

void main() {
  void drawStroke(Canvas canvas, InkStroke stroke) =>
      canvas.drawPath(stroke.buildOutline(), InkStyle.paintOf(stroke.brush, stroke.color));

  group('outline', () {
    test('width follows pressure', () async {
      final stroke = strokeOf(const <InkPoint>[
        InkPoint(10, 50, pressure: 0),
        InkPoint(190, 50, pressure: 1),
      ], width: 20);
      final pixels = await Pixels.of(200, 100, (canvas) => drawStroke(canvas, stroke));
      int heightAt(int x) => <int>[
        for (var y = 0; y < 100; y++)
          if (pixels.alpha(x, y) > 127) y,
      ].length;
      expect(heightAt(12), closeTo(8, 2));
      expect(heightAt(188), closeTo(32, 2));
    });

    test('tilt widens a pen and leaves a highlighter even', () {
      double half(InkBrush brush, double tilt) =>
          InkWidths.half(brush, 10, InkPoint(0, 0, tilt: tilt));
      expect(half(InkBrush.pen, 0.4), half(InkBrush.pen, 0));
      expect(half(InkBrush.pen, 1), greaterThan(half(InkBrush.pen, 0)));
      expect(half(InkBrush.highlighter, 1), 5);
    });

    test('a loop tighter than the line has no hole', () async {
      final loop = strokeOf(<InkPoint>[
        for (var i = 0; i <= 40; i++)
          InkPoint(
            50 + 7 * math.cos(i / 40 * 2 * math.pi),
            50 + 7 * math.sin(i / 40 * 2 * math.pi),
          ),
      ], width: 24);
      final pixels = await Pixels.of(100, 100, (canvas) => drawStroke(canvas, loop));
      for (var y = 0; y < 100; y++) {
        for (var x = 0; x < 100; x++) {
          final distance = Offset(x + 0.5 - 50, y + 0.5 - 50).distance;
          if (distance < 17.5) expect(pixels.alpha(x, y), 255, reason: 'hole at $x, $y');
          if (distance > 20.5) expect(pixels.alpha(x, y), 0, reason: 'ink at $x, $y');
        }
      }
    });

    test('a scribble has no gap along its points, however sharp', () {
      final random = math.Random(11);
      for (var round = 0; round < 40; round++) {
        final stroke = strokeOf(<InkPoint>[
          for (var i = 0; i < 30; i++)
            InkPoint(random.nextDouble() * 160, random.nextDouble() * 160),
        ], width: 2 + random.nextDouble() * 30);
        final outline = stroke.buildOutline();
        for (final point in stroke.points) {
          final reach = InkWidths.half(stroke.brush, stroke.width, point) * 0.95;
          for (var i = 0; i < 12; i++) {
            final at =
                Offset(point.x, point.y) +
                Offset.fromDirection(i * math.pi / 6, reach * (i % 3) / 2);
            expect(outline.contains(at), isTrue, reason: 'round $round, gap at $at');
          }
        }
      }
    });

    test('a highlighter does not darken where it crosses itself', () async {
      final cross = strokeOf(
        const <InkPoint>[InkPoint(10, 50), InkPoint(90, 50), InkPoint(50, 10), InkPoint(50, 90)],
        brush: InkBrush.highlighter,
        width: 16,
      );
      final pixels = await Pixels.of(100, 100, (canvas) => drawStroke(canvas, cross));
      final expected = (255 * InkStyle.highlighterOpacity).round();
      expect(pixels.alpha(20, 50), closeTo(expected, 1));
      expect(pixels.alpha(50, 50), closeTo(expected, 1));
      for (var y = 0; y < 100; y++) {
        for (var x = 0; x < 100; x++) {
          expect(pixels.alpha(x, y), lessThanOrEqualTo(expected + 1));
        }
      }
    });

    test('white ink stays white under a highlighter', () async {
      final pixels = await Pixels.of(100, 100, (canvas) {
        drawStroke(canvas, line(10, 50, 90, 50, width: 8));
        drawStroke(
          canvas,
          line(10, 50, 90, 50, width: 30, brush: InkBrush.highlighter, color: 0xFFFFD60A),
        );
      });
      expect(pixels.at(50, 50), (255, 255, 255, 255));
      expect(pixels.at(50, 60).$1, greaterThan(pixels.at(50, 60).$3));
    });

    test('built point by point it is the same as built at once', () async {
      final random = math.Random(2);
      final points = <InkPoint>[
        for (var i = 0; i < 150; i++)
          InkPoint(
            100 + i / 3 * math.cos(i / 5),
            100 + i / 3 * math.sin(i / 5) + random.nextDouble(),
          ),
      ];
      final stroke = strokeOf(points, width: 5);
      final live = InkOutlineBuilder(brush: InkBrush.pen, width: 5);
      for (final point in stroke.points) {
        live
          ..add(point)
          ..build(tail: const InkPoint(3, 3));
      }
      final paint = InkStyle.paintOf(InkBrush.pen, InkStyle.white);
      final a = await Pixels.of(200, 200, (canvas) => canvas.drawPath(live.build(), paint));
      final b = await Pixels.of(200, 200, (canvas) => drawStroke(canvas, stroke));
      expect(a.differenceFrom(b), 0);
    });
  });

  group('smoothing', () {
    InkLiveStroke live() => InkLiveStroke(
      brush: InkBrush.pen,
      color: InkStyle.white,
      width: 2,
      scale: 1,
      toPage: (position) => position,
      precise: false,
    );

    test('takes the tremor out of a slow line', () {
      final random = math.Random(8);
      final smoother = InkSmoother(precise: false);
      var before = 0.0, after = 0.0;
      for (var i = 0; i < 200; i++) {
        final noise = random.nextDouble() * 2 - 1;
        final point = smoother.add(
          InkSample(Offset(i * 0.4, 50 + noise), Duration(milliseconds: i * 8)),
        );
        before += noise * noise;
        after += (point.y - 50) * (point.y - 50);
      }
      expect(after, lessThan(before / 4));
    });

    test('trails a fast hand by little, and the tip not at all', () {
      final stroke = live();
      final smoother = InkSmoother(precise: false);
      late InkPoint point;
      for (var i = 0; i <= 40; i++) {
        final sample = InkSample(Offset(i * 12.0, 30), Duration(milliseconds: i * 8));
        point = smoother.add(sample);
        stroke.add(sample);
      }
      expect(point.x, greaterThan(480 - 6));
      expect(stroke.path.getBounds().right, greaterThanOrEqualTo(480));
      expect(stroke.finish().right, closeTo(480, 0.05));
    });

    test('a quick line is thinner than a slow one', () {
      double pressureAt(double speed) {
        final smoother = InkSmoother(precise: false);
        late InkPoint point;
        for (var i = 0; i < 60; i++) {
          point = smoother.add(InkSample(Offset(i * speed, 0), Duration(milliseconds: i * 8)));
        }
        return point.pressure;
      }

      expect(pressureAt(16), lessThan(pressureAt(0.5) - 0.1));
    });

    test('copes with readings that share a time stamp', () {
      final smoother = InkSmoother(precise: true);
      for (var i = 0; i < 10; i++) {
        final point = smoother.add(InkSample(Offset(i * 3.0, 0), Duration.zero, pressure: 0.5));
        expect(point.x.isFinite && point.pressure.isFinite, isTrue);
      }
    });

    test('a tap leaves a dot', () {
      final stroke = live()..add(const InkSample(Offset(5, 5), Duration.zero));
      expect(stroke.finish().length, 1);
      expect(stroke.path.getBounds().center, const Offset(5, 5));
    });
  });

  group('tiles', () {
    final random = math.Random(5);
    InkStroke squiggle() {
      final x = random.nextDouble() * 360, y = random.nextDouble() * 760;
      return strokeOf(<InkPoint>[
        for (var i = 0; i < 20; i++) InkPoint(x + i * 2, y + 8 * math.sin(i / 2)),
      ]);
    }

    InkViewport viewportOf(Size view) => InkViewport(page: const Size(400, 800))..layout(view);

    Future<Pixels> paintWith(InkTileCache cache, InkViewport viewport) =>
        Pixels.of(viewport.view.width.toInt(), viewport.view.height.toInt(), (canvas) {
          while (!cache.paint(
            canvas,
            viewport: viewport,
            offset: inkPageOffset(viewport, 1),
            devicePixelRatio: 1,
          )) {
            canvas.drawColor(const Color(0x00000000), BlendMode.src);
          }
        });

    Future<Pixels> paintPlainly(List<InkStroke> strokes, InkViewport viewport) =>
        Pixels.of(viewport.view.width.toInt(), viewport.view.height.toInt(), (canvas) {
          final offset = inkPageOffset(viewport, 1);
          canvas
            ..translate(offset.dx, offset.dy)
            ..scale(viewport.scale);
          for (final stroke in strokes) {
            drawStroke(canvas, stroke);
          }
        });

    test('show what drawing directly shows, before and after an edit', () async {
      final viewport = viewportOf(const Size(400, 800));
      final cache = InkTileCache();
      var strokes = <InkStroke>[for (var i = 0; i < 60; i++) squiggle()];
      cache.update(strokes);
      var plain = await paintPlainly(strokes, viewport);
      expect((await paintWith(cache, viewport)).differenceFrom(plain), lessThan(16));

      strokes = <InkStroke>[...strokes.skip(3), squiggle()];
      cache.update(strokes);
      plain = await paintPlainly(strokes, viewport);
      expect((await paintWith(cache, viewport)).differenceFrom(plain), lessThan(16));
      cache.clear();
      expect(cache.bytes, 0);
    });

    test('a frame that makes too many pictures draws the rest directly', () async {
      final viewport = viewportOf(const Size(400, 800))..zoomBy(3, Offset.zero);
      final strokes = <InkStroke>[for (var i = 0; i < 60; i++) squiggle()];
      final cache = InkTileCache(buildsPerPaint: 1)..update(strokes);
      late bool complete;
      final first = await Pixels.of(400, 800, (canvas) {
        complete = cache.paint(
          canvas,
          viewport: viewport,
          offset: inkPageOffset(viewport, 1),
          devicePixelRatio: 1,
        );
      });
      expect(complete, isFalse);
      final plain = await paintPlainly(strokes, viewport);
      // Pictures are scaled at this zoom, so edges differ, but none is missing.
      for (var y = 0; y < 800; y += 3) {
        for (var x = 0; x < 400; x += 3) {
          if (plain.alpha(x, y) == 255) expect(first.alpha(x, y), greaterThan(90));
        }
      }
      cache.clear();
    });

    test('memory stays bounded while the page is roamed at every zoom', () {
      const bound = 6 * InkTileCache.bytesPerTile;
      final viewport = viewportOf(const Size(400, 800));
      final cache = InkTileCache(maxBytes: bound)
        ..update(<InkStroke>[for (var i = 0; i < 200; i++) squiggle()]);
      for (var i = 0; i < 40; i++) {
        final recorder = PictureRecorder();
        viewport
          ..zoomBy(i.isEven ? 1.6 : 0.8, const Offset(200, 300))
          ..panBy(Offset(-50, -i * 40.0));
        cache.paint(
          Canvas(recorder),
          viewport: viewport,
          offset: inkPageOffset(viewport, 1),
          devicePixelRatio: 1,
        );
        recorder.endRecording().dispose();
        expect(cache.bytes, lessThanOrEqualTo(bound));
      }
      expect(cache.bytes, greaterThan(0));
      cache.clear();
    });
  });
}
