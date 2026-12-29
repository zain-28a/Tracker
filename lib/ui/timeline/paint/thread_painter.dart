import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../scene/timeline_frame.dart';
import '../scene/timeline_metrics.dart';
import '../timeline_colors.dart';
import 'light.dart';

/// Paints the thread: lit and solid up to now, thin and quiet after it, with
/// logged time in colour and the bead of light between the two.
class ThreadPainter {
  /// Creates the painter; it holds no state.
  const ThreadPainter();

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

  /// The thread itself and the logged ranges on it.
  void paintThread(
    Canvas canvas,
    TimelineFrame frame,
    TimelineMetrics m,
    double until,
    double dim,
  ) {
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
    final half = span.isSelected ? 7.0 : 5.0;
    // Neighbours stay apart, and a sliver stays visible.
    final inset = math.min(0.75, (right - span.left) / 4);
    final rect = Rect.fromLTRB(span.left + inset, y - half, right - inset, y + half);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(math.min(half, rect.width / 2)));
    canvas
      ..drawRRect(
        shape.inflate(2),
        Paint()
          ..color = span.color.withValues(alpha: (span.isSelected ? 0.85 : 0.5) * span.opacity)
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
          ..color = TimelineColors.neutral.withValues(alpha: span.opacity),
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

  /// Deadline marks: a post through the thread with a pennant, so that shape
  /// alone tells them from everything else.
  void paintDeadlines(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double opacity) {
    final y = m.threadY;
    for (final mark in frame.deadlines) {
      final alpha = mark.opacity * opacity;
      if (alpha <= 0) continue;
      final color = mark.color.withValues(alpha: alpha);
      final top = y - (mark.isSelected ? 22 : 19);
      final reach = mark.isSelected ? 11.0 : 8.5;
      canvas
        ..drawLine(
          Offset(mark.x, top),
          Offset(mark.x, y + 7),
          Paint()
            ..color = TimelineColors.ground.withValues(alpha: alpha)
            ..strokeWidth = 5,
        )
        ..drawLine(
          Offset(mark.x, top),
          Offset(mark.x, y + 6),
          Paint()
            ..color = color
            ..strokeWidth = 1.75
            ..strokeCap = StrokeCap.round,
        )
        ..drawPath(
          Path()
            ..moveTo(mark.x, top - 0.75)
            ..lineTo(mark.x + reach, top + reach * 0.42)
            ..lineTo(mark.x, top + reach * 0.9)
            ..close(),
          Paint()..color = color,
        );
      if (mark.isSelected) Light.halo(canvas, Offset(mark.x, y), 26, mark.color, 0.4 * alpha);
    }
  }
}
