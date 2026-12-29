import 'dart:math' as math;

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/features/timeline/timeline_rows.dart';
import 'package:disciline/ui/timeline/engine/timeline_index.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/timeline/gallery/sample_data.dart';
import '../../ui/timeline/support/random_data.dart';

void main() {
  AgendaRows rowsOf(int seed, [int points = 40]) => AgendaRows(
    randomData(math.Random(seed), sampleNow, points: points),
    sampleNow,
    const LogicalDay(),
  );

  test('rows run in time order, each day named once', () {
    for (var seed = 0; seed < 30; seed++) {
      final rows = rowsOf(seed).rows;
      final days = <LogicalDate>{};
      for (var i = 0; i < rows.length; i++) {
        if (i > 0) expect(rows[i].ms, greaterThanOrEqualTo(rows[i - 1].ms));
        if (rows[i].kind == AgendaRowKind.day) {
          expect(days.add(rows[i].date), isTrue);
          expect(rows[i + 1].kind, isNot(AgendaRowKind.day));
        } else {
          expect(days.last, rows[i].date);
        }
      }
    }
  });

  test('an overdue task waits at now, a deadline has a row of its own', () {
    final rows = AgendaRows(sampleData(), sampleNow, const LogicalDay());
    final physics = rows.rows.where((row) => row.id == 'physics').toList();
    expect([for (final row in physics) row.kind], [AgendaRowKind.item, AgendaRowKind.deadline]);
    expect(physics.first.ms, msOf(sampleNow));
    expect(rows.overdue, containsAll(<String>['physics', 'tax', 'dentist-call']));
  });

  test('heights and instants lead to each other', () {
    for (var seed = 0; seed < 30; seed++) {
      final rows = rowsOf(seed);
      var top = 0.0;
      for (var i = 0; i < rows.rows.length; i++) {
        expect(rows.topOf(i), closeTo(top, 1e-6));
        top += rows.extentOf(i);
        // The list that begins with a row shows its instant at the top.
        expect(rows.msAt(rows.offsetAt(rows.rows[i].ms)), lessThanOrEqualTo(rows.rows[i].ms));
      }
      // Scrolling on never goes back in time and never leaps past a row.
      var last = double.negativeInfinity;
      for (var offset = 0.0; offset < top; offset += 7) {
        final ms = rows.msAt(offset);
        expect(ms, greaterThanOrEqualTo(last));
        last = ms;
      }
    }
  });

  test('nothing breaks an empty list', () {
    expect(AgendaRows.none.offsetAt(5), 0);
    expect(AgendaRows.none.msAt(5), 0);
  });

  test('five thousand items are found without a walk through all', () {
    final rows = rowsOf(1, 5000);
    final watch = Stopwatch()..start();
    for (var i = 0; i < 10000; i++) {
      rows.offsetAt(rows.msAt(i * 11.0));
    }
    expect(watch.elapsedMilliseconds, lessThan(400));
  });
}
