import 'dart:math' as math;

import '../engine/cluster_tree.dart';
import '../engine/flag_rows.dart';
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
/// groups, and the flags that name single items.
class FlagBuilder {
  /// Creates the builder; it holds no state.
  const FlagBuilder();

  static const double _maxLabel = 168;

  /// The space between a pole and its text.
  static const double _textInset = 8;

  /// Up to this many items at the same instant each get a flag of their own.
  static const int _maxShared = 4;

  /// Adds beads and flags to the frame, and the poles to the field.
  void build(FrameContext c) {
    // A screen on either side, so that rows are settled before they scroll in.
    final margin = c.viewport.spanMs * 0.75;
    final beads = c.index.tree.beads(
      pxPerMs: c.viewport.pxPerMs,
      fromMs: c.viewport.startMs - margin,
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
    final wanted = <_Flag>[];
    // While a group parts, the selected item is in the group and on its own at
    // once. The clearer of the two carries its name.
    _Flag? selected;
    var clearest = 0.0;
    for (final bead in beads) {
      final members = c.index.onThread.sublist(bead.first, bead.last + 1);
      final x = _placeOf(c, bead);
      _addBead(c, bead, members, x);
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
        final flag = _Flag(point, bead.ms, x, reveal, isSelected);
        if (!isSelected) {
          wanted.add(flag);
        } else if (math.min(bead.reveal, bead.fade) > clearest) {
          clearest = math.min(bead.reveal, bead.fade);
          selected = flag;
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

  void _addBead(FrameContext c, ClusterBead bead, List<TimelinePoint> members, double x) {
    if (x < -30 || x > c.viewport.width + 30) return;
    final y = c.metrics.threadY;
    final ids = [for (final p in members) p.id];
    final single = members.length == 1 ? members.single : null;
    final holdsSelected = ids.any(c.isSelected);
    final arrival = bead.reveal >= 1 ? 1.0 : smoothRamp(bead.reveal, 0.2, 0.45);
    c.frame.beads.add(
      BeadShape(
        kind: single == null
            ? BeadKind.group
            : single.isDone
            ? BeadKind.done
            : single.isTask
            ? BeadKind.task
            : BeadKind.appointment,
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

  void _hang(FrameContext c, List<_Flag> wanted) {
    final rows = FlagRows(c.metrics.flagRows);
    // The selected one first, then right to left: a pole is then always left
    // of the bodies that are nearer to the thread.
    wanted.sort((a, b) {
      if (a.isSelected != b.isSelected) return a.isSelected ? -1 : 1;
      final byTime = b.ms.compareTo(a.ms);
      return byTime != 0 ? byTime : a.point.id.compareTo(b.point.id);
    });
    for (final flag in wanted) {
      final point = flag.point;
      final title = TimelineText(
        TimelineTextRole.title,
        point.title,
        color: point.isDone ? TimelineColors.muted : null,
        maxWidth: _maxLabel,
      );
      final meta = TimelineText(
        TimelineTextRole.meta,
        c.strings.pointTime(point),
        maxWidth: _maxLabel,
      );
      final width = math.max(c.measurer.widthOf(title), c.measurer.widthOf(meta));
      final poleX = flag.x;
      final endMs = point.end == null || point.isDone ? null : msOf(point.end!);
      final barEnd = endMs == null
          ? poleX
          : math.max(poleX, poleX + (endMs - flag.ms) * c.viewport.pxPerMs);

      // Text of an item that began off screen stays in view while it lasts.
      var textLeft = poleX + _textInset;
      if (poleX < 4 && barEnd > poleX) {
        textLeft = math.max(textLeft, math.min(12, barEnd - width - _textInset));
      }
      final overflows = textLeft + width > c.viewport.width - 8;
      if (flag.isSelected && overflows && poleX - _textInset - width > 8) {
        textLeft = poleX - _textInset - width;
      }
      final left = math.min(poleX, textLeft);
      final right = math.max(barEnd, textLeft + width);
      final row = rows.place(
        poleX: poleX,
        left: left,
        right: right,
        preferred: c.memory.slotOf(point.id),
      );
      if (row == null) {
        if (flag.isSelected) _caption(c, flag, title);
        continue;
      }
      final appeared = c.memory.show(point.id, row);
      if (right < 0 || left > c.viewport.width) continue;

      final top = c.metrics.rowY(row);
      final titleHeight = c.measurer.heightOf(TimelineTextRole.title);
      final metaHeight = c.measurer.heightOf(TimelineTextRole.meta);
      final bottom = top + 5 + titleHeight + metaHeight;
      final opacity = flag.reveal * appeared * c.presence(point.id) * c.dragPresence(point.id);
      final color = point.color ?? TimelineColors.neutral;
      c.frame.flags.add(
        FlagShape(
          id: point.id,
          poleX: poleX,
          top: top,
          bottom: bottom,
          barEnd: barEnd,
          color: color,
          opacity: opacity * (point.isDone ? 0.5 : 1),
          showsPole: poleX > -4 && poleX < c.viewport.width + 4,
        ),
      );
      c.below.addSegment(poleX, c.metrics.threadY, poleX, bottom, width: 1.5);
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
  /// low for flags.
  void _caption(FrameContext c, _Flag flag, TimelineText title) {
    if (flag.x < 0 || flag.x > c.viewport.width) return;
    final box = c.captionBox(title, flag.x);
    c.above.place(box);
    c.frame.labels.add(
      PlacedLabel(title, box, c.memory.show(flag.point.id, -1), ownerId: flag.point.id),
    );
  }
}

class _Flag {
  const _Flag(this.point, this.ms, this.x, this.reveal, this.isSelected);
  final TimelinePoint point;
  final double ms, x, reveal;
  final bool isSelected;
}
