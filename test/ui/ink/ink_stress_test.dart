// Attempts to break the ink model: random erasing, long random editing
// sessions, and a very long stroke.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:disciline/ui/ink/ink.dart';
import 'package:disciline/ui/ink/ink_eraser.dart';
import 'package:disciline/ui/ink/ink_outline.dart';
import 'package:disciline/ui/ink/ink_smoother.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ink_fixtures.dart';

void main() {
  Future<Pixels> drawn(Iterable<InkStroke> strokes) => Pixels.of(200, 200, (canvas) {
    for (final stroke in strokes) {
      canvas.drawPath(stroke.buildOutline(), InkStyle.paintOf(stroke.brush, stroke.color));
    }
  });

  group('partial erasing', () {
    // A quick round hand leaves points far apart; the line between them is a
    // curve, well off the straight way from point to point.
    final arc = strokeOf(<InkPoint>[
      for (var i = 0; i <= 12; i++)
        InkPoint(100 + 60 * math.cos(i * 0.5), 100 + 60 * math.sin(i * 0.5)),
    ]);

    test('leaves the rest of a quick curve as it looked', () async {
      final whole = await drawn(<InkStroke>[arc]);
      for (final share in <double>[0.05, 0.25, 0.5, 0.75, 0.95]) {
        final angle = (4 + share) * 0.5;
        final at = Offset(100 + 60 * math.cos(angle), 100 + 60 * math.sin(angle));
        final pieces = InkEraserSweep(from: at, to: at, radius: 6).cut(arc)!;
        final rest = await drawn(pieces);
        // A shift of a third of a unit counts as a change; the rounding of
        // the new points to their quanta makes up to a fifth.
        var changed = 0, left = 0;
        for (var y = 0; y < 200; y++) {
          for (var x = 0; x < 200; x++) {
            final distance = (Offset(x + 0.5, y + 0.5) - at).distance;
            final difference = (whole.alpha(x, y) - rest.alpha(x, y)).abs();
            if (distance > 6 + 2.6 + 1.5 && difference > 90) changed++;
            if (distance < 5 && rest.alpha(x, y) > 60) left++;
          }
        }
        expect(pieces, hasLength(2));
        expect(changed, 0, reason: 'ink away from the tip moved, cut at $share');
        expect(left, 0, reason: 'ink under the tip stayed, cut at $share');
      }
    });

    test('meets the curve that is seen, not the way straight through', () {
      // Halfway between two points: on the curve, then on the chord.
      const middle = 4.5 * 0.5;
      InkEraserSweep at(double radius) {
        final tip = Offset(100 + radius * math.cos(middle), 100 + radius * math.sin(middle));
        return InkEraserSweep(from: tip, to: tip, radius: 0.3);
      }

      expect(at(61.2).touches(arc), isTrue);
      expect(at(57.2).touches(arc), isFalse);
    });

    test('a resting tip settles at once, whatever it rests on', () {
      final random = math.Random(2);
      for (var n = 0; n < 3000; n++) {
        var x = 50.0, y = 50.0;
        final points = <InkPoint>[
          for (var i = 0; i < 30; i++)
            InkPoint(
              x += random.nextDouble() * 12 - 6,
              y += random.nextDouble() * 12 - 6,
              pressure: random.nextDouble(),
              tilt: n.isEven ? 0 : random.nextDouble(),
            ),
        ];
        final sweep = InkEraserSweep(
          from: const Offset(50, 50),
          to: Offset(50 + random.nextDouble() * 20, 50),
          radius: 2 + random.nextDouble() * 15,
        );
        final strokes = <InkStroke>[strokeOf(points, width: 1 + random.nextDouble() * 6)];
        final once = sweep.apply(strokes, InkEraserMode.partial);
        if (once == null) continue;
        expect(sweep.apply(once, InkEraserMode.partial), isNull, reason: 'case $n');
      }
    });

    test('copes with points that coincide', () {
      final stroke = strokeOf(const <InkPoint>[
        InkPoint(10, 50),
        InkPoint(10, 50),
        InkPoint(60, 50),
        InkPoint(60, 50),
        InkPoint(110, 80),
        InkPoint(110, 80),
      ]);
      for (var x = 5.0; x < 115; x += 2.5) {
        final at = Offset(x, x < 60 ? 50 : 50 + (x - 60) * 0.6);
        for (final piece
            in InkEraserSweep(from: at, to: at, radius: 4).cut(stroke) ?? const <InkStroke>[]) {
          expect(piece.left, greaterThanOrEqualTo(9));
          expect(piece.right, lessThanOrEqualTo(111));
        }
      }
    });
  });

  test('any mix of edits is undone and redone exactly', () {
    final random = math.Random(11);
    final ink = InkController(
      document: InkDocument(pageWidth: 400, pageHeight: 400),
      historyLimit: 1000,
    );
    addTearDown(ink.dispose);
    ink.viewport.layout(const Size(400, 400));
    var clock = 0;
    InkSample somewhere() => InkSample(
      Offset(random.nextDouble() * 400, random.nextDouble() * 400),
      Duration(milliseconds: clock += 8),
    );
    void gesture({bool cancelled = false}) {
      ink.beginStroke(somewhere());
      for (var i = 0; i < 6; i++) {
        ink.extendStroke(somewhere());
      }
      cancelled ? ink.cancelStroke() : ink.endStroke();
    }

    List<InkStroke> now() => ink.document.value.strokes;
    // What the drawing was after each edit still in the history.
    final past = <List<InkStroke>>[now()];
    var at = 0;
    for (var step = 0; step < 1200; step++) {
      switch (random.nextInt(12)) {
        case < 6:
          ink.tool = InkTool.values[random.nextInt(3)];
          ink.eraserMode = random.nextInt(4) == 0 ? InkEraserMode.stroke : InkEraserMode.partial;
          final before = now();
          gesture();
          if (!identical(before, now())) {
            past
              ..removeRange(at + 1, past.length)
              ..add(now());
            at++;
          }
        case 6:
          gesture(cancelled: true);
        case < 9:
          ink.undo();
          if (at > 0) at--;
        case < 11:
          ink.redo();
          if (at < past.length - 1) at++;
        default:
          // Undo in the middle of a gesture drops it and goes back one more.
          ink.beginStroke(somewhere());
          ink.extendStroke(somewhere());
          ink.undo();
          ink.extendStroke(somewhere());
          ink.endStroke();
          if (at > 0) at--;
      }
      expect(now(), past[at], reason: 'step $step');
      expect(ink.canUndo, at > 0);
      expect(ink.canRedo, at < past.length - 1);
      expect(ink.isInteracting, isFalse);
    }
    while (ink.canUndo) {
      ink.undo();
      expect(now(), past[--at]);
    }
    expect(at, 0);
  });

  test('a stroke of 2000 points is small and exact', () {
    final random = math.Random(1);
    double tremor() => random.nextDouble() + random.nextDouble() - 1;
    final points = <InkPoint>[
      for (var i = 0; i < 2000; i++)
        InkPoint(
          200 + 150 * math.sin(i / 23) + tremor() * 0.3,
          280 + 200 * math.sin(i / 31) + tremor() * 0.3,
          pressure: 0.5 + 0.3 * math.sin(i / 40) + tremor() * 0.02,
          tilt: 0.5 + tremor() * 0.03,
        ),
    ];
    final stroke = strokeOf(points);
    final json = stroke.toJson();
    final text = jsonEncode(json);
    expect((json['d']! as String).length, lessThan(2.3 * 2000));
    expect(text.length, lessThan(4.5 * 2000));
    final back = InkStroke.fromJson(jsonDecode(text));
    expect(back, stroke);
    expect(jsonEncode(back.toJson()), text);
    for (var i = 0; i < 2000; i++) {
      final a = points[i], b = back.pointAt(i);
      expect((b.x - a.x).abs(), lessThanOrEqualTo(0.02501));
      expect((b.y - a.y).abs(), lessThanOrEqualTo(0.02501));
      expect(b.pressure, closeTo(a.pressure, 0.005));
      expect(b.tilt, closeTo(a.tilt, 0.034));
    }
  });
}
