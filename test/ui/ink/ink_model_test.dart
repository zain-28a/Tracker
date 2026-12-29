import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:disciline/domain/models/json.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:disciline/ui/ink/ink_codec.dart';
import 'package:disciline/ui/ink/ink_eraser.dart';
import 'package:disciline/ui/ink/ink_history.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ink_fixtures.dart';

void main() {
  group('codec', () {
    test('round-trips coordinates, small and extreme', () {
      const most = InkCodec.maxMagnitude;
      final random = math.Random(4);
      final values = Int32List.fromList(<int>[
        0, 0, 5, -7, most, -most, -most, most, most, -most, //
        for (var i = 0; i < 400; i++) random.nextInt(20000) - 10000,
      ]);
      expect(InkCodec.decodeCurve(InkCodec.encodeCurve(values)), values);
    });

    test('rejects damaged text', () {
      for (final text in <String>['A', 'A!', 'Ag', 'Aé', 'gggggggggggggB', '///////D///////D']) {
        expect(() => InkCodec.decodeCurve(text), throwsFormatException, reason: text);
      }
      expect(() => InkCodec.decodeLevels('AA', count: 3, max: 9), throwsFormatException);
      expect(() => InkCodec.decodeLevels('D', count: 1, max: 9), throwsFormatException);
    });

    test('a smooth line takes about two characters a point', () {
      final wave = strokeOf(<InkPoint>[
        for (var i = 0; i < 400; i++) InkPoint(i * 1.2, 80 + 30 * math.sin(i / 9)),
      ]);
      final size = jsonEncode(wave.toJson()).length;
      expect(size, lessThan(400 * 2.6));
    });
  });

  group('stroke and document', () {
    test('a JSON round trip is exact', () {
      final document = InkDocument(
        pageWidth: 420,
        pageHeight: 900.5,
        background: InkBackground.dotted,
        strokes: <InkStroke>[
          strokeOf(<InkPoint>[
            for (var i = 0; i < 50; i++)
              InkPoint(i * 1.7, 9.3 - i, pressure: i / 50, tilt: (i % 7) / 7),
          ]),
          line(3, 4, 60, 70, brush: InkBrush.highlighter, width: 16),
          strokeOf(const <InkPoint>[InkPoint(5, 5)]),
        ],
      );
      final restored = InkDocument.fromJson(jsonDecode(jsonEncode(document.toJson())));
      expect(restored, document);
      expect(restored.hashCode, document.hashCode);
      expect(restored.strokes.first.points.toList(), document.strokes.first.points.toList());
    });

    test('channels that carry nothing are left out', () {
      expect(line(0, 0, 9, 9).toJson().keys, <String>['t', 'c', 'w', 'd']);
    });

    test('errors name the bad value', () {
      final json = InkDocument(strokes: <InkStroke>[line(0, 0, 1, 1)]).toJson();
      (json['s']! as List<JsonMap>).first['d'] = '!!';
      expect(
        () => InkDocument.fromJson(json),
        throwsA(isA<ModelFormatException>().having((e) => e.path, 'path', r'$.s[0].d')),
      );
      expect(
        () => InkDocument.fromJson(<String, Object?>{...InkDocument().toJson(), 'v': 2}),
        throwsA(isA<ModelFormatException>()),
      );
    });

    test('empty strokes and bad widths are refused', () {
      expect(() => strokeOf(const <InkPoint>[]), throwsArgumentError);
      expect(() => line(0, 0, 1, 1, width: 0), throwsArgumentError);
    });
  });

  group('history', () {
    final a = line(0, 0, 1, 1), b = line(0, 0, 2, 2), c = line(0, 0, 3, 3), d = line(0, 0, 4, 4);

    test('an edit covers only what changed and inverts', () {
      final before = <InkStroke>[a, b, c, d];
      final after = <InkStroke>[a, c, d];
      final edit = InkEdit.between(before, after);
      expect(edit.start, 1);
      expect(edit.removed, <InkStroke>[b]);
      expect(edit.added, isEmpty);
      expect(edit.apply(before), after);
      expect(edit.inverse.apply(after), before);
    });

    test('touched leaves out strokes that merely sit in between', () {
      final edit = InkEdit.between(<InkStroke>[a, b, c], <InkStroke>[b, d]);
      expect(edit.touched, unorderedEquals(<InkStroke>[a, c, d]));
    });

    test('is bounded, and a new edit ends redo', () {
      final history = InkHistory(limit: 2);
      var strokes = <InkStroke>[];
      for (final stroke in <InkStroke>[a, b, c]) {
        final next = <InkStroke>[...strokes, stroke];
        history.push(InkEdit.between(strokes, next));
        strokes = next;
      }
      strokes = history.undo(strokes)!;
      strokes = history.undo(strokes)!;
      expect(strokes, <InkStroke>[a]);
      expect(history.undo(strokes), isNull);
      strokes = history.redo(strokes)!;
      expect(strokes, <InkStroke>[a, b]);
      history.push(InkEdit.between(strokes, <InkStroke>[a, b, d]));
      expect(history.canRedo, isFalse);
    });
  });

  group('eraser', () {
    InkEraserSweep at(double x, double y, {double? toX, double? toY, double radius = 5}) =>
        InkEraserSweep(from: Offset(x, y), to: Offset(toX ?? x, toY ?? y), radius: radius);

    test('a partial cut leaves the two ends, clear of the tip', () {
      final stroke = line(0, 50, 100, 50, width: 4);
      final pieces = at(50, 50).cut(stroke)!;
      expect(pieces, hasLength(2));
      // The tip's radius plus half the line's width, so round ends clear it.
      expect(pieces.first.right, closeTo(43, 0.1));
      expect(pieces.last.left, closeTo(57, 0.1));
      expect(pieces.first.pointAt(0), stroke.pointAt(0));
    });

    test('a resting eraser cuts once', () {
      var strokes = <InkStroke>[line(0, 50, 100, 50)];
      strokes = at(50, 50).apply(strokes, InkEraserMode.partial)!;
      expect(at(50, 50).apply(strokes, InkEraserMode.partial), isNull);
    });

    test('a quick sweep does not jump over a line', () {
      final stroke = line(50, 0, 50, 100);
      expect(at(0, 50, toX: 100).touches(stroke), isTrue);
      expect(at(0, 50, toX: 100).cut(stroke), hasLength(2));
      expect(at(0, 50, toX: 30).touches(stroke), isFalse);
    });

    test('whole strokes go when touched; others and their order stay', () {
      final a = line(0, 0, 100, 0), b = line(0, 40, 100, 40), c = line(0, 80, 100, 80);
      expect(at(50, 40).apply(<InkStroke>[a, b, c], InkEraserMode.stroke), <InkStroke>[a, c]);
      expect(at(50, 20).apply(<InkStroke>[a, b, c], InkEraserMode.stroke), isNull);
    });

    test('dots and covered strokes vanish', () {
      final dot = strokeOf(const <InkPoint>[InkPoint(10, 10)]);
      final speck = line(10, 10, 10.1, 10);
      expect(at(12, 10).apply(<InkStroke>[dot, speck], InkEraserMode.partial), isEmpty);
    });

    test('the start, the end and several crossings are cut', () {
      // Points as close as a hand leaves them: with only the corners given,
      // the drawn curve would swing 12 units clear of the straight way.
      final zigzag = strokeOf(<InkPoint>[
        for (var x = 0.0; x <= 100; x += 10) InkPoint(x, 0),
        for (var x = 100.0; x >= 0; x -= 10) InkPoint(x, 20),
      ]);
      expect(at(50, 0, toY: 20).cut(zigzag), hasLength(3));
      final start = at(0, 0).cut(zigzag)!.single;
      expect(start.pointAt(0).x, greaterThan(5));
      expect(start.pointAt(start.length - 1), zigzag.pointAt(zigzag.length - 1));
    });
  });
}
