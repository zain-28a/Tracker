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
import 'support/continuity.dart';
import 'support/fake_measurer.dart';
import 'support/random_data.dart';
import 'support/reported_case.dart';

const double _width = 390;

/// Sweeps the camera in small steps and holds every frame against the one
/// before: nothing may change shape, jump, appear or vanish at once.
void main() {
  // As in the app: the Timeline tab gives the picture about 380 pixels.
  final metrics = TimelineMetrics(width: _width, height: 380, insetTop: 0, insetBottom: 20);
  final tall = TimelineMetrics(width: _width, height: 844, insetTop: 84, insetBottom: 104);

  TimelineFrame Function(TimelineViewport) filming(
    TimelineData data,
    DateTime now, {
    String? selected,
    TimelineMetrics? m,
    double focus = 1,
  }) {
    final scene = TimelineScene(
      data: data,
      logicalDay: const LogicalDay(),
      strings: englishStrings,
    );
    var seconds = 0.0;
    return (viewport) => scene.build(
      viewport: viewport,
      nowMs: msOf(now),
      metrics: m ?? metrics,
      measurer: const FakeMeasurer(),
      maxPxPerDay: 5400,
      seconds: seconds += 1 / 60,
      selectedId: selected,
      focus: selected == null ? 0 : focus,
    );
  }

  /// Pans from [from] to [to] pixels away from now and back.
  List<String> pan(
    TimelineFrame Function(TimelineViewport) film,
    DateTime now,
    double ppd, {
    required int from,
    required int to,
    int step = 1,
    void Function(TimelineFrame frame, double nowX)? look,
  }) {
    final leaps = <String>[];
    TimelineFrame? before;
    final there = [for (var x = from; x <= to; x += step) x];
    var last = from;
    // Rest first, so that labels have appeared.
    for (final x in [...List.filled(20, from), ...there, ...there.reversed]) {
      final viewport = TimelineViewport(
        centerMs: msOf(now),
        logScale: math.log(ppd),
        width: _width,
      ).panBy(-x.toDouble());
      final frame = film(viewport);
      look?.call(frame, viewport.xOf(msOf(now)));
      if (before != null) {
        leaps
          ..addAll(
            leapsBetween(
              before,
              frame,
              width: _width,
              step: step.toDouble(),
            ).map((leap) => 'at $x: $leap'),
          )
          ..addAll(
            bentLines(
              before,
              frame,
              width: _width,
              dx: (last - x).toDouble(),
            ).map((leap) => 'at $x: $leap'),
          );
      }
      before = frame;
      last = x;
    }
    return leaps;
  }

  List<String> zoom(
    TimelineFrame Function(TimelineViewport) film,
    DateTime now, {
    double focalX = _width / 2,
  }) {
    final leaps = <String>[];
    TimelineFrame? before;
    final logs = [for (var log = math.log(1.0); log < math.log(5000); log += 0.004) log];
    for (final log in [...List.filled(20, logs.first), ...logs, ...logs.reversed]) {
      final frame = film(
        TimelineViewport(
          centerMs: msOf(now),
          logScale: log,
          width: _width,
        ).placingAtScale(msOf(now), focalX, log),
      );
      if (before != null) {
        leaps.addAll(
          leapsBetween(
            before,
            frame,
            width: _width,
            step: 2,
          ).map((leap) => 'at ${math.exp(log).toStringAsFixed(1)} px/day: $leap'),
        );
      }
      before = frame;
    }
    return leaps;
  }

  void expectNone(List<String> leaps, String reason) {
    if (leaps.isNotEmpty) {
      fail('$reason: ${leaps.length} leaps\n${leaps.take(12).join('\n')}');
    }
  }

  for (final selected in [null, 'physics', 'math', 'chemistry', 'french']) {
    test('the reported days pan without a leap, $selected selected', () {
      for (final ppd in [120.0, 390.0]) {
        final film = filming(reportedCase(), reportedNow, selected: selected);
        expectNone(
          pan(film, reportedNow, ppd, from: (-2.5 * ppd).round(), to: (5 * ppd).round()),
          '$ppd px/day',
        );
      }
    });

    test('and zoom without one, $selected selected', () {
      for (final focalX in [30.0, 300.0]) {
        final film = filming(reportedCase(), reportedNow, selected: selected);
        expectNone(zoom(film, reportedNow, focalX: focalX), 'now at $focalX');
      }
    });
  }

  test('a selection comes and goes without a leap', () {
    for (final (data, now, ids) in [
      (reportedCase(), reportedNow, ['physics', 'math', 'chemistry']),
      (sampleData(), sampleNow, ['physics', 'tax', 'slides', 'exam']),
    ]) {
      for (final id in ids) {
        for (final ppd in [60.0, 390.0]) {
          final scene = TimelineScene(
            data: data,
            logicalDay: const LogicalDay(),
            strings: englishStrings,
          );
          TimelineFrame? before;
          final steps = [for (var i = 0; i <= 40; i++) i / 40];
          var seconds = 0.0;
          for (final focus in [...List.filled(20, 0.0), ...steps, ...steps.reversed]) {
            final frame = scene.build(
              viewport: TimelineViewport(
                centerMs: msOf(now),
                logScale: math.log(ppd),
                width: _width,
              ),
              nowMs: msOf(now),
              metrics: metrics,
              measurer: const FakeMeasurer(),
              maxPxPerDay: 5400,
              seconds: seconds += 1 / 60,
              selectedId: id,
              focus: focus,
            );
            if (before != null) {
              expectNone(
                leapsBetween(before, frame, width: _width, step: 0),
                '$id at $ppd px/day, focus $focus',
              );
            }
            before = frame;
          }
        }
      }
    }
  });

  test('the sample life pans and zooms without a leap', () {
    for (final selected in [null, 'physics', 'tax', 'slides', 'exam', 'running']) {
      for (final ppd in [60.0, 390.0]) {
        final film = filming(sampleData(), sampleNow, selected: selected, m: tall);
        expectNone(
          pan(film, sampleNow, ppd, from: -900, to: 900),
          '$selected selected, $ppd px/day',
        );
      }
    }
  });

  test('random lives pan without a leap', () {
    for (var seed = 0; seed < 8; seed++) {
      final data = randomData(math.Random(seed), sampleNow, points: 30);
      final selected = seed.isEven ? null : data.points[seed].id;
      for (final ppd in [60.0, 390.0]) {
        final film = filming(
          data,
          sampleNow,
          selected: selected,
          m: seed % 3 == 0 ? metrics : tall,
        );
        expectNone(
          pan(film, sampleNow, ppd, from: -700, to: 700),
          'seed $seed, $selected selected, $ppd px/day',
        );
      }
    }
  });
}
