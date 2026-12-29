import 'dart:math' as math;

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/ui/timeline/engine/timeline_index.dart';
import 'package:disciline/ui/timeline/engine/timeline_viewport.dart';
import 'package:disciline/ui/timeline/scene/timeline_frame.dart';
import 'package:disciline/ui/timeline/scene/timeline_metrics.dart';
import 'package:disciline/ui/timeline/scene/timeline_scene.dart';
import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gallery/sample_data.dart';
import 'gallery/sample_strings.dart';
import 'support/fake_measurer.dart';
import 'support/random_data.dart';

/// What the eye would see tremble: labels and beads that come, go or change
/// place from one frame to the next.
void main() {
  final nowMs = msOf(sampleNow);
  final metrics = TimelineMetrics(width: 390, height: 844, insetTop: 84, insetBottom: 104);

  TimelineScene sceneOf(TimelineData data) =>
      TimelineScene(data: data, logicalDay: const LogicalDay(), strings: englishStrings);

  TimelineFrame build(TimelineScene scene, TimelineViewport viewport, double seconds) =>
      scene.build(
        viewport: viewport,
        nowMs: nowMs,
        metrics: metrics,
        measurer: const FakeMeasurer(),
        maxPxPerDay: 5400,
        seconds: seconds,
      );

  /// Opacity and height of every label.
  Map<String, (double, double)> labelsOf(TimelineFrame frame) => {
    for (final label in [...frame.labels, ...frame.axis])
      if (label.opacity > 0.05)
        '${label.ownerId} ${label.text.text} ${label.ownerId == null ? label.box.left.round() ~/ 8 : ''}':
            (label.opacity, label.box.top),
  };

  test('a trembling zoom makes nothing flicker', () {
    for (var seed = 0; seed < 12; seed++) {
      final scene = sceneOf(seed == 0 ? sampleData() : randomData(math.Random(seed), sampleNow));
      for (var ppd = 0.6; ppd < 5000; ppd *= 1.07) {
        TimelineViewport at(double factor) =>
            TimelineViewport(centerMs: nowMs, logScale: math.log(ppd * factor), width: 390);
        // A label may give way once when the zoom crosses its limit. After
        // that the same small tremble must change nothing any more.
        var seconds = 0.0;
        for (var i = 0; i < 20; i++) {
          build(scene, at(i.isEven ? 1.0004 : 1), seconds += 1 / 60);
        }
        final calm = labelsOf(build(scene, at(1), seconds += 1 / 60));
        for (var i = 0; i < 6; i++) {
          final shaken = labelsOf(build(scene, at(i.isEven ? 1.0004 : 1), seconds += 1 / 60));
          for (final MapEntry(:key, value: (opacity, top)) in calm.entries) {
            if (key.startsWith('null')) continue;
            final now = shaken[key];
            expect((now?.$1 ?? 0) - opacity, closeTo(0, 0.2), reason: '$key, $ppd, seed $seed');
            if (now != null && opacity > 0.3) {
              expect(now.$2, closeTo(top, 1), reason: '$key moved, $ppd, seed $seed');
            }
          }
        }
      }
    }
  });

  test('a name keeps its row while it is panned across the screen', () {
    for (var seed = 0; seed < 12; seed++) {
      final scene = sceneOf(randomData(math.Random(seed), sampleNow, points: 60));
      for (final ppd in [60.0, 390.0, 1500.0]) {
        var before = <String, double>{};
        var moves = 0;
        var kept = 0;
        for (var x = 0; x < 900; x += 3) {
          final viewport = TimelineViewport(
            centerMs: nowMs,
            logScale: math.log(ppd),
            width: 390,
          ).panBy(x - 450);
          final frame = build(scene, viewport, x / 180);
          final now = {for (final pendant in frame.pendants) pendant.id: pendant.top};
          for (final MapEntry(:key, :value) in now.entries) {
            if (!before.containsKey(key)) continue;
            before[key] == value ? kept++ : moves++;
          }
          before = now;
        }
        expect(moves, lessThanOrEqualTo(kept * 0.002), reason: 'seed $seed at $ppd px/day');
      }
    }
  });

  test('a pendant and a branch label of one task settle side by side', () {
    // Between narrow and whole both are partly there.
    final data = TimelineData(
      points: [
        TimelinePoint(
          id: 'a',
          title: 'Moved',
          kind: TimelinePointKind.task,
          start: sampleNow.add(const Duration(days: 1)),
          originalStart: sampleNow.subtract(const Duration(days: 1)),
          postponements: 1,
        ),
      ],
    );
    for (var ppd = 8.0; ppd < 30; ppd += 0.25) {
      final scene = sceneOf(data);
      for (var i = 0; i < 40; i++) {
        final viewport = TimelineViewport(
          centerMs: nowMs - (i == 0 ? 1e9 : 0),
          logScale: math.log(ppd),
          width: 390,
        );
        build(scene, viewport, i / 60);
      }
      expect(scene.memory.isSettling, isFalse, reason: '$ppd px/day');
    }
  });

  test('five thousand items stay inside a frame', () {
    final data = randomData(math.Random(5), sampleNow, points: 2500, spans: 2500);
    final scene = sceneOf(data);
    final indexing = Stopwatch()..start();
    scene.index(nowMs);
    indexing.stop();
    var worst = 0.0;
    for (var round = 0; round < 3; round++) {
      final times = <int>[];
      for (var ppd = 0.5; ppd < 5400; ppd *= 1.06) {
        final watch = Stopwatch()..start();
        build(scene, TimelineViewport(centerMs: nowMs, logScale: math.log(ppd), width: 1280), ppd);
        times.add(watch.elapsedMicroseconds);
      }
      times.sort();
      worst = times[times.length * 95 ~/ 100] / 1000;
    }
    // ignore: avoid_print
    print('index ${indexing.elapsedMilliseconds} ms, frame (95th) $worst ms');
    // Debug code on a shared machine is several times slower than a release
    // build on a phone, whose whole frame is 8 ms at 120 Hz.
    expect(worst, lessThan(16));
    expect(indexing.elapsedMilliseconds, lessThan(1500));
  });
}
