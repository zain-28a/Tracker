import 'package:flutter/painting.dart';

import '../engine/geometry.dart';
import '../scene/branch_builder.dart';
import '../scene/timeline_frame.dart';
import '../scene/timeline_metrics.dart';
import '../scene/timeline_text.dart';
import '../timeline_colors.dart';
import 'light.dart';
import 'text_cache.dart';

/// Paints what belongs to single items: branches, beads, pendants, the thread to
/// a deadline and the task under the finger.
class ItemPainter {
  /// Paints with text from [texts].
  const ItemPainter(this.texts);

  /// Laid out text.
  final TimelineTextCache texts;

  /// Branches, outermost first, each with a dark edge so that two that cross
  /// read as one passing over the other.
  void paintBranches(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double opacity) {
    final ordered = [...frame.branches]
      ..sort((a, b) {
        if (a.isSelected != b.isSelected) return a.isSelected ? 1 : -1;
        return a.curve.levelY.compareTo(b.curve.levelY);
      });
    for (final branch in ordered) {
      final alpha = branch.opacity * opacity;
      if (alpha <= 0.01) continue;
      final curve = branch.curve;
      final path = _path(curve);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..shader = _edge(m, alpha),
      );
      final width = branch.isSelected
          ? 3.0
          : branch.isDone
          ? 1.5
          : 2.25;
      Light.stroke(
        canvas,
        path,
        color: branch.color,
        width: width,
        opacity: alpha * (branch.isDone ? 0.5 : 1),
        shader: _along(branch, frame.nowX),
        glow: branch.isDone ? 0 : (branch.isSelected ? 1.8 : 1),
      );
      if (branch.isOpen) _paintOpenEnd(canvas, curve, branch.color, alpha, width);
    }
  }

  /// The dark edge of a branch. It is gone where the branch meets the thread:
  /// there it would cut into the light and the bars.
  static Shader _edge(TimelineMetrics m, double alpha) {
    final top = m.threadY - m.barReach - 22;
    final bottom = m.threadY - m.barReach + 2;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        TimelineColors.ground.withValues(alpha: alpha),
        TimelineColors.ground.withValues(alpha: 0),
      ],
    ).createShader(Rect.fromLTRB(0, top, 1, bottom));
  }

  static Path _path(BranchCurve curve) {
    final path = Path()..moveTo(curve.startX, curve.threadY);
    void add(CurveSegment s) => path.cubicTo(s.x1, s.y1, s.x2, s.y2, s.x3, s.y3);
    add(curve.outward);
    path.lineTo(curve.levelEndX, curve.levelY);
    final inward = curve.inward;
    if (inward != null) add(inward);
    return path;
  }

  /// A branch gathers light on its way: dim where the plan was left, full at
  /// its tip; past now it is only a plan again.
  static Shader _along(BranchShape branch, double nowX) {
    final curve = branch.curve;
    final from = curve.startX;
    final to = curve.endX <= from ? from + 1 : curve.endX;
    final color = branch.color;
    final dim = color.withValues(alpha: 0.45);
    if (branch.isOpen || nowX >= to) {
      return LinearGradient(
        colors: [dim, color, color],
        stops: const [0, 0.5, 1],
      ).createShader(Rect.fromLTRB(from, 0, to, 1));
    }
    if (nowX <= from) {
      return LinearGradient(colors: [color.withValues(alpha: 0.4), color.withValues(alpha: 0.7)])
          .createShader(Rect.fromLTRB(from, 0, to, 1));
    }
    final now = (nowX - from) / (to - from);
    return LinearGradient(
      colors: [dim, color, color.withValues(alpha: 0.6), color.withValues(alpha: 0.6)],
      stops: [0, now, now + (1 - now) * 0.25, 1],
    ).createShader(Rect.fromLTRB(from, 0, to, 1));
  }

  void _paintOpenEnd(Canvas canvas, BranchCurve curve, Color color, double alpha, double width) {
    final from = curve.endX;
    const run = BranchBuilder.openRun;
    canvas.drawLine(
      Offset(from, curve.levelY),
      Offset(from + run, curve.levelY),
      Paint()
        ..strokeWidth = width
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTRB(from, 0, from + run, 1)),
    );
  }

  static double _blockOf(TimelineFrame frame, String? id) {
    for (final block in frame.blocks) {
      if (block.id == id) return 1;
    }
    return 0;
  }

  /// Beads on the thread and tips of branches.
  void paintBeads(Canvas canvas, TimelineFrame frame, double opacity) {
    for (final bead in frame.beads) {
      final alpha = bead.opacity * opacity;
      if (alpha <= 0.01) continue;
      final center = Offset(bead.x, bead.y);
      Paint fill(Color color) => Paint()..color = color.withValues(alpha: color.a * alpha);
      Paint ring(Color color, double width) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color.withValues(alpha: color.a * alpha);

      if (bead.isSelected) Light.halo(canvas, center, 30, bead.color, 0.55 * alpha);
      switch (bead.kind) {
        case BeadKind.group:
          final lit = bead.isPast;
          canvas
            ..drawCircle(center, 12.5, fill(TimelineColors.ground))
            // Never a white disc: that is what now looks like.
            ..drawCircle(center, 10, fill(TimelineColors.groupFace))
            ..drawCircle(
              center,
              9.5,
              lit
                  ? ring(TimelineColors.neutral, 1.75)
                  : ring(TimelineColors.neutral.withValues(alpha: 0.5), 1.25),
            );
          final label = texts.painter(
            TimelineText(TimelineTextRole.count, '${bead.count}', color: TimelineColors.neutral),
            alpha,
          );
          label?.paint(canvas, center - Offset(label.width / 2, label.height / 2));
        case BeadKind.task:
          canvas
            ..drawCircle(center, 8.5, fill(TimelineColors.ground))
            ..drawCircle(center, 5.5, ring(bead.color, 2.5));
        case BeadKind.done:
          canvas
            ..drawCircle(center, 7, fill(TimelineColors.ground))
            ..drawCircle(center, 4.5, fill(bead.color));
        case BeadKind.log:
          canvas
            ..drawCircle(center, 5, fill(TimelineColors.ground))
            ..drawCircle(center, 3, fill(bead.color));
        case BeadKind.deadline:
          paintDiamond(canvas, center, bead.color, alpha, reach: 8);
        case BeadKind.appointment:
          final block = _blockOf(frame, bead.id);
          if (block > 0.99) break;
          RRect capsule(double w, double h) => RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: w, height: h),
            Radius.circular(w / 2),
          );
          canvas
            ..drawRRect(capsule(9, 20), fill(TimelineColors.ground))
            ..drawRRect(capsule(4.5, 15), fill(bead.color));
      }
      if (bead.isSelected && _blockOf(frame, bead.id) == 0) {
        final radius = bead.kind == BeadKind.group ? 14.5 : 11.0;
        canvas.drawCircle(center, radius, ring(TimelineColors.neutral, 1.5));
      }
    }
  }

  /// Pendants: a stem of light that leaves its bead, bends into the line of
  /// the title and ends in a drop.
  void paintPendants(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double opacity) {
    for (final pendant in frame.pendants) {
      final alpha = pendant.opacity * opacity;
      if (alpha <= 0.01 || !pendant.showsStem) continue;
      _paintStem(canvas, pendant, m, alpha);
    }
  }

  static const double _bend = 9;

  static void _paintStem(Canvas canvas, PendantShape p, TimelineMetrics m, double alpha) {
    final top = m.threadY + 9;
    final end = p.stemX + p.side * 11;
    final path = Path()
      ..moveTo(p.stemX, top)
      ..lineTo(p.stemX, p.jointY - _bend)
      ..cubicTo(
        p.stemX,
        p.jointY - _bend * 0.4,
        p.stemX + p.side * _bend * 0.4,
        p.jointY,
        end,
        p.jointY,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            p.color.withValues(alpha: 0.7 * alpha),
            p.color.withValues(alpha: 0.26 * alpha),
            p.color.withValues(alpha: 0.9 * alpha),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromLTRB(0, top, 1, p.jointY)),
    );
    final drop = Offset(end, p.jointY);
    Light.halo(canvas, drop, 8, p.color, 0.35 * alpha);
    canvas.drawCircle(
      drop,
      2.25,
      Paint()..color = TimelineColors.hot(p.color, 0.35).withValues(alpha: alpha),
    );
  }

  /// Sleeves around the thread: the time an item takes, as a hollow of dark
  /// glass that what was logged runs through.
  void paintBlocks(Canvas canvas, TimelineFrame frame, TimelineMetrics m, double opacity) {
    for (final block in frame.blocks) {
      final alpha = block.opacity * opacity;
      if (alpha <= 0.01) continue;
      const half = 10.0;
      final rect = Rect.fromLTRB(block.left, m.threadY - half, block.right, m.threadY + half);
      final shape = RRect.fromRectAndRadius(rect, const Radius.circular(half));
      final quiet = block.isPast ? 0.55 : 1.0;
      canvas
        ..drawRRect(shape, Paint()..color = TimelineColors.ground.withValues(alpha: alpha))
        ..drawRRect(
          shape,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                block.color.withValues(alpha: 0.34 * alpha * quiet),
                block.color.withValues(alpha: 0.12 * alpha * quiet),
                block.color.withValues(alpha: 0.2 * alpha * quiet),
              ],
              stops: const [0, 0.6, 1],
            ).createShader(rect),
        )
        ..drawRRect(
          shape,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = block.isSelected ? 2 : 1.5
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                TimelineColors.hot(block.color, 0.3).withValues(alpha: alpha * quiet),
                block.color.withValues(alpha: 0.55 * alpha * quiet),
              ],
            ).createShader(rect),
        );
    }
  }

  /// A deadline mark: a ring of light cut to a diamond, afloat over its moment
  /// on a fine tether.
  static void paintDiamond(
    Canvas canvas,
    Offset center,
    Color color,
    double alpha, {
    double reach = TimelineMetrics.deadlineReach,
  }) {
    // The corners are turned softly: the edges stop a fifth short of them.
    Path diamond(double r) {
      const soft = 0.2;
      final corners = [Offset(0, -r), Offset(r, 0), Offset(0, r), Offset(-r, 0)];
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final corner = center + corners[i];
        final before = Offset.lerp(corner, center + corners[(i + 3) % 4], soft)!;
        final after = Offset.lerp(corner, center + corners[(i + 1) % 4], soft)!;
        i == 0 ? path.moveTo(before.dx, before.dy) : path.lineTo(before.dx, before.dy);
        path.quadraticBezierTo(corner.dx, corner.dy, after.dx, after.dy);
      }
      return path..close();
    }

    Light.halo(canvas, center, reach * 2.6, color, 0.3 * alpha);
    canvas
      ..drawPath(
        diamond(reach + 1.5),
        Paint()..color = TimelineColors.ground.withValues(alpha: alpha),
      )
      ..drawPath(
        diamond(reach - 0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color.withValues(alpha: alpha),
      )
      ..drawPath(
        diamond(reach * 0.36),
        Paint()..color = TimelineColors.hot(color, 0.6).withValues(alpha: alpha),
      );
  }

  /// The thread from the selected task to its deadline, [drawn] so far.
  void paintDeadlineThread(Canvas canvas, DeadlineThread thread, double opacity, double drawn) {
    final s = thread.curve;
    final whole = Path()
      ..moveTo(s.x0, s.y0)
      ..cubicTo(s.x1, s.y1, s.x2, s.y2, s.x3, s.y3);
    final alpha = thread.opacity * opacity;
    for (final metric in whole.computeMetrics()) {
      final path = drawn >= 1 ? whole : metric.extractPath(0, metric.length * drawn);
      Light.stroke(
        canvas,
        path,
        color: TimelineColors.hot(thread.color, 0.7),
        width: 1.25,
        opacity: alpha * 0.95,
        glow: 1.4,
      );
    }
    _paintPill(canvas, thread.label, thread.labelBox, thread.color, alpha);
  }

  /// The task under the finger with the branch it would make.
  void paintDrag(Canvas canvas, DragShape drag, double opacity) {
    final curve = drag.curve;
    if (curve != null) {
      Light.stroke(canvas, _path(curve), color: drag.color, width: 2.25, opacity: 0.8 * opacity);
    }
    final center = Offset(drag.x, drag.y);
    Light.halo(canvas, center, 42, drag.color, 0.6 * opacity);
    canvas
      ..drawCircle(center, 12, Paint()..color = TimelineColors.ground.withValues(alpha: opacity))
      ..drawCircle(
        center,
        8.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = drag.color.withValues(alpha: opacity),
      );
    _paintPill(canvas, drag.label, drag.labelBox, drag.color, opacity);
  }

  void _paintPill(Canvas canvas, TimelineText text, Box box, Color color, double opacity) {
    final rect = Rect.fromLTRB(box.left, box.top, box.right, box.bottom);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
    canvas
      ..drawRRect(
        shape.inflate(3),
        Paint()..color = TimelineColors.ground.withValues(alpha: opacity),
      )
      ..drawRRect(shape, Paint()..color = TimelineColors.groupFace.withValues(alpha: opacity))
      ..drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color.withValues(alpha: 0.7 * opacity),
      );
    final label = texts.painter(text, opacity);
    label?.paint(canvas, rect.center - Offset(label.width / 2, label.height / 2));
  }
}
