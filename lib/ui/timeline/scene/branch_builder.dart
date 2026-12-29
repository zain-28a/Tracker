import 'dart:math' as math;

import '../engine/branch_lanes.dart';
import '../engine/geometry.dart';
import '../engine/label_field.dart';
import '../engine/timeline_viewport.dart';
import '../timeline_colors.dart';
import '../timeline_items.dart';
import 'frame_context.dart';
import 'label_memory.dart';
import 'timeline_frame.dart';
import 'timeline_text.dart';

/// Lays out what is above the thread: branches, the tips of overdue tasks and
/// their labels.
class BranchBuilder {
  /// Creates the builder; it holds no state.
  const BranchBuilder();

  /// A branch narrower than this has folded away; it is whole at the second.
  static const double _foldPx = 20, _wholePx = 44;

  /// How far a title may run.
  static const double _maxLabel = 230;

  /// How visible the branch of [extent] is at this zoom.
  static double presenceOf(BranchExtent extent, TimelineViewport viewport) =>
      smoothRamp(extent.lengthMs * viewport.pxPerMs, _foldPx, _wholePx);

  /// Whether a branch of [presence] carries the name of its task, rather than
  /// the pendant or the fold that takes over when it is narrow.
  static bool names(double presence) => presence >= 0.5;

  /// Adds branches and tips to the frame, and their lines to the field.
  /// Labels come later, once every line is known.
  List<BranchLabelRequest> buildShapes(FrameContext c) {
    final lanes = c.index.lanes(c.metrics.maxLanes);
    final requests = <BranchLabelRequest>[];
    final folded = <BranchExtent>[];
    var foldedPresence = 0.0;
    var foldLane = c.metrics.maxLanes;

    for (final extent in c.index.branches) {
      final isDragged = c.drag?.id == extent.id;
      final toMs = extent.isOpen ? c.nowMs : extent.toMs;
      final startX = c.viewport.xOf(extent.fromMs);
      final endX = c.viewport.xOf(toMs);
      if (endX < -40 || startX > c.viewport.width + 40) continue;
      final lane = lanes.laneOf[extent.id];
      if (lane == null) {
        if (extent.isOpen) {
          folded.add(extent);
          foldedPresence = 1;
        }
        continue;
      }
      final presence = presenceOf(extent, c.viewport);
      if (extent.isOpen && presence < 1) {
        folded.add(extent);
        foldedPresence = math.max(foldedPresence, 1 - presence);
        foldLane = math.min(foldLane, lane);
      }
      if (presence <= 0) continue;
      final point = c.index.points[extent.id]!;
      final curve = BranchCurve(
        startX: startX,
        endX: endX,
        threadY: c.metrics.threadY,
        laneY: c.metrics.laneY(lane),
        rejoins: !extent.isOpen,
      );
      _add(c, point, extent, curve, presence);
      final isNamedElsewhere = !names(presence) && (extent.isOpen || c.isSelected(extent.id));
      if (!isDragged && !isNamedElsewhere) {
        requests.add(BranchLabelRequest(point, curve, presence, extent.isOpen));
      }
    }
    if (folded.isNotEmpty) requests.addAll(_fold(c, folded, foldedPresence, foldLane));
    return requests;
  }

  void _add(
    FrameContext c,
    TimelinePoint point,
    BranchExtent extent,
    BranchCurve curve,
    double presence,
  ) {
    final opacity = presence * c.presence(point.id) * c.dragPresence(point.id);
    final color = point.color ?? TimelineColors.neutral;
    c.frame.branches.add(
      BranchShape(
        id: point.id,
        curve: curve,
        color: color,
        opacity: opacity,
        isOpen: extent.isOpen,
        isDone: point.isDone,
        isSelected: c.isSelected(point.id),
      ),
    );
    c.above.addBranch(curve, owner: point.id);
    if (!extent.isOpen) {
      final middle = (curve.levelStartX + curve.levelEndX) / 2;
      c.frame.targets.add(
        TimelineTarget(
          [point.id],
          Box(
            math.min(curve.levelStartX, middle - 6),
            curve.levelY - 6,
            math.max(curve.levelEndX, middle + 6),
            curve.levelY + 6,
          ),
        ),
      );
      return;
    }
    _addTip(c, curve, color, opacity, [point.id]);
  }

  void _addTip(
    FrameContext c,
    BranchCurve curve,
    Color color,
    double opacity,
    List<String> ids, {
    bool canPart = false,
  }) {
    final x = curve.endX;
    final y = curve.levelY;
    final holdsSelected = ids.any(c.isSelected);
    c.frame.beads.add(
      BeadShape(
        kind: ids.length > 1 ? BeadKind.group : BeadKind.task,
        x: x,
        y: y,
        color: color,
        opacity: opacity,
        isPast: true,
        id: ids.length > 1 ? null : ids.single,
        count: ids.length,
        isSelected: holdsSelected,
      ),
    );
    if (holdsSelected) c.frame.selectedAt = (x, y);
    final owner = ids.first;
    c.above
      ..addBox(Box(x - 10, y - 10, x + 10, y + 10), owner: owner)
      // The open end that runs on past now.
      ..addSegment(x, y, x + openRun, y, owner: owner);
    c.frame.targets.add(
      TimelineTarget(ids, Box(x - 14, y - 14, x + 14, y + 14), canPart: canPart, priority: 2),
    );
  }

  /// How far an overdue branch runs on past now.
  static const double openRun = 34;

  /// Several overdue tasks as one short branch with a count.
  List<BranchLabelRequest> _fold(
    FrameContext c,
    List<BranchExtent> folded,
    double presence,
    int lane,
  ) {
    final from = folded.map((b) => b.fromMs).reduce(math.min);
    final ids = [for (final branch in folded) branch.id];
    // At least a stub, so that a task that slipped an hour ago still shows
    // from a year away.
    final startX = math.min(c.viewport.xOf(from), c.nowX - _wholePx);
    final curve = BranchCurve(
      startX: startX,
      endX: c.nowX,
      threadY: c.metrics.threadY,
      laneY: c.metrics.laneY(lane),
      rejoins: false,
    );
    final only = ids.length == 1 ? c.index.points[ids.single] : null;
    final color = only?.color ?? TimelineColors.neutral;
    final isSelected = ids.any(c.isSelected);
    final opacity = presence * (isSelected ? 1 : c.presence(null));
    c.frame.branches.add(
      BranchShape(
        id: only?.id,
        curve: curve,
        color: color,
        opacity: opacity,
        isOpen: true,
        isSelected: isSelected,
      ),
    );
    c.above.addBranch(curve, owner: ids.first);
    // Only branches folded for being narrow open up; those there was no lane
    // for stay one at every zoom.
    final lanes = c.index.lanes(c.metrics.maxLanes).laneOf;
    final canPart = ids.length > 1 && ids.every(lanes.containsKey);
    _addTip(c, curve, color, opacity, ids, canPart: canPart);
    if (!names(presence)) return const [];
    // The selected one gives the fold its name unless its own branch has it.
    final hasOwn = c.frame.branches.any((b) => b.id == c.selectedId && names(b.opacity));
    final named = only ?? (isSelected && !hasOwn ? c.index.points[c.selectedId] : null);
    if (named != null) return [BranchLabelRequest(named, curve, presence, true, isFold: true)];
    return [BranchLabelRequest.group(ids, curve, presence, canPart: canPart)];
  }

  /// Places the labels of [requests], the selected one first and the nearest
  /// to now next.
  void buildLabels(FrameContext c, List<BranchLabelRequest> requests) {
    requests.sort((a, b) {
      final bySelection = (c.isSelected(b.point?.id) ? 1 : 0) - (c.isSelected(a.point?.id) ? 1 : 0);
      if (bySelection != 0) return bySelection;
      final byOpen = (b.isOpen ? 1 : 0) - (a.isOpen ? 1 : 0);
      if (byOpen != 0) return byOpen;
      final byDone = (a.point?.isDone ?? false ? 1 : 0) - (b.point?.isDone ?? false ? 1 : 0);
      if (byDone != 0) return byDone;
      return a.id.compareTo(b.id);
    });
    for (final request in requests) {
      _place(c, request);
    }
  }

  void _place(FrameContext c, BranchLabelRequest request) {
    final point = request.point;
    final isSelected = c.isSelected(point?.id);
    final text = TimelineText(
      TimelineTextRole.title,
      point?.title ?? c.strings.overdueCount(request.ids.length),
      secondary: point != null && point.postponements > 0
          ? c.strings.postponed(point.postponements)
          : null,
      color: point?.isDone ?? false ? TimelineColors.muted : null,
      maxWidth: math.min(_maxLabel, c.viewport.width * 0.62),
    );
    final width = c.measurer.widthOf(text);
    final height = c.measurer.heightOf(TimelineTextRole.title);
    final curve = request.curve;
    final top = curve.levelY - height - 4;
    // The visible part of the level run. The label may be longer: above its
    // own branch there is nothing it could cross but another one.
    final left = math.max(curve.levelStartX, 12.0);
    final right = math.min(curve.levelEndX, c.viewport.width - 12) - (request.isOpen ? 15 : 0);
    final slots = <double>[
      if (request.isOpen) right - width else ((left + right - width) / 2),
      right - width,
      left,
      if (request.isOpen) curve.levelEndX + 15,
    ];

    var best = -1;
    var bestClearance = 0.0;
    Box? bestBox;
    final isRunVisible = curve.levelEndX > 12 && curve.levelStartX < c.viewport.width - 12;
    void consider(int slot, Box box) {
      if (slot < 3 && (!isRunVisible || box.right < left || box.left > right)) return;
      if (box.left < 6 || box.right > c.viewport.width - 6) return;
      final clearance = c.above.clearance(box, owner: request.id);
      if (clearance > bestClearance + 0.01) {
        best = slot;
        bestClearance = clearance;
        bestBox = box;
      }
    }

    // A new label needs a clearer place than one that is there already.
    final before = c.memory.slotOf(request.key);
    if (before != null && before < slots.length) {
      consider(before, Box.at(slots[before], top, width, height));
    }
    if (bestClearance < LabelField.comfortable * 0.5) {
      for (var slot = 0; slot < slots.length; slot++) {
        consider(slot, Box.at(slots[slot], top, width, height));
      }
    }
    if (before == null && bestClearance < 2) bestBox = null;
    if (isSelected && bestBox == null) {
      // The caption row is free of lines, so this always succeeds.
      best = slots.length;
      bestBox = c.captionBox(text, curve.levelEndX);
      bestClearance = LabelField.comfortable;
    }
    final box = bestBox;
    if (box == null) return;
    c.above.place(box);
    final appeared = c.memory.show(request.key, best);
    final opacity = isSelected
        ? 1.0
        : LabelField.opacityFor(bestClearance) *
              request.presence *
              c.presence(request.id) *
              c.dragPresence(request.id);
    c.frame.labels.add(PlacedLabel(text, box, opacity * appeared, ownerId: point?.id));
    c.frame.targets.add(TimelineTarget(request.ids, box, canPart: request.canPart, priority: 1));
  }
}

/// A branch that wants a label.
class BranchLabelRequest {
  /// Asks for a label for [point] on [curve].
  BranchLabelRequest(
    TimelinePoint this.point,
    this.curve,
    this.presence,
    this.isOpen, {
    this.isFold = false,
  }) : ids = [point.id],
       canPart = false;

  /// Asks for a count on the folded branch of [ids].
  const BranchLabelRequest.group(this.ids, this.curve, this.presence, {required this.canPart})
    : point = null,
      isOpen = true,
      isFold = true;

  /// The task, or null for a group.
  final TimelinePoint? point;

  /// The tasks.
  final List<String> ids;

  /// The branch.
  final BranchCurve curve;

  /// How visible the branch is.
  final double presence;

  /// Whether it runs on past now.
  final bool isOpen;

  /// Whether the branch stands for tasks folded together.
  final bool isFold;

  /// Whether zooming in takes the group apart.
  final bool canPart;

  /// The task, or the first of the group.
  String get id => ids.first;

  /// The identity of the label from frame to frame.
  String get key => isFold ? LabelMemory.foldKey : LabelMemory.branchKey(id);
}
