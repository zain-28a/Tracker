import 'dart:math' as math;

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/ui/timeline/engine/timeline_index.dart';
import 'package:disciline/ui/timeline/engine/timeline_viewport.dart';
import 'package:disciline/ui/timeline/scene/frame_context.dart';
import 'package:disciline/ui/timeline/scene/timeline_frame.dart';
import 'package:disciline/ui/timeline/scene/timeline_metrics.dart';
import 'package:disciline/ui/timeline/scene/timeline_scene.dart';
import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gallery/sample_data.dart';
import 'gallery/sample_strings.dart';
import 'support/fake_measurer.dart';
import 'support/frame_checks.dart';
import 'support/random_data.dart';

const List<(double, double, double, double, double)> _sizes = [
  // Width, height, top and bottom insets, text size.
  (390, 844, 84, 104, 1),
  (1280, 800, 72, 32, 1),
  (360, 640, 84, 104, 1.35),
  (320, 300, 0, 0, 1),
];

void main() {
  final now = sampleNow;
  final nowMs = msOf(now);

  /// Zooms from years to hours and back, in small steps, as fingers would.
  void sweep(
    TimelineData data,
    void Function(TimelineFrame frame, TimelineMetrics m, TimelineViewport v) look, {
    required (double, double, double, double, double) size,
    double centerMs = 0,
    String? selected,
    TimelineDrag Function(TimelineViewport v)? drag,
    int steps = 60,
  }) {
    final (width, height, top, bottom, scale) = size;
    final scene = TimelineScene(
      data: data,
      logicalDay: const LogicalDay(),
      strings: englishStrings,
    );
    final metrics = TimelineMetrics(
      width: width,
      height: height,
      insetTop: top,
      insetBottom: bottom,
      textScale: scale,
    );
    for (var i = 0; i < steps * 2; i++) {
      final part = 1 - (i / steps - 1).abs();
      final log = math.log(0.5) + part * math.log(5400 / 0.5);
      final viewport = TimelineViewport(
        centerMs: nowMs,
        logScale: log,
        width: width,
      ).placing(nowMs + centerMs, width * 0.6);
      final frame = scene.build(
        viewport: viewport,
        nowMs: nowMs,
        metrics: metrics,
        measurer: FakeMeasurer(scale),
        maxPxPerDay: 5400,
        seconds: i / 60,
        selectedId: selected,
        focus: selected == null ? 0 : 1,
        drag: drag?.call(viewport),
      );
      look(frame, metrics, viewport);
    }
  }

  void expectClear(TimelineFrame frame, TimelineMetrics m, TimelineViewport v, String what) {
    final clashes = clashesIn(frame, m);
    if (clashes.isNotEmpty) fail('$what at $v\n${clashes.take(5).join('\n')}');
  }

  for (final size in _sizes) {
    test('no text is crossed or overlapped at any zoom, ${size.$1} x ${size.$2}', () {
      for (var seed = 0; seed < 40; seed++) {
        final random = math.Random(seed);
        final data = randomData(random, now, points: 5 + random.nextInt(60));
        final center = (random.nextDouble() - 0.5) * 6 * kMsPerDay * random.nextInt(3);
        sweep(data, size: size, centerMs: center, (frame, m, v) {
          expectClear(frame, m, v, 'seed $seed');
        });
      }
    });

    test('nor while something is selected, ${size.$1} x ${size.$2}', () {
      for (var seed = 0; seed < 40; seed++) {
        final data = randomData(math.Random(seed), now);
        final id = seed.isEven
            ? data.points[seed % data.points.length].id
            : data.spans[seed % data.spans.length].id;
        sweep(data, size: size, selected: id, (frame, m, v) {
          expectClear(frame, m, v, 'seed $seed, $id selected');
        });
      }
    });

    test('nor while a task is dragged, ${size.$1} x ${size.$2}', () {
      for (var seed = 0; seed < 25; seed++) {
        final data = randomData(math.Random(seed), now);
        final task = data.points.firstWhere((p) => p.isTask && !p.isDone);
        sweep(
          data,
          size: size,
          drag: (v) {
            final x = v.width * (seed % 10) / 9;
            return TimelineDrag(
              id: task.id,
              target: DateTime.fromMillisecondsSinceEpoch(v.msAt(x).round()),
              x: x,
              dateOnly: seed.isEven,
            );
          },
          (frame, m, v) => expectClear(frame, m, v, 'seed $seed, dragging ${task.id}'),
        );
      }
    });
  }

  test('the sample life is clear too', () {
    for (final size in _sizes) {
      for (final id in [null, 'physics', 'tax', 'slides', 'exam', 'running']) {
        sweep(sampleData(), size: size, selected: id, steps: 200, (frame, m, v) {
          expectClear(frame, m, v, 'selected $id');
        });
      }
    }
  });

  test('a selected task on screen always has its name', () {
    for (var seed = 0; seed < 40; seed++) {
      final data = randomData(math.Random(seed), now);
      final id = data.points[seed % data.points.length].id;
      sweep(data, size: _sizes[seed % 3], selected: id, (frame, m, v) {
        final at = frame.selectedAt;
        if (at == null || at.$1 < 0 || at.$1 > v.width) return;
        expect(
          frame.labels.where((l) => l.ownerId == id && l.opacity > 0.02),
          isNotEmpty,
          reason: 'seed $seed, $id at $v',
        );
      });
    }
  });

  test('labels settle when the view rests', () {
    final data = sampleData();
    for (var i = 0; i < 120; i++) {
      final viewport = TimelineViewport(
        centerMs: nowMs,
        logScale: math.log(0.5) + i / 120 * math.log(10800),
        width: 390,
      );
      final scene = TimelineScene(
        data: data,
        logicalDay: const LogicalDay(),
        strings: englishStrings,
      );
      for (var frame = 0; frame < 30; frame++) {
        scene.build(
          viewport: viewport.panBy(frame == 0 ? 60 : 0),
          nowMs: nowMs,
          metrics: TimelineMetrics(width: 390, height: 844),
          measurer: const FakeMeasurer(),
          maxPxPerDay: 5400,
          seconds: frame / 60,
        );
      }
      expect(scene.memory.isSettling, isFalse, reason: '$viewport');
    }
  });
}
