import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../scene/timeline_frame.dart';
import '../scene/timeline_metrics.dart';
import '../timeline_colors.dart';
import 'item_painter.dart';
import 'light.dart';

/// Paints the thread: lit and solid up to now, thin and quiet after it, with
/// logged time in colour and the bead of light between the two.
class ThreadPainter {
  /// Creates the painter.
  const ThreadPainter({this.focus = 1});

  /// How far the selection has taken over, 0 to 1.
  final double focus;

  static const double _core = 4;
  static const double _glowReach = 38;

  /// The light behind everything. [until] is how far the thread has drawn in.
  void paintGlow(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double until, double dim) {
    if (until <= 0) return;
    final y = m.threadY;
    canvas.drawRect(
      Rect.fromLTRB(0, y - _glowReach, until, y + _glowReach),
      Paint()..shader = Light.bandShader(TimelineColors.neutral, y, _glowReach, 0.42 * dim),
    );
  }

  /// Bars of logged time, seen from far away.
  void paintBars(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double until) {
    final y = m.threadY;
    for (final bar in frame.bars) {
      if (bar.left > until) continue;
      final right = math.max(math.min(bar.right, until), bar.left + 0.8);
      final radius = Radius.circular(math.min(2.5, (right - bar.left) / 2));
      // Outermost colour first; each nearer one covers its middle.
      for (final (color, reach) in bar.parts.reversed) {
        final rect = Rect.fromLTRB(bar.left, y - reach, right, y + reach);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, radius),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.78 * bar.opacity),
                TimelineColors.hot(color, 0.25).withValues(alpha: bar.opacity),
                color.withValues(alpha: 0.78 * bar.opacity),
              ],
            ).createShader(rect),
        );
      }
    }
  }

  /// The thread ahead of now.
  void paintAhead(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double dim) {
    final y = m.threadY;
    final nowX = frame.nowX;
    if (nowX < m.width) {
      final from = math.max(nowX, 0.0);
      final ahead = Paint()
        ..color = TimelineColors.ahead.withValues(alpha: TimelineColors.ahead.a * dim)
        ..strokeWidth = 1.5;
      canvas.drawLine(Offset(from, y), Offset(m.width, y), ahead);
      for (final mark in frame.graduations) {
        final reach = mark.isBoundary ? 4.5 : 2.5;
        canvas.drawLine(
          Offset(mark.x, y - reach),
          Offset(mark.x, y + reach),
          Paint()
            ..color = TimelineColors.ahead.withValues(alpha: 0.34 * mark.strength * dim)
            ..strokeWidth = 1,
        );
      }
    }
  }

  /// The lit thread up to now and the logged ranges on it.
  void paintThread(
    Canvas canvas,
    TimelineFrame frame,
    TimelineMetrics m,
    double until,
    double dim,
  ) {
    final y = m.threadY;
    if (until > 0) {
      canvas.drawRect(
        Rect.fromLTRB(-4, y - _core / 2, until, y + _core / 2),
        Paint()..color = TimelineColors.neutral.withValues(alpha: 0.35 + 0.65 * dim),
      );
    }
    for (final span in frame.spans) {
      if (span.left < until) _paintSpan(canvas, span, y, until);
    }
  }

  void _paintSpan(Canvas canvas, SpanShape span, double y, double until) {
    final right = math.min(span.right, until);
    final half = span.isSelected ? 5 + 2 * focus : 5.0;
    // Neighbours stay apart, and a sliver stays visible.
    final inset = math.min(0.75, (right - span.left) / 4);
    final rect = Rect.fromLTRB(span.left + inset, y - half, right - inset, y + half);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(math.min(half, rect.width / 2)));
    canvas
      ..drawRRect(
        shape.inflate(2),
        Paint()
          ..color = span.color.withValues(
            alpha: (span.isSelected ? 0.5 + 0.35 * focus : 0.5) * span.opacity,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawRRect(
        shape.inflate(1.5),
        Paint()..color = TimelineColors.ground.withValues(alpha: span.opacity),
      )
      ..drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              span.color.withValues(alpha: span.opacity),
              TimelineColors.hot(span.color, 0.62).withValues(alpha: span.opacity),
              span.color.withValues(alpha: span.opacity),
            ],
            stops: const [0.08, 0.5, 0.92],
          ).createShader(rect),
      );
    if (span.isSelected) {
      canvas.drawRRect(
        shape.inflate(4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = TimelineColors.neutral.withValues(alpha: span.opacity * focus),
      );
    }
  }

  /// The bead of light that is now. [flare] is 1 at rest and more while the
  /// thread arrives.
  void paintNow(
    Canvas canvas,
    TimelineFrame frame,
    TimelineMetrics m,
    double opacity,
    double flare,
  ) {
    final center = Offset(frame.nowX, m.threadY);
    if (center.dx < -60 || center.dx > m.width + 60 || opacity <= 0) return;
    const white = TimelineColors.neutral;
    Light.halo(canvas, center, 54 * flare, white, 0.5 * opacity);
    // A short beam up and down ties the bead to the time on the axis.
    final beam = Rect.fromCenter(center: center, width: 1.5, height: 88 * flare);
    canvas
      ..drawRect(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              white.withValues(alpha: 0),
              white.withValues(alpha: 0.7 * opacity),
              white.withValues(alpha: 0),
            ],
          ).createShader(beam),
      )
      ..drawCircle(center, 7.5, Paint()..color = white.withValues(alpha: opacity));
  }

  /// Deadline marks, each afloat over its moment on a fine tether.
  void paintDeadlines(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double opacity) {
    final y = m.threadY;
    for (final mark in frame.deadlines) {
      final alpha = mark.opacity * opacity;
      if (alpha <= 0) continue;
      final center = Offset(mark.x, y - TimelineMetrics.deadlineRise);
      final tether = Rect.fromLTRB(mark.x - 0.6, center.dy + 5, mark.x + 0.6, y + 3);
      canvas.drawRect(
        tether,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              mark.color.withValues(alpha: 0.9 * alpha),
              mark.color.withValues(alpha: 0.35 * alpha),
            ],
          ).createShader(tether),
      );
      if (mark.isSelected) Light.halo(canvas, center, 26, mark.color, 0.4 * alpha * focus);
      ItemPainter.paintDiamond(
        canvas,
        center,
        mark.color,
        alpha,
        reach: TimelineMetrics.deadlineReach + (mark.isSelected ? 1.5 * focus : 0),
      );
    }
  }
}
