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
    if (point == null || at == null || c.focus <= 0 || c.drag != null) return;
    if (!point.isTask || point.isDone || point.deadline == null) return;
    final (x, y) = at;
    final width = c.viewport.width;
    final deadlineMs = msOf(point.deadline!);
    final endX = c.viewport.xOf(deadlineMs);

    final left = Duration(milliseconds: (deadlineMs - c.nowMs).round());
    final label = TimelineText(
      TimelineTextRole.pill,
      left.isNegative ? c.strings.timePast(-left) : c.strings.timeLeft(left),
    );
    final labelWidth = c.measurer.widthOf(label) + 20;
    final labelHeight = c.measurer.heightOf(TimelineTextRole.pill) + 6;
    final reach = labelWidth + 40;
    if (math.max(x, endX) < -reach || math.min(x, endX) > width + reach) return;

    final threadY = c.metrics.threadY;
    const markTop = TimelineMetrics.deadlineRise + TimelineMetrics.deadlineReach;
    final endY = threadY - markTop;
    final isOverdue = c.index.overdue.contains(point.id);
    final CurveSegment curve;
    if (isOverdue) {
      // From the tip of an overdue branch: on along its lane, then down.
      final reach = (endX - x) * 0.75;
      curve = CurveSegment(x, y, x + reach, y, endX, y + (endY - y) * 0.2, endX, endY);
    } else {
      final top = c.laneY(c.metrics.easyLanes);
      final rise = math.min(threadY - top, 34 + (endX - x).abs() * 0.24);
      curve = CurveSegment(x, y - 7, x, y - rise * 1.25, endX, y - rise * 1.25, endX, endY);
    }

    final box = _pillPlace(c, curve, labelWidth, labelHeight, isOverdue: isOverdue);
    c.above
      ..addCubic(curve, owner: FrameContext.selectionOwner)
      ..addBox(box, owner: FrameContext.selectionOwner);
    c.frame.deadlineThread = DeadlineThread(
      curve,
      point.color ?? TimelineColors.neutral,
      c.focus,
      label,
      box,
    );
  }

  /// Where the time left goes: on the thread, in the middle of the part on
  /// screen. It leaves with an end of the thread rather than cover the node or
  /// the mark there.
  ///
  /// It depends on the curve and the view alone. Lines run behind it, and names
  /// make way for it.
  static Box _pillPlace(
    FrameContext c,
    CurveSegment curve,
    double width,
    double height, {
    required bool isOverdue,
  }) {
    const nodeRoom = 16.0, markRoom = 13.0;
    final screen = c.viewport.width;
    final isBack = curve.x3 < curve.x0;
    final (from, to) = isBack ? (curve.x3, curve.x0) : (curve.x0, curve.x3);
    final low = from + (isBack ? markRoom : nodeRoom) + width / 2;
    final high = to - (isBack ? nodeRoom : markRoom) - width / 2;
    final middle = (math.max(0.0, from) + math.min(screen, to)) / 2;
    final edge = math.min(8 + width / 2, screen / 2);
    final x = heldBetween(
      middle.clamp(edge, screen - edge),
      low,
      high,
      // A short arc carries it on top. Beside an overdue task it keeps to the
      // task's far side, as the name is on the near one.
      otherwise: !isOverdue
          ? (from + to) / 2
          : isBack
          ? high
          : low,
    );
    final double y;
    if (isOverdue && isBack) {
      // The thread runs back along the branch: under it, as the name is on it.
      y = curve.y0 + height / 2 + 3;
    } else {
      // Never so low that it covers a mark.
      const markTop = TimelineMetrics.deadlineRise + TimelineMetrics.deadlineReach;
      y = math.min(curve.yAt(x), c.metrics.threadY - markTop - 2 - height / 2);
    }
    final highest = c.metrics.captionY + height;
    return Box.at(x - width / 2, math.max(highest, y) - height / 2, width, height);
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
        TimelineIndex.branchStartOf(point!, c.index.anchors[point.id]!),
      );
      if (drag.x - origin > 10) {
        curve = BranchCurve(
          startX: origin,
          endX: drag.x,
          threadY: threadY,
          laneY: c.laneY(math.min(c.metrics.easyLanes, point.postponements + 1)),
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
