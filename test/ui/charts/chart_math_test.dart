import 'dart:math' as math;

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/ui/charts/chart_buckets.dart';
import 'package:disciline/ui/charts/chart_layout.dart';
import 'package:disciline/ui/charts/chart_point.dart';
import 'package:disciline/ui/charts/chart_scale.dart';
import 'package:disciline/ui/charts/monotone_curve.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('niceStep', () {
    test('rounds up to 1, 2, 2.5, 5 or 10 times a power of ten', () {
      expect(niceStep(0.9), 1);
      expect(niceStep(1.1), 2);
      expect(niceStep(2.2), 2.5);
      expect(niceStep(3), 5);
      expect(niceStep(7), 10);
      expect(niceStep(33), 50);
      expect(niceStep(0.03), closeTo(0.05, 1e-12));
      expect(niceStep(1000), 1000);
    });

    test('survives nonsense', () {
      for (final raw in <double>[0, -4, double.nan, double.infinity]) {
        expect(niceStep(raw), 1);
      }
    });
  });

  group('ChartScale.fit', () {
    test('covers the data with whole steps from zero', () {
      final scale = ChartScale.fit(const <double?>[12, 78, null, 45]);
      expect(scale.min, 0);
      expect(scale.max, 100);
      expect(scale.ticks, <double>[0, 50, 100]);
    });

    test('has a range without data', () {
      for (final values in <List<double?>>[
        <double?>[],
        <double?>[null, double.nan, double.infinity],
      ]) {
        final scale = ChartScale.fit(values);
        expect(scale.min, 0);
        expect(scale.max, greaterThanOrEqualTo(1));
        expect(scale.fractionOf(0), 0);
      }
    });

    test('handles flat series', () {
      expect(ChartScale.fit(const <double?>[0, 0, 0]).fractionOf(0), 0);
      final high = ChartScale.fit(const <double?>[40, 40]);
      expect(high.min, 0);
      expect(high.max, greaterThanOrEqualTo(40));
      final free = ChartScale.fit(const <double?>[40, 40], zeroBased: false);
      expect(free.fractionOf(40), closeTo(0.5, 0.2));
      final zero = ChartScale.fit(const <double?>[0], zeroBased: false);
      expect(zero.max, greaterThan(zero.min));
    });

    test('includes the goal and negative values', () {
      expect(ChartScale.fit(const <double?>[2, 3], include: 8).max, greaterThanOrEqualTo(8));
      final scale = ChartScale.fit(const <double?>[-3, 5]);
      expect(scale.min, lessThanOrEqualTo(-3));
      expect(scale.ticks, contains(0));
    });

    test('keeps fixed ends and clamps to them', () {
      final scale = ChartScale.fit(const <double?>[62, 130], min: 0, max: 100);
      expect((scale.min, scale.max), (0, 100));
      expect(scale.fractionOf(130), 1);
      expect(scale.fractionOf(-5), 0);
      final below = ChartScale.fit(const <double?>[-9], max: -20);
      expect(below.max, greaterThan(below.min));
    });

    test('never ticks finer than the smallest step', () {
      expect(ChartScale.fit(const <double?>[1, 2], minStep: 1).ticks, <double>[0, 1, 2]);
    });

    test('ticks carry no binary noise', () {
      expect(ChartScale.fit(const <double?>[0.3]).ticks, <double>[0, 0.1, 0.2, 0.3]);
    });

    test('always contains its data', () {
      final random = math.Random(7);
      for (var i = 0; i < 500; i++) {
        final size = math.pow(10, random.nextInt(9) - 3).toDouble();
        final values = <double?>[for (var k = 0; k < 6; k++) (random.nextDouble() - 0.3) * size];
        final scale = ChartScale.fit(values, zeroBased: random.nextBool());
        for (final value in values) {
          expect(value, inInclusiveRange(scale.min - size * 1e-6, scale.max + size * 1e-6));
        }
        expect(scale.ticks.length, inInclusiveRange(2, 7), reason: '$scale');
      }
    });
  });

  group('MonotoneCurve', () {
    test('passes through its points and never past them', () {
      final random = math.Random(3);
      for (var run = 0; run < 100; run++) {
        var x = 0.0;
        final points = <Offset>[
          for (var i = 0; i < 8; i++)
            Offset(x += 1 + random.nextDouble() * 20, random.nextInt(4) * 10),
        ];
        final curve = MonotoneCurve(points);
        for (var i = 0; i < points.length - 1; i++) {
          final a = points[i];
          final b = points[i + 1];
          expect(curve.yAt(a.dx), closeTo(a.dy, 1e-9));
          for (var t = 0.0; t <= 1; t += 0.05) {
            final y = curve.yAt(a.dx + (b.dx - a.dx) * t);
            expect(y, inInclusiveRange(math.min(a.dy, b.dy) - 1e-6, math.max(a.dy, b.dy) + 1e-6));
          }
        }
      }
    });

    test('yAt agrees with the drawn path', () {
      final curve = MonotoneCurve(const <Offset>[
        Offset(0, 0),
        Offset(10, 30),
        Offset(30, 35),
        Offset(40, 5),
      ]);
      final metric = curve.toPath().computeMetrics().single;
      for (var d = 0.0; d < metric.length; d += 3) {
        final point = metric.getTangentForOffset(d)!.position;
        expect(curve.yAt(point.dx), closeTo(point.dy, 0.1));
      }
    });

    test('holds its ends, one point and none', () {
      final one = MonotoneCurve(const <Offset>[Offset(5, 9)]);
      expect(one.yAt(-1), 9);
      expect(one.yAt(50), 9);
      expect(MonotoneCurve(const <Offset>[]).toPath().computeMetrics(), isEmpty);
    });
  });

  group('layout', () {
    test('nearestWithValue looks both ways', () {
      const values = <double?>[1, null, null, null, 5];
      expect(nearestWithValue(values, 1), 0);
      expect(nearestWithValue(values, 3), 4);
      expect(nearestWithValue(values, 2), 0);
      expect(nearestWithValue(values, 99), 4);
      expect(nearestWithValue(const <double?>[null], 0), isNull);
      expect(nearestWithValue(const <double?>[], 0), isNull);
    });

    test('valueRuns breaks at gaps unless bridged', () {
      const values = <double?>[null, 1, 2, null, 4, null];
      expect(valueRuns(values), <List<int>>[
        <int>[1, 2],
        <int>[4],
      ]);
      expect(valueRuns(values, bridge: true), <List<int>>[
        <int>[1, 2, 4],
      ]);
      expect(valueRuns(const <double?>[null, null], bridge: true), isEmpty);
    });

    test('visibleLabels keeps the last label and never lets two touch', () {
      List<int> kept(int count, double width, double slot) {
        final bounds = slot * count;
        return visibleLabels(List<double>.filled(count, width), <double>[
          for (var i = 0; i < count; i++) slot * (i + 0.5),
        ], bounds: bounds);
      }

      expect(kept(7, 20, 40), <int>[0, 1, 2, 3, 4, 5, 6]);
      expect(kept(7, 40, 30), <int>[0, 2, 4, 6]);
      expect(kept(4, 500, 10), <int>[3]);
      expect(visibleLabels(const <double>[], const <double>[], bounds: 9), isEmpty);
      expect(visibleLabels(const <double>[0, 10, 0], const <double>[5, 50, 90], bounds: 99), <int>[
        1,
      ]);
    });

    test('clampedLeft stays inside', () {
      expect(clampedLeft(50, 20, 100), 40);
      expect(clampedLeft(2, 20, 100), 0);
      expect(clampedLeft(99, 20, 100), 80);
      expect(clampedLeft(50, 200, 100), 0);
    });
  });

  group('bucketByDate', () {
    final first = LogicalDate(2026, 12, 1); // A Tuesday.
    test('groups days, weeks and months and keeps empty buckets', () {
      final values = <LogicalDate, double>{
        first: 2,
        first.addDays(1): 4,
        LogicalDate(2027, 1, 3): 6,
        LogicalDate(2027, 1, 4): double.nan,
      };
      final last = LogicalDate(2027, 1, 5);
      final months = bucketByDate(values, first: first, last: last, size: BucketSize.month);
      expect(months.map((b) => b.mean), <double?>[3, 6]);
      expect(months.last.last, last);
      final weeks = bucketByDate(values, first: first, last: last, size: BucketSize.week);
      expect(weeks.first.last, LogicalDate(2026, 12, 5)); // A Saturday: weeks start on Sunday.
      expect(weeks[1].mean, isNull);
      expect(weeks[1].total, isNull);
      final saturday = bucketByDate(
        values,
        first: first,
        last: last,
        size: BucketSize.week,
        firstWeekday: DateTime.saturday,
      );
      expect(saturday.first.last, LogicalDate(2026, 12, 4));
      final days = bucketByDate(values, first: first, last: last, size: BucketSize.day);
      expect(days, hasLength(36));
      expect(days.first.total, 2);
    });

    test('chooses a readable size', () {
      expect(BucketSize.forDays(30), BucketSize.day);
      expect(BucketSize.forDays(90), BucketSize.week);
      expect(BucketSize.forDays(365), BucketSize.month);
    });
  });

  group('PlotModel', () {
    ChartPoint point(double? value, [String label = 'a']) =>
        ChartPoint(value: value, label: label, valueLabel: '$value');
    test('ignores values that are not numbers and blends the rest', () {
      const scale = ChartScale(min: 0, max: 10, step: 5);
      final a = PlotModel.of(<ChartPoint>[point(0), point(null)], scale);
      final b = PlotModel.of(<ChartPoint>[point(10), point(5)], scale);
      expect(PlotModel.of(<ChartPoint>[point(double.nan)], scale).isEmpty, isTrue);
      expect(PlotModel.lerp(a, b, 0.25).fractions, <double?>[0.25, 0.5]);
      expect(a.sameDomain(b), isTrue);
      expect(a.sameDomain(PlotModel.of(<ChartPoint>[point(1, 'b')], scale)), isFalse);
      expect(a, PlotModel.of(<ChartPoint>[point(0), point(null)], scale));
    });
  });
}
