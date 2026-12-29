import 'dart:math' as math;

import '../engine/geometry.dart';
import '../engine/timeline_index.dart';
import '../timeline_colors.dart';
import 'axis_builder.dart';
import 'branch_builder.dart';
import 'pendant_builder.dart';
import 'frame_context.dart';
import 'thread_builder.dart';
import 'timeline_frame.dart';
import 'timeline_metrics.dart';
import 'timeline_text.dart';

/// Turns data, view and time into a [TimelineFrame].
///
/// The order is what keeps text clear: everything that is a line or a mark is
/// placed first and entered in the obstacle fields, then labels are placed
/// from the most to the least important, and one that finds no clear place is
/// left out.
class FrameBuilder {
  /// Creates a builder. It keeps measured widths between frames.
  FrameBuilder();

  final AxisBuilder _axis = AxisBuilder();
  static const BranchBuilder _branches = BranchBuilder();
  static const PendantBuilder _pendants = PendantBuilder();
  static const ThreadBuilder _thread = ThreadBuilder();

  /// Forgets measured widths, after a change of language or text size.
  void reset() => _axis.reset();

  /// Builds the frame for [c]. [seconds] is a steady clock for labels that
  /// fade in.
  TimelineFrame build(FrameContext c, {required double seconds}) {
    c.memory.begin(seconds);
    final y = c.metrics.threadY;
    c.above
      ..addSegment(-50, y, c.viewport.width + 50, y, width: 14)
      ..addBox(Box(c.nowX - 16, y - 16, c.nowX + 16, y))
      ..addSegment(c.nowX, y, c.nowX, y - c.metrics.beamReach);
    c.below
      ..addBox(Box(c.nowX - 11, y, c.nowX + 11, y + 11))
      ..addSegment(c.nowX, y, c.nowX, y + c.metrics.beamReach);

    _axis.build(c);
    _thread.buildActivity(c);
    final requests = _branches.buildShapes(c);
    _thread.buildDeadlines(c);
    _pendants.build(c);
    _addDeadlineThread(c);
    _addDrag(c);
    _addOpening(c);
    _branches.buildLabels(c, requests);
    _thread
      ..buildDeadlineLabels(c)
      ..buildSpanLabels(c);
    return c.frame;
  }

  /// The thread from the selected task to its deadline, with the time left.
  void _addDeadlineThread(FrameContext c) {
    final id = c.selectedId;
    final at = c.frame.selectedAt;
    final point = id == null ? null : c.index.points[id];
    if (point == null || c.focus <= 0 || c.drag != null) return;
    if (!point.isTask || point.isDone || point.deadline == null) return;
    // A task off screen still pulls on its thread from where it is.
    final (x, y) =
        at ??
        (
          c.viewport.xOf(c.index.overdue.contains(point.id) ? c.nowMs : c.index.anchors[point.id]!),
          c.metrics.threadY,
        );
    final width = c.viewport.width;
    final deadlineMs = msOf(point.deadline!);
    final endX = c.viewport.xOf(deadlineMs);
    if (math.max(x, endX) < 0 || math.min(x, endX) > width) return;

    final threadY = c.metrics.threadY;
    const markTop = TimelineMetrics.deadlineRise + TimelineMetrics.deadlineReach;
    final endY = threadY - markTop;
    final CurveSegment curve;
    if (y < threadY - 1) {
      // From the tip of an overdue branch: on along its lane, then down.
      final reach = (endX - x) * 0.75;
      curve = CurveSegment(x, y, x + reach, y, endX, y + (endY - y) * 0.2, endX, endY);
    } else {
      final top = c.metrics.laneY(c.metrics.maxLanes);
      final rise = math.min(threadY - top, 34 + (endX - x).abs() * 0.24);
      curve = CurveSegment(x, y - 7, x, y - rise * 1.25, endX, y - rise * 1.25, endX, endY);
    }

    final left = Duration(milliseconds: (deadlineMs - c.nowMs).round());
    final label = TimelineText(
      TimelineTextRole.pill,
      left.isNegative ? c.strings.timePast(-left) : c.strings.timeLeft(left),
    );
    final labelWidth = c.measurer.widthOf(label) + 20;
    final labelHeight = c.measurer.heightOf(TimelineTextRole.pill) + 6;
    final box = _pillPlace(c, curve, labelWidth, labelHeight, point.id);
    c.above
      ..addCubic(curve, owner: 'thread')
      ..addBox(box, owner: 'thread');
    c.frame.deadlineThread = DeadlineThread(
      curve,
      point.color ?? TimelineColors.neutral,
      c.focus,
      label,
      box,
    );
  }

  /// Where the time left goes: on the thread, as near as possible to the
  /// middle of the part on screen, clear of the node, the mark and whatever
  /// else is there.
  static Box _pillPlace(
    FrameContext c,
    CurveSegment curve,
    double width,
    double height,
    String owner,
  ) {
    final screen = c.viewport.width;
    final (from, to) = (math.min(curve.x0, curve.x3), math.max(curve.x0, curve.x3));
    final wantedX = (math.max(0.0, from) + math.min(screen, to)) / 2;
    final highest = c.metrics.captionY + height;
    Box boxAt(double x, double y) => Box.at(
      (x - width / 2).clamp(8.0, math.max(8.0, screen - width - 8)),
      math.max(highest, y) - height / 2,
      width,
      height,
    );
    final points = [for (var i = 1; i < 32; i++) curve.at(i / 32)]
      ..sort((a, b) => (a.$1 - wantedX).abs().compareTo((b.$1 - wantedX).abs()));
    // On the curve, else resting on top of it, else hanging from it.
    for (final lift in [0.0, -height / 2 - 2, height / 2 + 2, -height - 6]) {
      for (final (x, y) in points) {
        final box = boxAt(x, y + lift);
        if (c.above.clearance(box) > 2) return box;
      }
    }
    final (x, y) = points.first;
    return boxAt(x, y - height);
  }

  /// The dragged item: a task on the branch that dropping it would make,
  /// anything that takes time as a sleeve of the length it would have.
  void _addDrag(FrameContext c) {
    final drag = c.drag;
    if (drag == null) return;
    final point = c.index.points[drag.id];
    final span = c.index.spansById[drag.id];
    if (point == null && span == null) return;
    final color = point?.color ?? span?.color ?? TimelineColors.neutral;
    final isTask = point?.isTask ?? false;
    final threadY = c.metrics.threadY;
    BranchCurve? curve;
    if (isTask && drag.grip == TimelineGrip.whole) {
      final origin = c.viewport.xOf(
        TimelineIndex.anchorOf(point!, c.index.logicalDay, at: point.originalStart ?? point.start),
      );
      if (drag.x - origin > 10) {
        curve = BranchCurve(
          startX: origin,
          endX: drag.x,
          threadY: threadY,
          laneY: c.metrics.laneY(math.min(c.metrics.maxLanes, point.postponements + 1)),
          rejoins: true,
        );
      }
    }
    final isWhole = drag.grip == TimelineGrip.whole;
    final y = threadY - (isWhole ? 26 * drag.lift : 0);
    final label = TimelineText(
      TimelineTextRole.pill,
      isWhole
          ? c.strings.moment(drag.target, dateOnly: drag.dateOnly)
          : c.strings.stretch(drag.target, drag.end!),
    );
    final width = c.measurer.widthOf(label) + 22;
    final height = c.measurer.heightOf(TimelineTextRole.pill) + 8;
    final heldX = drag.grip == TimelineGrip.end ? drag.endX! : drag.x;
    final x = (heldX - width / 2).clamp(8.0, math.max(8.0, c.viewport.width - width - 8));
    // Well above the finger.
    final top = math.max(y - 36 - height, c.metrics.captionY + height / 2);
    final box = Box.at(x.toDouble(), top, width, height);
    if (curve != null) c.above.addBranch(curve);
    c.above
      ..addBox(box)
      ..addBox(Box(drag.x - 14, y - 14, math.max(drag.x, drag.endX ?? drag.x) + 14, y + 14));
    c.frame.drag = DragShape(
      curve,
      drag.x,
      y,
      color,
      label,
      box,
      endX: drag.endX,
      isRing: isTask,
      lift: drag.lift,
    );
  }

  /// The empty moment the user pointed at, with its time over it.
  void _addOpening(FrameContext c) {
    final opening = c.opening;
    if (opening == null) return;
    final ms = opening.dateOnly
        ? (msOf(c.index.logicalDay.startOf(c.index.logicalDay.dateOf(opening.at))) +
                  msOf(c.index.logicalDay.endOf(c.index.logicalDay.dateOf(opening.at)))) /
              2
        : msOf(opening.at);
    final x = c.viewport.xOf(ms);
    if (x < -20 || x > c.viewport.width + 20) return;
    final y = c.metrics.threadY;
    final label = TimelineText(
      TimelineTextRole.pill,
      c.strings.moment(opening.at, dateOnly: opening.dateOnly),
    );
    final width = c.measurer.widthOf(label) + 22;
    final height = c.measurer.heightOf(TimelineTextRole.pill) + 8;
    final left = (x - width / 2).clamp(8.0, math.max(8.0, c.viewport.width - width - 8));
    final box = Box.at(
      left.toDouble(),
      math.max(y - 30 - height, c.metrics.captionY + height / 2),
      width,
      height,
    );
    final mark = Box(x - 13, y - 13, x + 13, y + 13);
    c.above
      ..addBox(box)
      ..addBox(mark);
    c.below.addBox(mark);
    c.frame.opening = OpeningShape(x, label, box);
  }
}
