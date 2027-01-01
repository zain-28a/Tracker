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

  /// How far the light around a mark reaches.
  static const double _glow = 36;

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
    final lanes = c.lanes.laneOf;
    final arcs = {
      for (final branch in c.index.branches)
        if (!branch.isOpen && lanes.containsKey(branch.id))
          branch.id: BranchBuilder.presenceOf(branch, c.viewport),
    };
    final wanted = <_Pendant>[];
    // How visible the name of the selected item would be if it were not.
    var selectedReveal = 0.0;
    for (final bead in beads) {
      final members = c.index.onThread.sublist(bead.first, bead.last + 1);
      final x = _placeOf(c, bead);
      if (members.length == 1) _addBlock(c, bead, members.single, x);
      // The ring of a task sits in the round end of its sleeve.
      final only = members.length == 1 ? members.single : null;
      _addBead(c, bead, members, x + (only == null ? 0 : _beadInsetOf(c, only)));
      final shared = members.length > 1 && !bead.canPart && members.length <= _maxShared;
      for (final point in members) {
        if (members.length > 1 && !shared) continue;
        // A postponed task is named on its branch while that is visible.
        final reveal = smoothRamp(bead.reveal * (1 - (arcs[point.id] ?? 0)), 0.5, 0.65);
        if (c.isSelected(point.id)) {
          selectedReveal = math.max(selectedReveal, reveal);
        } else if (reveal > 0) {
          wanted.add(_Pendant(point, bead.ms, x, reveal, false));
        }
      }
    }
    final selected = c.focus > 0 ? c.index.points[c.selectedId] : null;
    final x = selected == null ? null : selectedX(c, selected);
    if (selected != null && x != null) {
      c.frame.selectedAt = (x, c.metrics.threadY);
      final reveal = mix(
        selectedReveal,
        1 - BranchBuilder.nameWeight(arcs[selected.id] ?? 0),
        c.focus,
      );
      if (reveal > 0) {
        wanted.add(
          _Pendant(
            selected,
            c.index.anchors[selected.id]!,
            x - _insetOf(c, selected),
            reveal,
            true,
          ),
        );
      }
    }
    _hang(c, wanted);
  }

  /// Where the mark of [point] is, on screen or off it. While a group parts it is
  /// on its way from the group's place to its own. Null for an overdue task,
  /// which is not on the thread.
  static double? selectedX(FrameContext c, TimelinePoint point) {
    final place = c.index.placeOnThread[point.id];
    if (place == null) return null;
    final anchor = c.index.anchors[point.id]!;
    double? x;
    // What is left for the beads further in, which the group gives way to.
    var rest = 1.0;
    final beads = c.index.tree.beads(
      pxPerMs: c.viewport.pxPerMs,
      fromMs: anchor,
      toMs: anchor,
      maxPxPerMs: c.maxPxPerDay / kMsPerDay,
    );
    for (final bead in beads) {
      if (place < bead.first || place > bead.last) continue;
      final at = _placeOf(c, bead) + (bead.count == 1 ? _beadInsetOf(c, point) : 0);
      x = x == null ? at : mix(x, at, rest);
      rest *= 1 - bead.fade;
    }
    return x;
  }

  static double _beadInsetOf(FrameContext c, TimelinePoint point) =>
      point.isTask ? _insetOf(c, point) : 0;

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
    if (right < -_glow || x > c.viewport.width + _glow) return;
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
    if (x < -_glow || x > c.viewport.width + _glow) return;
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
    final lanes = c.lanes.laneOf;
    // The selected one first, then right to left: a stem is then always left
    // of the bodies that are nearer to the thread. What is there goes before
    // what is new, so that nothing new takes its row.
    wanted.sort((a, b) {
      if (a.isSelected != b.isSelected) return a.isSelected ? -1 : 1;
      final aShown = c.memory.slotOf(a.point.id) != null;
      if (aShown != (c.memory.slotOf(b.point.id) != null)) return aShown ? -1 : 1;
      // What was only logged gives way to what was planned.
      final aLog = a.point.kind == TimelinePointKind.log;
      if (aLog != (b.point.kind == TimelinePointKind.log)) return aLog ? 1 : -1;
      final byTime = b.ms.compareTo(a.ms);
      return byTime != 0 ? byTime : a.point.id.compareTo(b.point.id);
    });
    final hung = <_Hung>[];
    var isSettled = false;
    for (final pendant in wanted) {
      final point = pendant.point;
      final before = c.memory.slotOf(point.id);
      if (!isSettled && before == null && !pendant.isSelected) {
        // Texts that slid into view are in the way of what is new.
        for (final one in hung) {
          one.slide(c, rows);
        }
        isSettled = true;
      }
      final title = TimelineText(
        TimelineTextRole.title,
        point.title,
        // A branch there was no lane for says so here.
        secondary: point.originalStart != null && !lanes.containsKey(point.id)
            ? c.strings.postponed(point.postponements)
            : null,
        color: point.isDone || point.kind == TimelinePointKind.log ? TimelineColors.muted : null,
        maxWidth: _maxLabel,
      );
      final meta = TimelineText(
        TimelineTextRole.meta,
        c.strings.pointTime(point),
        maxWidth: _maxLabel,
      );
      final width = math.max(c.measurer.widthOf(title), c.measurer.widthOf(meta));
      // From under the round end of a sleeve, not from its corner.
      final stemX = pendant.x + _insetOf(c, point);
      final place = rows.place(
        stemX: stemX,
        left: stemX,
        right: stemX + _textInset + width,
        preferred: before,
      );
      if (place == null) {
        if (pendant.isSelected) _caption(c, pendant, title);
        continue;
      }
      hung.add(_Hung(pendant, place, title, meta, width, pendant.x + _lengthOf(c, point)));
    }
    for (final one in hung) {
      one.slide(c, rows);
      _add(c, one);
    }
  }

  void _add(FrameContext c, _Hung one) {
    final _Hung(:pendant, :place, :width) = one;
    final point = pendant.point;
    final appeared = c.memory.show(point.id, place.row);
    final stemX = place.stemX;
    final textLeft = stemX + _textInset + one.shift;
    final right = textLeft + width;
    if (right < 0 || stemX > c.viewport.width) return;

    final top = c.metrics.rowY(place.row);
    final titleHeight = c.measurer.heightOf(TimelineTextRole.title);
    final metaHeight = c.measurer.heightOf(TimelineTextRole.meta);
    final bottom = top + 5 + titleHeight + metaHeight;
    final opacity =
        pendant.reveal *
        appeared *
        smoothRamp(place.room, 0, 1) *
        c.presence(point.id) *
        c.dragPresence(point.id);
    if (opacity <= 0) return;
    c.frame.pendants.add(
      PendantShape(
        id: point.id,
        stemX: stemX,
        top: top,
        bottom: bottom,
        jointY: top + 4 + titleHeight / 2,
        color: point.color ?? TimelineColors.neutral,
        opacity: opacity * (point.isDone ? 0.5 : 1),
        showsStem: right > -4 && stemX < c.viewport.width + 4,
      ),
    );
    c.below.addSegment(stemX, c.metrics.threadY, stemX, bottom, width: 1.5);
    c.frame.labels
      ..add(
        PlacedLabel(
          one.title,
          Box.at(textLeft, top + 4, width, titleHeight),
          opacity,
          ownerId: point.id,
        ),
      )
      ..add(
        PlacedLabel(
          one.meta,
          Box.at(textLeft, top + 4 + titleHeight, width, metaHeight),
          opacity,
          ownerId: point.id,
        ),
      );
    c.frame.targets.add(TimelineTarget([point.id], Box(stemX, top, right, bottom), priority: 1));
  }

  /// Names the selected item in the row kept free for it, when the view is too
  /// low for pendants.
  void _caption(FrameContext c, _Pendant pendant, TimelineText title) {
    final box = c.captionBox(title, pendant.x);
    final opacity = pendant.reveal * c.focus * c.memory.show(pendant.point.id, -1);
    if (opacity <= 0 || !c.isInView(box)) return;
    c.above.place(box, owner: FrameContext.selectionOwner);
    c.frame.labels.add(PlacedLabel(title, box, opacity, ownerId: pendant.point.id));
  }
}

class _Pendant {
  const _Pendant(this.point, this.ms, this.x, this.reveal, this.isSelected);
  final TimelinePoint point;
  final double ms, x, reveal;
  final bool isSelected;
}

/// A pendant that has its row.
class _Hung {
  _Hung(this.pendant, this.place, this.title, this.meta, this.width, this.endX);
  final _Pendant pendant;
  final PendantPlace place;
  final TimelineText title, meta;
  final double width, endX;

  /// How far the text has moved away from its stem.
  double shift = 0;

  /// Text of an item that began off screen stays in view while it lasts.
  void slide(FrameContext c, PendantRows rows) {
    if (endX <= pendant.x) return;
    final left = place.stemX + PendantBuilder._textInset;
    shift = rows.slide(place, math.max(0, math.min(12, endX - width) - left));
  }
}
