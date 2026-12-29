import 'dart:math' as math;

import '../engine/cluster_tree.dart';
import '../engine/pendant_rows.dart';
import '../engine/geometry.dart';
import '../engine/timeline_index.dart';
import '../engine/timeline_viewport.dart';
import '../timeline_colors.dart';
import '../timeline_items.dart';
import 'branch_builder.dart';
import 'frame_context.dart';
import 'timeline_frame.dart';
import 'timeline_text.dart';

/// Lays out what sits on the thread and hangs under it: beads, counted
/// groups, and the pendants that name single items.
class PendantBuilder {
  /// Creates the builder; it holds no state.
  const PendantBuilder();

  static const double _maxLabel = 168;

  /// The space between a stem and its text: the bend and the drop of light at
  /// its end.
  static const double _textInset = 17;

  /// A sleeve shorter than this is drawn as a mark; it is whole at the second.
  static const double _blockFrom = 14, _blockWhole = 22;

  /// The least length whose two ends a finger can tell apart.
  static const double _graspable = 30;

  /// Up to this many items at the same instant each get a pendant of their own.
  static const int _maxShared = 4;

  /// Adds beads and pendants to the frame, and the stems to the field.
  void build(FrameContext c) {
    // A screen on either side, so that rows are settled before they scroll in.
    final margin = c.viewport.spanMs * 0.75;
    final beads = c.index.tree.beads(
      pxPerMs: c.viewport.pxPerMs,
      fromMs: c.viewport.startMs - math.max(margin, c.index.longestPointMs),
      toMs: c.viewport.endMs + margin,
      maxPxPerMs: c.maxPxPerDay / kMsPerDay,
    );
    // A branch there was no lane for is not drawn and names nothing.
    final lanes = c.index.lanes(c.metrics.maxLanes).laneOf;
    final arcs = {
      for (final branch in c.index.branches)
        if (!branch.isOpen && lanes.containsKey(branch.id))
          branch.id: BranchBuilder.presenceOf(branch, c.viewport),
    };
    final wanted = <_Pendant>[];
    // While a group parts, the selected item is in the group and on its own at
    // once. The clearer of the two carries its name.
    _Pendant? selected;
    var clearest = 0.0;
    for (final bead in beads) {
      final members = c.index.onThread.sublist(bead.first, bead.last + 1);
      final x = _placeOf(c, bead);
      if (members.length == 1) _addBlock(c, bead, members.single, x);
      // The ring of a task sits in the round end of its sleeve.
      final only = members.length == 1 ? members.single : null;
      final inset = only != null && only.isTask ? _insetOf(c, only) : 0.0;
      _addBead(c, bead, members, x + inset);
      final shared = members.length > 1 && !bead.canPart && members.length <= _maxShared;
      final holdsSelected = members.any((p) => c.isSelected(p.id));
      for (final point in members) {
        final isSelected = c.isSelected(point.id);
        if (members.length > 1 && !shared && !(holdsSelected && isSelected)) continue;
        // A postponed task is named on its branch while that is visible.
        final named = arcs[point.id] ?? 0;
        final reveal = isSelected
            ? (BranchBuilder.names(named) ? 0.0 : 1.0)
            : smoothRamp(bead.reveal * (1 - named), 0.5, 0.65);
        if (reveal <= 0.02) continue;
        final pendant = _Pendant(point, bead.ms, x, reveal, isSelected);
        if (!isSelected) {
          wanted.add(pendant);
        } else if (math.min(bead.reveal, bead.fade) > clearest) {
          clearest = math.min(bead.reveal, bead.fade);
          selected = pendant;
        }
      }
    }
    if (selected != null) wanted.add(selected);
    _hang(c, wanted);
  }

  /// Where [bead] is drawn. A group stands for a stretch of time, so near now
  /// it makes way for the bead of light; a single item never moves.
  static double _placeOf(FrameContext c, ClusterBead bead) {
    final x = c.viewport.xOf(bead.ms);
    if (bead.count == 1) return x;
    final away = x - c.nowX;
    // The push fades out slowly, so that two groups side by side stay apart.
    final push = 19 * bead.fade * math.exp(-away.abs() / 110);
    return x + (away < 0 ? -push : push);
  }

  /// How long [point] is on screen; 0 when it takes no time.
  static double _lengthOf(FrameContext c, TimelinePoint point) =>
      point.end == null || point.allDay || point.isDone
      ? 0
      : (msOf(point.end!) - msOf(point.start)) * c.viewport.pxPerMs;

  /// How far inside its sleeve the round end of [point] has its middle.
  static double _insetOf(FrameContext c, TimelinePoint point) =>
      10 * smoothRamp(_lengthOf(c, point), _blockFrom, _blockWhole);

  /// Adds the sleeve of an item that takes time. Where it is too short to see,
  /// its mark stands for it.
  void _addBlock(FrameContext c, ClusterBead bead, TimelinePoint point, double x) {
    final length = _lengthOf(c, point);
    if (length <= 0) return;
    final right = x + length;
    if (right < -12 || x > c.viewport.width + 12) return;
    final opacity =
        smoothRamp(length, _blockFrom, _blockWhole) *
        smoothRamp(bead.reveal, 0.4, 0.8) *
        c.presence(point.id) *
        c.dragPresence(point.id);
    if (opacity <= 0.01) return;
    final color = point.color ?? TimelineColors.neutral;
    c.frame.blocks.add(
      BlockShape(
        point.id,
        x,
        right,
        color,
        opacity,
        isPast: msOf(point.end!) <= c.nowMs,
        isSelected: c.isSelected(point.id),
      ),
    );
    c.frame.targets.add(
      TimelineTarget([point.id], Box(x, c.metrics.threadY - 10, right, c.metrics.threadY + 10)),
    );
    if (c.canStretch &&
        c.isSelected(point.id) &&
        point.isResizable &&
        length >= _graspable &&
        c.drag == null) {
      c.frame.handles = HandleShape(point.id, x, right, color, c.focus * opacity);
    }
  }

  void _addBead(FrameContext c, ClusterBead bead, List<TimelinePoint> members, double x) {
    if (x < -30 || x > c.viewport.width + 30) return;
    final y = c.metrics.threadY;
    final ids = [for (final p in members) p.id];
    final single = members.length == 1 ? members.single : null;
    final holdsSelected = ids.any(c.isSelected);
    final arrival = bead.reveal >= 1 ? 1.0 : smoothRamp(bead.reveal, 0.2, 0.45);
    c.frame.beads.add(
      BeadShape(
        kind: switch (single?.kind) {
          null => BeadKind.group,
          TimelinePointKind.task => single!.isDone ? BeadKind.done : BeadKind.task,
          TimelinePointKind.appointment => BeadKind.appointment,
          TimelinePointKind.deadline => BeadKind.deadline,
          TimelinePointKind.log => BeadKind.log,
        },
        x: x,
        y: y,
        color: single?.color ?? TimelineColors.neutral,
        opacity:
            bead.fade *
            arrival *
            (holdsSelected ? 1 : c.presence(null)) *
            (single == null ? 1 : c.dragPresence(single.id)),
        isPast: bead.ms <= c.nowMs,
        id: single?.id,
        count: members.length,
        isSelected: holdsSelected,
      ),
    );
    if (holdsSelected) c.frame.selectedAt = (x, y);
    final half = single == null ? 11.0 : 7.0;
    final box = Box(x - half, y - half, x + half, y + half);
    c.above.addBox(box, owner: single?.id);
    c.below.addBox(box);
    if (bead.fade > 0.5 && arrival > 0.5) {
      c.frame.targets.add(
        TimelineTarget(ids, box, canPart: bead.canPart, priority: single == null ? 2 : 3),
      );
    }
  }

  void _hang(FrameContext c, List<_Pendant> wanted) {
    final rows = PendantRows(c.metrics.pendantRows);
    // The selected one first, then right to left: a stem is then always left
    // of the bodies that are nearer to the thread.
    wanted.sort((a, b) {
      if (a.isSelected != b.isSelected) return a.isSelected ? -1 : 1;
      // What was only logged gives way to what was planned.
      final aLog = a.point.kind == TimelinePointKind.log;
      if (aLog != (b.point.kind == TimelinePointKind.log)) return aLog ? 1 : -1;
      final byTime = b.ms.compareTo(a.ms);
      return byTime != 0 ? byTime : a.point.id.compareTo(b.point.id);
    });
    for (final pendant in wanted) {
      final point = pendant.point;
      final title = TimelineText(
        TimelineTextRole.title,
        point.title,
        color: point.isDone || point.kind == TimelinePointKind.log ? TimelineColors.muted : null,
        maxWidth: _maxLabel,
      );
      final meta = TimelineText(
        TimelineTextRole.meta,
        c.strings.pointTime(point),
        maxWidth: _maxLabel,
      );
      final width = math.max(c.measurer.widthOf(title), c.measurer.widthOf(meta));
      final length = _lengthOf(c, point);
      final endX = pendant.x + length;
      // From under the round end of a sleeve, not from its corner.
      final stemX = pendant.x + _insetOf(c, point);

      // Text of an item that began off screen stays in view while it lasts.
      var textLeft = stemX + _textInset;
      if (stemX < 4 && length > 0) {
        textLeft = math.max(textLeft, math.min(12, endX - width));
      }
      final overflows = textLeft + width > c.viewport.width - 8;
      final turns = pendant.isSelected && overflows && stemX - _textInset - width > 8;
      if (turns) textLeft = stemX - _textInset - width;
      final left = math.min(stemX, textLeft);
      final right = math.max(stemX, textLeft + width);
      final row = rows.place(
        stemX: stemX,
        left: left,
        right: right,
        preferred: c.memory.slotOf(point.id),
      );
      if (row == null) {
        if (pendant.isSelected) _caption(c, pendant, title);
        continue;
      }
      final appeared = c.memory.show(point.id, row);
      if (right < 0 || left > c.viewport.width) continue;

      final top = c.metrics.rowY(row);
      final titleHeight = c.measurer.heightOf(TimelineTextRole.title);
      final metaHeight = c.measurer.heightOf(TimelineTextRole.meta);
      final bottom = top + 5 + titleHeight + metaHeight;
      final opacity = pendant.reveal * appeared * c.presence(point.id) * c.dragPresence(point.id);
      final color = point.color ?? TimelineColors.neutral;
      c.frame.pendants.add(
        PendantShape(
          id: point.id,
          stemX: stemX,
          top: top,
          bottom: bottom,
          jointY: top + 4 + titleHeight / 2,
          side: turns ? -1 : 1,
          color: color,
          opacity: opacity * (point.isDone ? 0.5 : 1),
          showsStem: stemX > -4 && stemX < c.viewport.width + 4,
        ),
      );
      c.below.addSegment(stemX, c.metrics.threadY, stemX, bottom, width: 1.5);
      c.frame.labels
        ..add(
          PlacedLabel(
            title,
            Box.at(textLeft, top + 4, width, titleHeight),
            opacity,
            ownerId: point.id,
          ),
        )
        ..add(
          PlacedLabel(
            meta,
            Box.at(textLeft, top + 4 + titleHeight, width, metaHeight),
            opacity,
            ownerId: point.id,
          ),
        );
      c.frame.targets.add(TimelineTarget([point.id], Box(left, top, right, bottom), priority: 1));
    }
  }

  /// Names the selected item in the row kept free for it, when the view is too
  /// low for pendants.
  void _caption(FrameContext c, _Pendant pendant, TimelineText title) {
    if (pendant.x < 0 || pendant.x > c.viewport.width) return;
    final box = c.captionBox(title, pendant.x);
    c.above.place(box);
    c.frame.labels.add(
      PlacedLabel(title, box, c.memory.show(pendant.point.id, -1), ownerId: pendant.point.id),
    );
  }
}

class _Pendant {
  const _Pendant(this.point, this.ms, this.x, this.reveal, this.isSelected);
  final TimelinePoint point;
  final double ms, x, reveal;
  final bool isSelected;
}
