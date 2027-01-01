import 'package:flutter/rendering.dart';

import '../engine/geometry.dart';
import '../engine/timeline_viewport.dart';
import '../scene/timeline_frame.dart';
import '../scene/timeline_metrics.dart';
import '../timeline_colors.dart';
import 'item_painter.dart';
import 'text_cache.dart';
import 'thread_painter.dart';

/// One picture to paint: a frame and how it is shown.
class TimelinePicture {
  /// Bundles a frame with its opacity and progress.
  const TimelinePicture({
    required this.frame,
    required this.metrics,
    this.opacity = 1,
    this.arrival = 1,
    this.focus = 0,
  });

  /// What to paint.
  final TimelineFrame frame;

  /// Where everything stands.
  final TimelineMetrics metrics;

  /// The opacity of the whole, for a cross-fade between two views.
  final double opacity;

  /// How far the first appearance has got, 0 to 1.
  final double arrival;

  /// How far the selection has taken over, 0 to 1.
  final double focus;
}

/// Paints the timeline. It repaints when [repaint] fires and asks
/// [pictureFor] for the frame of the moment.
class TimelinePainter extends CustomPainter {
  /// Creates the painter.
  TimelinePainter({required this.pictureFor, required this.texts, required super.repaint});

  /// Builds the picture for a size.
  final TimelinePicture Function(Size size) pictureFor;

  /// Laid out text.
  final TimelineTextCache texts;

  @override
  void paint(Canvas canvas, Size size) {
    final picture = pictureFor(size);
    final frame = picture.frame;
    final m = picture.metrics;
    if (picture.opacity <= 0) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final fades = picture.opacity < 1;
    if (fades) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = TimelineColors.ground.withValues(alpha: picture.opacity),
      );
    }

    // The thread draws in from the left; everything else arrives with it.
    final arrival = picture.arrival;
    final until = frame.nowX.clamp(-60.0, size.width + 60) * smoothRamp(arrival, 0, 0.8);
    final rest = smoothRamp(arrival, 0.45, 1);
    final flare = 1 + 0.5 * (1 - (2 * smoothRamp(arrival, 0.55, 1) - 1).abs());
    final dim = 1 - 0.5 * picture.focus;

    final thread = ThreadPainter(focus: picture.focus);
    final items = ItemPainter(texts, focus: picture.focus);
    _paintAxis(canvas, frame, m, rest);
    thread
      ..paintGlow(canvas, frame, m, until, dim)
      ..paintBars(canvas, frame, m, until);
    items
      ..paintBranches(canvas, frame, m, rest)
      ..paintPendants(canvas, frame, m, rest);
    thread.paintAhead(canvas, frame, m, dim);
    items.paintBlocks(canvas, frame, m, rest);
    thread
      ..paintThread(canvas, frame, m, until, dim)
      ..paintDeadlines(canvas, frame, m, rest)
      ..paintNow(canvas, frame, m, smoothRamp(arrival, 0.5, 0.85), arrival < 1 ? flare : 1);
    items.paintBeads(canvas, frame, rest);
    for (final label in frame.labels) {
      _paintLabel(canvas, label, rest);
    }
    final deadline = frame.deadlineThread;
    if (deadline != null) items.paintDeadlineThread(canvas, deadline, rest, picture.focus);
    final handles = frame.handles;
    if (handles != null) items.paintHandles(canvas, handles, m, rest);
    final opening = frame.opening;
    if (opening != null) items.paintOpening(canvas, opening, m, rest);
    final drag = frame.drag;
    if (drag != null) items.paintDrag(canvas, drag, 1);

    if (fades) canvas.restore();
    canvas.restore();
  }

  void _paintAxis(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double opacity) {
    final top = m.axisY + 13 * m.textScale;
    for (final mark in frame.marks) {
      final alpha = mark.strength * opacity;
      if (alpha <= 0.01) continue;
      if (mark.isBoundary) {
        // Beside the heading, and again under the labels it would cross.
        canvas.drawRect(
          Rect.fromLTRB(
            mark.x - 0.5,
            m.contextY - 9 * m.textScale,
            mark.x + 0.5,
            m.contextY + 9 * m.textScale,
          ),
          Paint()..color = TimelineColors.mark.withValues(alpha: 0.42 * alpha),
        );
      }
      final bottom = top + (mark.isBoundary ? 14 : 7);
      final rect = Rect.fromLTRB(mark.x - 0.5, top, mark.x + 0.5, bottom);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              TimelineColors.mark.withValues(
                alpha: (mark.isBoundary ? 0.42 : TimelineColors.mark.a) * alpha,
              ),
              TimelineColors.mark.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
    for (final label in frame.axis) {
      _paintLabel(canvas, label, opacity);
    }
    final chip = frame.nowChip;
    if (chip != null && opacity > 0) {
      final rect = _rect(chip.box);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
        Paint()..color = TimelineColors.neutral.withValues(alpha: opacity),
      );
      final text = texts.painter(chip.text, opacity);
      text?.paint(canvas, rect.center - Offset(text.width / 2, text.height / 2));
    }
  }

  void _paintLabel(Canvas canvas, PlacedLabel label, double opacity) {
    texts
        .painter(label.text, label.opacity * opacity)
        ?.paint(canvas, Offset(label.box.left, label.box.top));
  }

  static Rect _rect(Box box) => Rect.fromLTRB(box.left, box.top, box.right, box.bottom);

  @override
  bool shouldRepaint(TimelinePainter oldDelegate) =>
      oldDelegate.pictureFor != pictureFor || oldDelegate.texts != texts;
}
