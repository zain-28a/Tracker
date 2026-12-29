import 'dart:math' as math;

import '../engine/geometry.dart';
import '../engine/timeline_index.dart';
import '../timeline_colors.dart';
import 'axis_builder.dart';
import 'branch_builder.dart';
import 'flag_builder.dart';
import 'frame_context.dart';
import 'thread_builder.dart';
import 'timeline_frame.dart';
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
  static const FlagBuilder _flags = FlagBuilder();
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
      ..addBox(Box(c.nowX - 16, y - 16, c.nowX + 16, y));
    c.below.addBox(Box(c.nowX - 11, y, c.nowX + 11, y + 11));

    _axis.build(c);
    _thread.buildActivity(c);
    final requests = _branches.buildShapes(c);
    _thread.buildDeadlines(c);
    _flags.build(c);
    _addDeadlineThread(c);
    _addDrag(c);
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
    final endY = threadY - 19;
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
    // On the middle of the part that is on screen.
    var (middleX, middleY) = curve.at(0.5);
    var distance = double.infinity;
    final wantedX = (math.max(0, math.min(x, endX)) + math.min(width, math.max(x, endX))) / 2;
    for (var i = 1; i < 24; i++) {
      final (px, py) = curve.at(i / 24);
      if ((px - wantedX).abs() < distance) {
        distance = (px - wantedX).abs();
        (middleX, middleY) = (px, py);
      }
    }
    // Clear of the node and of the mark when the two are close together.
    if ((endX - x).abs() < labelWidth + 24) middleY = math.min(middleY, curve.at(0.5).$2) - 12;
    final boxX = (middleX - labelWidth / 2).clamp(8.0, math.max(8.0, width - labelWidth - 8));
    final box = Box.at(boxX.toDouble(), middleY - labelHeight / 2, labelWidth, labelHeight);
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

  /// The dragged task, on the branch that dropping it would make.
  void _addDrag(FrameContext c) {
    final drag = c.drag;
    final point = drag == null ? null : c.index.points[drag.id];
    if (drag == null || point == null) return;
    final threadY = c.metrics.threadY;
    final origin = c.viewport.xOf(
      TimelineIndex.anchorOf(point, c.index.logicalDay, at: point.originalStart ?? point.start),
    );
    final moved = (drag.x - origin).abs() > 10;
    final lane = math.min(c.metrics.maxLanes, point.postponements + 1);
    final curve = moved
        ? BranchCurve(
            startX: math.min(origin, drag.x),
            endX: math.max(origin, drag.x),
            threadY: threadY,
            laneY: c.metrics.laneY(lane),
            rejoins: true,
          )
        : null;
    final y = threadY - 26 * drag.lift;
    final label = TimelineText(
      TimelineTextRole.pill,
      c.strings.moment(drag.target, dateOnly: drag.dateOnly),
    );
    final width = c.measurer.widthOf(label) + 22;
    final height = c.measurer.heightOf(TimelineTextRole.pill) + 8;
    final x = (drag.x - width / 2).clamp(8.0, math.max(8.0, c.viewport.width - width - 8));
    // Well above the finger.
    final box = Box.at(x.toDouble(), y - 36 - height, width, height);
    if (curve != null) c.above.addBranch(curve);
    c.above.addBox(box);
    c.above.addBox(Box(drag.x - 14, y - 14, drag.x + 14, y + 14));
    c.frame.drag = DragShape(curve, drag.x, y, point.color ?? TimelineColors.neutral, label, box);
  }
}
