import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:disciline/ui/timeline/timeline.dart';

/// Made-up data without any plan behind it: crowded moments, long gaps, zero
/// lengths, everything postponed at once.
TimelineData randomData(math.Random random, DateTime now, {int points = 40, int spans = 60}) {
  // Most things happen near now, some very far away.
  DateTime at() {
    final reach = math.pow(10, random.nextDouble() * 3.6 + 1.5).toDouble();
    final minutes = (random.nextDouble() * 2 - 1.05) * reach;
    return now.add(Duration(minutes: minutes.round()));
  }

  const colors = [Color(0xFF7FA2FF), Color(0xFF62D2A2), Color(0xFFE3B25A)];
  String title() => 'word ' * (1 + random.nextInt(5));
  return TimelineData(
    spans: [
      for (var i = 0; i < spans; i++)
        () {
          final start = now.subtract(at().difference(now).abs() + const Duration(minutes: 1));
          final end = start.add(Duration(minutes: random.nextInt(240)));
          return TimelineSpan(
            id: 's$i',
            title: title(),
            color: colors[random.nextInt(3)],
            start: start,
            end: random.nextInt(30) == 0 || end.isAfter(now) ? null : end,
          );
        }(),
    ],
    points: [
      for (var i = 0; i < points; i++)
        () {
          final isTask = random.nextInt(3) > 0;
          final start = i > 0 && random.nextInt(8) == 0 ? now : at();
          final isMoved = isTask && random.nextInt(3) == 0;
          final before = now.difference(at()).abs();
          return TimelinePoint(
            id: 'p$i',
            title: title(),
            kind: isTask
                ? TimelinePointKind.task
                : const [
                    TimelinePointKind.appointment,
                    TimelinePointKind.appointment,
                    TimelinePointKind.log,
                    TimelinePointKind.deadline,
                  ][i % 4],
            color: random.nextBool() ? colors[random.nextInt(3)] : null,
            start: start,
            end: random.nextBool() ? start.add(Duration(minutes: random.nextInt(600))) : null,
            allDay: random.nextInt(6) == 0,
            originalStart: isMoved ? start.subtract(before) : null,
            postponements: isMoved ? 1 + random.nextInt(4) : 0,
            deadline: isTask && random.nextInt(3) == 0 ? at() : null,
            completedAt: isTask && start.isBefore(now) && random.nextInt(5) > 0 ? start : null,
          );
        }(),
    ],
  );
}
