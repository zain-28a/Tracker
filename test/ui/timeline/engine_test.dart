import 'dart:math' as math;

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/ui/timeline/engine/axis_ticks.dart';
import 'package:disciline/ui/timeline/engine/branch_lanes.dart';
import 'package:disciline/ui/timeline/engine/camera_flight.dart';
import 'package:disciline/ui/timeline/engine/cluster_tree.dart';
import 'package:disciline/ui/timeline/engine/detail_bands.dart';
import 'package:disciline/ui/timeline/engine/drag_snap.dart';
import 'package:disciline/ui/timeline/engine/geometry.dart';
import 'package:disciline/ui/timeline/engine/timeline_index.dart';
import 'package:disciline/ui/timeline/engine/timeline_viewport.dart';
import 'package:disciline/ui/timeline/timeline_items.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';

import '../../support/time_zone.dart';

void main() {
  final random = math.Random(7);
  double between(double a, double b) => a + random.nextDouble() * (b - a);

  group('viewport', () {
    test('zooming keeps the instant under the focal point still', () {
      for (var i = 0; i < 2000; i++) {
        final v = TimelineViewport(
          centerMs: between(1.6e12, 2.0e12),
          logScale: between(math.log(0.5), math.log(5400)),
          width: between(300, 1600),
        );
        final x = between(0, v.width);
        final ms = v.msAt(x);
        final zoomed = v.zoomAbout(x, between(-3, 3));
        // Nothing moves by a hundredth of a pixel, at any scale.
        expect(zoomed.xOf(ms), closeTo(x, 0.01));
        expect(v.msAt(v.xOf(ms)), closeTo(ms, 0.01 / v.pxPerMs));
      }
    });

    test('the rubber band grows, never reaches its size and can be undone', () {
      var last = 0.0;
      for (var over = 1.0; over < 5000; over *= 1.3) {
        final stretch = RubberBand.stretch(over, 400);
        expect(stretch, greaterThan(last));
        expect(stretch, lessThan(math.min(over, 400)));
        if (stretch < 390) expect(RubberBand.travel(stretch, 400), closeTo(over, over * 1e-6));
        expect(RubberBand.stretch(-over, 400), -stretch);
        last = stretch;
      }
    });

    test('limits clamp zoom and place', () {
      final limits = TimelineLimits(firstMs: 1e12, lastMs: 2e12);
      final wild = TimelineViewport(centerMs: 3e12, logScale: 40, width: 400);
      final held = limits.clamp(wild);
      expect(held.centerMs, 2e12);
      expect(held.logScale, limits.maxLog);
      expect(limits.allows(held), isTrue);
      expect(limits.allows(wild), isFalse);
    });
  });

  test('a flight starts and lands exactly and never jumps', () {
    for (var i = 0; i < 300; i++) {
      TimelineViewport any() => TimelineViewport(
        centerMs: 1.8e12 + between(-1, 1) * math.pow(10, between(3, 11)),
        logScale: between(math.log(0.5), math.log(5400)),
        width: 390,
      );
      final (from, to) = (any(), i % 7 == 0 ? any().withWidth(390) : any());
      final flight = CameraFlight(from, to);
      expect(flight.length, isNonNegative);
      expect(flight.length.isFinite, isTrue);
      for (final (at, end) in [(flight.at(1e-7), from), (flight.at(1 - 1e-7), to)]) {
        expect((at.centerMs - end.centerMs).abs() * end.pxPerMs, lessThan(1), reason: '$from $to');
        expect(at.logScale, closeTo(end.logScale, 1e-3));
      }
    }
  });

  group('bands', () {
    test('a zoom that trembles on an edge changes band once at most', () {
      for (final edge in DetailBands.edges) {
        for (final start in [edge * 0.5, edge * 2]) {
          var band = DetailBands.resolve(start);
          var changes = 0;
          for (var i = 0; i < 100; i++) {
            final next = DetailBands.resolve(edge * (i.isEven ? 1.06 : 0.94), band);
            if (next != band) changes++;
            band = next;
          }
          expect(changes, 0);
        }
      }
    });

    test('they go through every band in order', () {
      TimelineBand? band;
      final seen = <TimelineBand>[];
      for (var ppd = 0.5; ppd < 5400; ppd *= 1.01) {
        band = DetailBands.resolve(ppd, band);
        if (seen.isEmpty || seen.last != band) seen.add(band);
      }
      expect(seen, TimelineBand.values);
    });
  });

  group('clusters', () {
    List<double> someTimes(int count) =>
        [for (var i = 0; i < count; i++) between(0, 1) * math.pow(10, between(5, 11))]..sort();

    test('every item is in exactly one settled bead, and beads keep apart', () {
      for (var round = 0; round < 60; round++) {
        final times = someTimes(1 + random.nextInt(120));
        final tree = ClusterTree(times);
        for (var ppd = 0.5; ppd < 5400; ppd *= 1.17) {
          final pxPerMs = ppd / kMsPerDay;
          final beads = tree.beads(pxPerMs: pxPerMs, fromMs: -1e13, toMs: 1e13);
          final held = List.filled(times.length, 0);
          for (final bead in beads) {
            for (var i = bead.first; i <= bead.last; i++) {
              held[i]++;
            }
          }
          expect(held.every((n) => n >= 1), isTrue);
          final settled = [
            for (final bead in beads)
              if (bead.fade == 1 && bead.reveal == 1) bead,
          ];
          for (var i = 1; i < settled.length; i++) {
            expect(
              (settled[i].ms - settled[i - 1].ms) * pxPerMs,
              greaterThanOrEqualTo(ClusterTree.gatherPx / 2 - 1e-6),
            );
          }
        }
      }
    });

    test('nothing jumps or blinks while zooming', () {
      // The path of every bead is followed by its members: between two zooms
      // a hair apart neither place nor opacity may change by more than a hair.
      final times = someTimes(80);
      final tree = ClusterTree(times);
      Map<(int, int), (double, double)> look(double ppd) => {
        for (final b in tree.beads(pxPerMs: ppd / kMsPerDay, fromMs: -1e13, toMs: 1e13))
          (b.first, b.last): (
            (b.ms - times[40]) * ppd / kMsPerDay,
            b.fade * smoothRamp(b.reveal, 0.2, 0.45),
          ),
      };
      const step = 1.0005;
      var before = look(0.5);
      for (var ppd = 0.5 * step; ppd < 5400; ppd *= step) {
        final now = look(ppd);
        for (final key in {...before.keys, ...now.keys}) {
          final a = before[key];
          final b = now[key];
          expect(((a?.$2 ?? 0) - (b?.$2 ?? 0)).abs(), lessThan(0.03), reason: '$key at $ppd');
          if (a != null && b != null) {
            expect((a.$1 * step - b.$1).abs(), lessThan(0.6 + a.$1.abs() * 1e-3));
          }
        }
        before = now;
      }
    });

    test('panning regroups nothing', () {
      final tree = ClusterTree(someTimes(200));
      const pxPerMs = 40 / kMsPerDay;
      final all = tree.beads(pxPerMs: pxPerMs, fromMs: -1e13, toMs: 1e13);
      for (var from = 0.0; from < 1e11; from += 3.3e9) {
        for (final bead in tree.beads(pxPerMs: pxPerMs, fromMs: from, toMs: from + 1e10)) {
          expect(
            all.any((b) => b.first == bead.first && b.last == bead.last && b.ms == bead.ms),
            isTrue,
          );
        }
      }
    });
  });

  group('lanes', () {
    test('no two branches in one lane at once; more postponed is further out', () {
      for (var round = 0; round < 300; round++) {
        final branches = [
          for (var i = 0; i < 1 + random.nextInt(14); i++)
            () {
              final from = between(-1000, 0);
              final isOpen = random.nextInt(3) == 0;
              return BranchExtent(
                id: '$i',
                fromMs: from,
                toMs: isOpen ? 0 : from + between(1, 1500),
                postponements: 1 + random.nextInt(5),
                isOpen: isOpen,
              );
            }(),
        ];
        final max = 1 + random.nextInt(7);
        final lanes = assignBranchLanes(branches, maxLanes: max);
        for (final a in branches) {
          final lane = lanes.laneOf[a.id];
          if (lane == null) {
            expect(lanes.folded.contains(a.id), a.isOpen);
            continue;
          }
          expect(lane, inInclusiveRange(1, max));
          for (final b in branches) {
            if (a.id == b.id || !a.overlaps(b)) continue;
            expect(lanes.laneOf[b.id], isNot(lane), reason: 'round $round');
          }
        }
      }
      final lanes = assignBranchLanes(const [
        BranchExtent(id: 'once', fromMs: 0, toMs: 10, postponements: 1),
        BranchExtent(id: 'thrice', fromMs: 50, toMs: 60, postponements: 3),
      ], maxLanes: 5);
      expect(lanes.laneOf, {'once': 1, 'thrice': 3});
    });

    test('with one lane two overdue tasks are one counted branch, not one hidden', () {
      final lanes = assignBranchLanes(const [
        BranchExtent(id: 'a', fromMs: 0, toMs: 10, postponements: 0, isOpen: true),
        BranchExtent(id: 'b', fromMs: 5, toMs: 10, postponements: 0, isOpen: true),
      ], maxLanes: 1);
      expect(lanes.laneOf, isEmpty);
      expect(lanes.folded, unorderedEquals(<String>['a', 'b']));
    });

    test('two overdue tasks added this moment have a lane each', () {
      final lanes = assignBranchLanes(const [
        BranchExtent(id: 'a', fromMs: 10, toMs: 10, postponements: 0, isOpen: true),
        BranchExtent(id: 'b', fromMs: 10, toMs: 10, postponements: 0, isOpen: true),
      ], maxLanes: 3);
      expect(lanes.laneOf, {'a': 1, 'b': 2});
    });

    test('lanes past the easy ones are used before anything is left out', () {
      BranchExtent closed(String id, double from, double to, {int times = 1}) =>
          BranchExtent(id: id, fromMs: from, toMs: to, postponements: times);
      final few = assignBranchLanes([closed('a', 0, 9, times: 6)], maxLanes: 4, easyLanes: 3);
      expect(few.count, 3, reason: 'one alone never moves the lanes together');
      final many = assignBranchLanes(
        [for (var i = 0; i < 4; i++) closed('$i', 0, 10.0 + i)],
        maxLanes: 4,
        easyLanes: 3,
      );
      expect(many.laneOf.values, unorderedEquals([1, 2, 3, 4]));
      // Out of order, in the free lane further in, rather than not at all.
      final chain = assignBranchLanes([
        closed('a', 0, 10),
        closed('b', 5, 20),
        closed('c', 15, 40),
      ], maxLanes: 2);
      expect(chain.laneOf, hasLength(3));
    });

    test('a branch leaves and rejoins along the thread', () {
      for (final width in [1.0, 30.0, 200.0, 5000.0]) {
        final curve = BranchCurve(
          startX: 10,
          endX: 10 + width,
          threadY: 300,
          laneY: 150,
          rejoins: true,
        );
        final out = curve.outward;
        final back = curve.inward!;
        expect((out.y0, out.y1, out.y2 == out.y3), (300, 300, true));
        expect((back.y3, back.y2, back.y0 == back.y1), (300, 300, true));
        expect(curve.levelStartX, lessThanOrEqualTo(curve.levelEndX + 1e-9));
      }
    });
  });

  group('axis', () {
    test('weeks start on Sunday and days at the logical hour', () {
      const ticks = AxisTicks(LogicalDay());
      final from = msOf(DateTime(2026, 11, 20));
      final to = msOf(DateTime(2027, 2, 3));
      final weeks = ticks.of(TimelineUnit.week, from, to);
      expect(weeks.every((t) => t.date.weekday == DateTime.sunday), isTrue);
      expect(DateTime.fromMillisecondsSinceEpoch(weeks[3].ms.round()).hour, 5);
      final months = ticks.of(TimelineUnit.month, from, to);
      expect([for (final t in months) t.date.month], [11, 12, 1, 2]);
    });

    test('a night that loses or repeats an hour breaks nothing', () {
      setTimeZone('EST5EDT,M3.2.0,M11.1.0');
      addTearDown(() => setTimeZone('UTC0'));
      const ticks = AxisTicks(LogicalDay());
      for (final (month, day, hours) in [(3, 8, 23), (11, 1, 25)]) {
        final from = msOf(DateTime(2026, month, day));
        final to = msOf(DateTime(2026, month, day + 1)) - 1;
        expect((to + 1 - from) / 3600000, hours);
        final marks = ticks.of(TimelineUnit.hour, from, to);
        for (var i = 1; i < marks.length; i++) {
          expect(marks[i].ms, greaterThan(marks[i - 1].ms));
          expect(marks[i].date.minute, 0);
        }
        expect(marks.length, inInclusiveRange(23, 25));
        final days = ticks.of(TimelineUnit.day, from - 3 * kMsPerDay, to + 3 * kMsPerDay);
        for (var i = 1; i < days.length; i++) {
          expect(days[i].ms, days[i - 1].endMs);
        }
      }
    }, skip: canSetTimeZone ? false : 'cannot change the time zone here');
  });

  test('a drag snaps to what the zoom can show and keeps the time of day', () {
    const snap = DragSnap(LogicalDay());
    final original = DateTime(2026, 12, 28, 20, 40);
    final to = DateTime(2026, 12, 30, 13, 7);
    expect(snap.snap(msOf(to), original: original, pxPerDay: 1600), DateTime(2026, 12, 30, 13));
    expect(snap.snap(msOf(to), original: original, pxPerDay: 40), DateTime(2026, 12, 30, 20, 40));
    expect(
      snap.snap(msOf(to), original: original, pxPerDay: 1600, wholeDays: true),
      DateTime(2026, 12, 30, 20, 40),
    );
    // Before 05:00 is still the day before.
    final night = DateTime(2026, 12, 31, 3);
    expect(snap.snap(msOf(night), original: original, pxPerDay: 40).day, 30);
  });

  test('a task is overdue once its time, or its whole day, is over', () {
    const day = LogicalDay();
    TimelinePoint task(DateTime start, {bool allDay = false, DateTime? done}) => TimelinePoint(
      id: 't',
      title: '',
      kind: TimelinePointKind.task,
      start: start,
      allDay: allDay,
      completedAt: done,
    );
    bool isOverdue(TimelinePoint p, DateTime now) =>
        TimelineIndex(TimelineData(points: [p]), msOf(now), day).overdue.isNotEmpty;
    final morning = DateTime(2026, 12, 28, 9);
    expect(isOverdue(task(morning), DateTime(2026, 12, 28, 8, 59)), isFalse);
    expect(isOverdue(task(morning), DateTime(2026, 12, 28, 9)), isTrue);
    expect(isOverdue(task(morning, allDay: true), DateTime(2026, 12, 29, 4, 59)), isFalse);
    expect(isOverdue(task(morning, allDay: true), DateTime(2026, 12, 29, 5)), isTrue);
    expect(isOverdue(task(morning, done: morning), DateTime(2027)), isFalse);
  });

  test('logged time is split at the day boundary', () {
    final index = TimelineIndex(
      TimelineData(
        spans: [
          TimelineSpan(
            id: 's',
            title: '',
            color: const Color(0xFFFFFFFF),
            start: DateTime(2026, 12, 27, 23),
            end: DateTime(2026, 12, 28, 7),
          ),
        ],
      ),
      msOf(DateTime(2026, 12, 28, 12)),
      const LogicalDay(),
    );
    expect([for (final d in index.activity.days) d.hoursPerDay], [6, 2]);
    expect(index.activity.weeks.single.totalMs, 8 * 3600000);
  });
}
