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

  /// How far the branch of a selected task of [presence] carries its name,
  /// rather than the pendant that takes over when it is narrow.
  static double nameWeight(double presence) => smoothRamp(presence, 0.4, 0.6);

  /// How far beyond its ends a branch can show: its light, the open end, and a
  /// name on either side.
  static const double _reach = _maxLabel + 30;

  static bool _isInView(FrameContext c, BranchCurve curve) =>
      curve.endX > -_reach && curve.startX < c.viewport.width + _reach;

  /// Adds branches and tips to the frame, and their lines to the field.
  /// Labels come later, once every line is known.
  ///
  /// What folds and how is decided by the zoom and never by what is on screen;
  /// only the finished shapes are left out when no part of them shows.
  List<BranchLabelRequest> buildShapes(FrameContext c) {
    final lanes = c.lanes.laneOf;
    final requests = <BranchLabelRequest>[];
    final folded = <_Folded>[];
    final open = <(BranchExtent, BranchCurve, double)>[];

    for (final extent in c.index.branches) {
      final lane = lanes[extent.id];
      if (lane == null) {
        if (extent.isOpen) folded.add(_Folded(extent, null, 1));
        continue;
      }
      final presence = presenceOf(extent, c.viewport);
      if (extent.isOpen && presence < 1) folded.add(_Folded(extent, lane, 1 - presence));
      if (presence <= 0) continue;
      final curve = BranchCurve(
        startX: c.viewport.xOf(extent.fromMs),
        endX: extent.isOpen ? c.nowX : c.viewport.xOf(extent.toMs),
        threadY: c.metrics.threadY,
        laneY: c.laneY(lane),
        rejoins: !extent.isOpen,
      );
      if (extent.isOpen) open.add((extent, curve, presence));
      if (!_isInView(c, curve)) continue;
      final point = c.index.points[extent.id]!;
      _add(c, point, extent, curve, presence);
      if (!extent.isOpen && c.drag?.id != extent.id) {
        final weight = c.isSelected(extent.id)
            ? mix(presence, nameWeight(presence), c.focus)
            : presence;
        requests.add(BranchLabelRequest(point, curve, weight, isOpen: false));
      }
    }
    final fold = folded.isEmpty ? null : _Fold(c, folded);
    if (fold != null && _isInView(c, fold.curve)) _addFold(c, fold, requests);
    for (final (extent, own, presence) in open) {
      final isSelected = c.isSelected(extent.id);
      final curve = isSelected && fold != null ? fold.curveOf(extent.id, own) : own;
      if (isSelected) c.frame.selectedAt = (curve.endX, curve.levelY);
      // The first to fold is named on the fold.
      if (extent.id == fold?.first.id || c.drag?.id == extent.id) continue;
      if (!_isInView(c, curve)) continue;
      final weight = smoothRamp(presence, 0.5, 0.75);
      requests.add(
        BranchLabelRequest(
          c.index.points[extent.id]!,
          curve,
          isSelected ? mix(weight, 1, c.focus) : weight,
          isOpen: true,
          isBrought: weight <= 0,
        ),
      );
    }
    // A selected one that is nothing but part of the fold.
    final held = fold?.amountOf(c.selectedId) ?? 0;
    if (fold != null && held >= 1 && c.isSelected(c.selectedId)) {
      c.frame.selectedAt = (fold.curve.endX, fold.curve.levelY);
      if (fold.first.id != c.selectedId && c.drag?.id != c.selectedId && _isInView(c, fold.curve)) {
        requests.add(
          BranchLabelRequest(
            c.index.points[c.selectedId]!,
            fold.curve,
            c.focus,
            isOpen: true,
            owner: fold.owner,
            isBrought: true,
          ),
        );
      }
    }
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
    String? owner,
  }) {
    if (opacity <= 0) return;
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
    final by = owner ?? ids.first;
    c.above
      ..addBox(Box(x - 10, y - 10, x + 10, y + 10), owner: by)
      // The open end that runs on past now.
      ..addSegment(x, y, x + openRun, y, owner: by);
    if (opacity < 0.3) return;
    c.frame.targets.add(
      TimelineTarget(ids, Box(x - 14, y - 14, x + 14, y + 14), canPart: canPart, priority: 2),
    );
  }

  /// How far an overdue branch runs on past now.
  static const double openRun = 34;

  /// Overdue tasks there is no room for, as one short branch: a lone one under
  /// its name, several with a count. The one turns into the other as the second
  /// task folds.
  void _addFold(FrameContext c, _Fold fold, List<BranchLabelRequest> requests) {
    final first = c.index.points[fold.first.id]!;
    final ids = fold.ids;
    final several = fold.several;
    final own = first.color ?? TimelineColors.neutral;
    final color = Color.lerp(own, TimelineColors.neutral, several)!;
    final held = c.isSelected(c.selectedId) ? fold.amountOf(c.selectedId) : 0.0;
    final opacity = fold.first.amount * mix(c.presence(null), 1, held);
    c.frame.branches.add(
      BranchShape(
        id: several < 0.5 ? first.id : null,
        curve: fold.curve,
        color: color,
        opacity: opacity,
        isOpen: true,
        isSelected: held >= 0.5,
      ),
    );
    c.above.addBranch(fold.curve, owner: fold.owner);
    // Only branches folded for being narrow open up; those there was no lane
    // for stay one at every zoom.
    final canPart = ids.length > 1 && !fold.isLasting;
    _addTip(c, fold.curve, own, opacity * (1 - several), [first.id], owner: fold.owner);
    _addTip(c, fold.curve, color, opacity * several, ids, canPart: canPart, owner: fold.owner);

    if (c.drag?.id != first.id) {
      final weight = 1 - smoothRamp(fold.second, 0, 0.5);
      requests.add(
        BranchLabelRequest(
          first,
          fold.curve,
          c.isSelected(first.id) ? mix(weight, 1, c.focus) : weight,
          isOpen: true,
          isBrought: weight <= 0,
          owner: fold.owner,
        ),
      );
    }
    // The selected one gives the fold its name.
    final weight = smoothRamp(fold.second, 0.5, 0.75) * (1 - c.focus * smoothRamp(held, 0.2, 0.5));
    if (weight > 0) {
      requests.add(
        BranchLabelRequest.group(ids, fold.curve, weight, canPart: canPart, owner: fold.owner),
      );
    }
  }

  /// Places the labels of [requests], the selected one first, then those that
  /// are there already, the nearest to now before the others.
  void buildLabels(FrameContext c, List<BranchLabelRequest> requests) {
    requests.sort((a, b) {
      final bySelection = (c.isSelected(b.point?.id) ? 1 : 0) - (c.isSelected(a.point?.id) ? 1 : 0);
      if (bySelection != 0) return bySelection;
      final aShown = c.memory.slotOf(a.key) != null;
      if (aShown != (c.memory.slotOf(b.key) != null)) return aShown ? -1 : 1;
      final byOpen = (b.isOpen ? 1 : 0) - (a.isOpen ? 1 : 0);
      if (byOpen != 0) return byOpen;
      final byDone = (a.point?.isDone ?? false ? 1 : 0) - (b.point?.isDone ?? false ? 1 : 0);
      if (byDone != 0) return byDone;
      return a.id.compareTo(b.id);
    });
    // One that was crossed looks for another place once all others have theirs.
    final seeking = [
      for (final request in requests)
        if (!_place(c, request)) request,
    ];
    for (final request in seeking) {
      _place(c, request, seeks: true);
    }
  }

  /// Where a label goes along its branch in [slot]. It stays on screen while
  /// the level run has room for it and leaves with the end of the run.
  ///
  /// 0 is its usual place: next to the tip, or the middle of a branch that comes
  /// back; 1 and 2 are the right and the left of the screen, 3 beyond the tip.
  static double _leftOf(int slot, BranchLabelRequest request, double width, double screen) {
    final curve = request.curve;
    if (slot == 3) return curve.levelEndX + _tipRoom;
    final low = curve.levelStartX;
    final end = curve.levelEndX - (request.isOpen ? _tipRoom : 0);
    final high = end - width;
    final farRight = screen - 12 - width;
    return heldBetween(
      switch (slot) {
        0 when !request.isOpen => (math.max(low, 12) + math.min(end, screen - 12) - width) / 2,
        2 => 12,
        _ => farRight,
      },
      low,
      high,
      otherwise: request.isOpen ? high : (low + high) / 2,
    );
  }

  /// The space between a label and the tip.
  static const double _tipRoom = 15;

  /// Places the label of [request] where it was. Returns false when it has to
  /// look for a place, which it does when it [seeks].
  bool _place(FrameContext c, BranchLabelRequest request, {bool seeks = false}) {
    if (request.weight <= 0) return true;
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
    final top = request.curve.levelY - height - 4;
    Box boxIn(int slot) =>
        Box.at(_leftOf(slot, request, width, c.viewport.width), top, width, height);
    bool isWhole(Box box) => box.left >= 6 && box.right <= c.viewport.width - 6;
    double clearanceOf(Box box) => c.roomIn(box, owner: request.owner);

    // A label leaves its place only once it cannot be seen there.
    final before = c.memory.slotOf(request.key);
    var slot = before;
    var clearance = before == null ? 0.0 : clearanceOf(boxIn(before));
    if (clearance <= LabelField.gone || (before == 3 && !c.isInView(boxIn(3)))) {
      if (!seeks && !isSelected) return false;
      slot = null;
      for (final next in [0, 1, 2, if (request.isOpen) 3]) {
        final box = boxIn(next);
        if (!isWhole(box)) continue;
        final room = clearanceOf(box);
        if (room < LabelField.arrival) continue;
        slot = next;
        clearance = room;
        break;
      }
    }
    // No place is wholly on screen: at the edge with the branch, then.
    if (slot == null) {
      final box = boxIn(0);
      final room = isWhole(box) ? 0.0 : clearanceOf(box);
      if (room >= LabelField.arrival) {
        slot = 0;
        clearance = room;
      }
    }

    var shown = 0.0;
    var crossed = 1.0;
    if (slot != null) {
      final box = boxIn(slot);
      final visibility = c.visibilityOf(box, clearance, owner: request.owner);
      shown = visibility * c.memory.show(request.key, slot);
      crossed = 1 - visibility;
      final opacity =
          shown *
          request.weight *
          (point == null ? c.presence(null) : c.presence(point.id)) *
          c.dragPresence(request.id);
      c.above.place(box, owner: request.isBrought ? FrameContext.selectionOwner : null);
      if (c.isInView(box)) _show(c, request, text, box, opacity);
    }
    if (!isSelected) return true;
    // A selected name that is crossed on its branch stands in the caption row,
    // which is free of lines. One fades into the other.
    final caption = c.memory.slotOf(LabelMemory.captionKey) == null ? crossed : 1 - shown;
    final box = c.captionBox(text, request.curve.levelEndX);
    if (caption <= 0 || c.above.clearance(box) <= 0) return true;
    c.memory.show(LabelMemory.captionKey, 0);
    c.above.place(box, owner: FrameContext.selectionOwner);
    final opacity = caption * request.weight * c.focus * c.dragPresence(request.id);
    if (c.isInView(box)) _show(c, request, text, box, opacity);
    return true;
  }

  void _show(
    FrameContext c,
    BranchLabelRequest request,
    TimelineText text,
    Box box,
    double opacity,
  ) {
    if (opacity <= 0) return;
    c.frame.labels.add(PlacedLabel(text, box, opacity, ownerId: request.point?.id));
    if (opacity < 0.1) return;
    c.frame.targets.add(TimelineTarget(request.ids, box, canPart: request.canPart, priority: 1));
  }
}

/// An overdue branch that gives way to the fold.
class _Folded {
  const _Folded(this.extent, this.lane, this.amount);
  final BranchExtent extent;

  /// Its lane, or null when there was none for it.
  final int? lane;

  /// How far it has folded, 0 to 1.
  final double amount;

  String get id => extent.id;
}

/// The one branch that stands for all that folded.
class _Fold {
  factory _Fold(FrameContext c, List<_Folded> members) {
    // Shorter branches fold first, so the order holds while zooming.
    final sorted = [...members]
      ..sort((a, b) {
        if ((a.lane == null) != (b.lane == null)) return a.lane == null ? -1 : 1;
        final byLength = a.extent.lengthMs.compareTo(b.extent.lengthMs);
        return byLength != 0 ? byLength : a.id.compareTo(b.id);
      });
    final m = c.metrics;
    var laneY = c.laneY(m.maxLanes);
    final narrow = sorted.where((one) => one.lane != null).toList();
    if (narrow.isNotEmpty) {
      final inner = c.laneY(narrow.map((one) => one.lane!).reduce(math.min));
      final isLasting = narrow.length < sorted.length;
      laneY = isLasting ? mix(laneY, inner, narrow.first.amount) : inner;
    }
    final from = sorted.map((one) => one.extent.fromMs).reduce(math.min);
    final curve = BranchCurve(
      // At least a stub, so that a task that slipped an hour ago still shows
      // from a year away.
      startX: math.min(c.viewport.xOf(from), c.nowX - BranchBuilder._wholePx),
      endX: c.nowX,
      threadY: m.threadY,
      laneY: laneY,
      rejoins: false,
    );
    final holdsSelected = sorted.any((one) => c.isSelected(one.id));
    return _Fold._(sorted, curve, holdsSelected ? c.selectedId! : sorted.first.id);
  }

  const _Fold._(this.members, this.curve, this.owner);

  /// The first to fold first.
  final List<_Folded> members;

  final BranchCurve curve;

  _Folded get first => members.first;

  /// How far the second has folded.
  double get second => members.length < 2 ? 0 : members[1].amount;

  /// How far this has become a counted group.
  double get several => smoothRamp(second, 0.25, 0.75);

  /// Whether some of it stays folded at every zoom.
  bool get isLasting => first.lane == null;

  /// The owner of its line and its labels in the obstacle field: the selected
  /// task when it is one of them, so that its name may stand on it.
  final String owner;

  /// The tasks it counts.
  List<String> get ids => [
    for (final (i, one) in members.indexed)
      if (i < 2 || one.amount >= 0.5) one.id,
  ];

  /// How far the task [id] has folded.
  double amountOf(String? id) {
    for (final one in members) {
      if (one.id == id) return one.amount;
    }
    return 0;
  }

  /// The line the name of [id] stands on, whose own branch is [own]. A narrow
  /// branch is as high as the fold, so the fold can take over at once, unless
  /// it runs further out for those without a lane.
  BranchCurve curveOf(String id, BranchCurve own) {
    final amount = amountOf(id);
    if (amount <= 0) return own;
    if (!isLasting) return curve;
    return BranchCurve(
      startX: mix(own.startX, curve.startX, amount),
      endX: curve.endX,
      threadY: curve.threadY,
      laneY: mix(own.levelY, curve.levelY, amount),
      rejoins: false,
    );
  }
}

/// A branch that wants a label.
class BranchLabelRequest {
  /// Asks for a label for [point] on [curve].
  BranchLabelRequest(
    TimelinePoint this.point,
    this.curve,
    this.weight, {
    required this.isOpen,
    this.isBrought = false,
    String? owner,
  }) : ids = [point.id],
       owner = owner ?? point.id,
       canPart = false;

  /// Asks for a count on the folded branch of [ids].
  const BranchLabelRequest.group(
    this.ids,
    this.curve,
    this.weight, {
    required this.canPart,
    required this.owner,
  }) : point = null,
       isBrought = false,
       isOpen = true;

  /// The task, or null for a group.
  final TimelinePoint? point;

  /// The tasks.
  final List<String> ids;

  /// The branch.
  final BranchCurve curve;

  /// How much of the name belongs here, 0 to 1.
  final double weight;

  /// Whether it runs on past now.
  final bool isOpen;

  /// Whether zooming in takes the group apart.
  final bool canPart;

  /// Whether only the selection of its task brings it here.
  final bool isBrought;

  /// Who owns the line it stands on, in the obstacle field.
  final String owner;

  /// The task, or the first of the group.
  String get id => ids.first;

  /// The identity of the label from frame to frame.
  String get key => point == null ? LabelMemory.foldKey : LabelMemory.branchKey(id);
}
