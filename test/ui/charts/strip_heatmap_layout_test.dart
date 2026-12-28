import 'dart:ui';

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/ui/charts/day_strip_layout.dart';
import 'package:disciline/ui/charts/heatmap_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const day = LogicalDay();
  final date = LogicalDate(2026, 12, 28);
  const color = Color(0xFF62D2A2);

  group('dayStripSegments', () {
    List<DayStripSegment> place(DateTime start, DateTime? end, {DateTime? now}) => dayStripSegments(
      <DayStripRange>[DayStripRange(start: start, end: end, color: color)],
      day: day,
      date: date,
      now: now ?? DateTime(2026, 12, 28, 19),
    );

    test('places a range as fractions of the logical day', () {
      final segment = place(DateTime(2026, 12, 28, 11), DateTime(2026, 12, 28, 17)).single;
      expect(segment.from, closeTo(0.25, 1e-9));
      expect(segment.to, closeTo(0.5, 1e-9));
    });

    test('cuts a range at both ends of the day', () {
      final before = place(DateTime(2026, 12, 28, 3), DateTime(2026, 12, 28, 6)).single;
      expect(before.from, 0);
      final after = place(DateTime(2026, 12, 29, 4), DateTime(2026, 12, 29, 7)).single;
      expect(after.to, 1);
      expect(after.from, closeTo(23 / 24, 1e-9));
    });

    test('ends a running range now', () {
      expect(place(DateTime(2026, 12, 28, 17), null).single.to, closeTo(14 / 24, 1e-9));
    });

    test('leaves out what does not touch the day', () {
      expect(place(DateTime(2026, 12, 28, 1), DateTime(2026, 12, 28, 5)), isEmpty);
      expect(place(DateTime(2026, 12, 29, 5), DateTime(2026, 12, 29, 6)), isEmpty);
      expect(place(DateTime(2026, 12, 28, 9), DateTime(2026, 12, 28, 8)), isEmpty);
      expect(place(DateTime(2026, 12, 28, 20), null), isEmpty);
    });
  });

  test('strip labels give way to the now label', () {
    DayStripLabels place(double? x) =>
        DayStripLabels.place(width: 300, startWidth: 30, endWidth: 30, nowX: x, nowWidth: 60);
    final middle = place(150);
    expect((middle.nowLeft, middle.showStart, middle.showEnd), (120, true, true));
    final early = place(10);
    expect((early.nowLeft, early.showStart, early.showEnd), (0, false, true));
    final late = place(295);
    expect((late.nowLeft, late.showStart, late.showEnd), (240, true, false));
    expect(place(null).nowLeft, isNull);
  });

  test('heatLevel has discrete steps', () {
    expect(
      <double?>[null, double.nan, -1, 0, 0.01, 0.25, 0.26, 0.75, 0.99, 1, 3].map(heatLevel),
      <int>[0, 0, 0, 0, 1, 1, 2, 3, 4, 4, 4],
    );
  });

  group('HeatmapLayout', () {
    final last = LogicalDate(2026, 12, 28);
    HeatmapLayout year(double width) => HeatmapLayout(
      first: last.addDays(-364),
      last: last,
      firstWeekday: DateTime.monday,
      width: width,
      headroom: 10,
      labelHeight: 18,
    );

    test('is one band when wide and wraps when narrow', () {
      expect(year(900).bands, 1);
      final phone = year(328);
      expect(phone.bands, 2);
      expect(phone.pitch, greaterThanOrEqualTo(11));
      expect(phone.height, greaterThan(year(900).height * 0.9));
    });

    test('every cell is inside, on its weekday row, and found by its centre', () {
      for (final width in <double>[200, 328, 900]) {
        final layout = year(width);
        for (var i = 0; i < layout.days; i++) {
          final cell = layout.cellAt(i);
          expect(cell.left, greaterThanOrEqualTo(0));
          expect(cell.right, lessThanOrEqualTo(width + 1e-6));
          expect(cell.bottom, lessThanOrEqualTo(layout.height + 1e-6));
          expect(layout.indexAt(cell.center), i);
          expect((i + layout.offset) % 7, layout.dateAt(i).weekday - 1);
        }
      }
    });

    test('clamps positions outside the days', () {
      final layout = year(328);
      expect(layout.indexAt(const Offset(-50, -50)), 0);
      expect(layout.indexAt(const Offset(9999, 9999)), 364);
    });

    test('finds dates and months', () {
      final layout = year(900);
      expect(layout.indexOf(last), 364);
      expect(layout.indexOf(last.next), isNull);
      // December 2025 (cut short), then the twelve months of 2026.
      expect(layout.monthStarts, hasLength(13));
      expect(layout.monthStarts.first, 0);
    });

    test('handles a single day', () {
      final layout = HeatmapLayout(first: last, last: last, firstWeekday: 6, width: 300);
      expect(layout.weeks, 1);
      expect(layout.pitch, 18);
      expect(layout.indexAt(const Offset(200, 200)), 0);
    });
  });
}
