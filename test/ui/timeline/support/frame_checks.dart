import 'package:disciline/ui/timeline/engine/geometry.dart';
import 'package:disciline/ui/timeline/scene/branch_builder.dart';
import 'package:disciline/ui/timeline/scene/timeline_frame.dart';
import 'package:disciline/ui/timeline/scene/timeline_metrics.dart';

/// Looks at a finished frame the way an eye does and lists every place where
/// text is crossed by a line, covered by a mark or run into by other text.
///
/// It works from the shapes alone and shares nothing with the obstacle map of
/// the layout, so it catches what the layout forgets to enter there.
List<String> clashesIn(TimelineFrame frame, TimelineMetrics m) {
  final clashes = <String>[];
  final texts = <(String, String?, Box)>[
    for (final label in frame.labels)
      if (label.opacity > 0.01) (label.text.text, label.ownerId, label.box),
    if (frame.deadlineThread case final thread?) (thread.label.text, 'pill', thread.labelBox),
    if (frame.drag case final drag?) (drag.label.text, 'pill', drag.labelBox),
  ];
  final axis = <(String, String?, Box)>[
    for (final label in frame.axis)
      if (label.opacity > 0.01) (label.text.text, null, label.box),
    if (frame.nowChip case final chip?) (chip.text.text, null, chip.box),
  ];
  final all = [...texts, ...axis];
  for (var i = 0; i < all.length; i++) {
    for (var j = i + 1; j < all.length; j++) {
      if (all[i].$3.inflate(-0.25).overlaps(all[j].$3)) {
        clashes.add('text "${all[i].$1}" over text "${all[j].$1}"');
      }
    }
  }

  // Pills are opaque and painted last, so a line may run behind them.
  void line(String name, double x0, double y0, double x1, double y1) {
    for (final (text, owner, box) in all) {
      if (owner == 'pill') continue;
      if (box.inflate(-0.25).distanceToSegment(x0, y0, x1, y1) == 0) {
        clashes.add('$name crosses "$text"');
      }
    }
  }

  void curve(String name, CurveSegment s) {
    var (x, y) = s.at(0);
    for (var i = 1; i <= 40; i++) {
      final (nextX, nextY) = s.at(i / 40);
      line(name, x, y, nextX, nextY);
      (x, y) = (nextX, nextY);
    }
  }

  void branch(String name, BranchCurve b) {
    curve(name, b.outward);
    line(name, b.levelStartX, b.levelY, b.levelEndX, b.levelY);
    if (b.inward case final inward?) curve(name, inward);
  }

  line('the thread', 0, m.threadY, m.width, m.threadY);
  line('the beam', frame.nowX, m.threadY - 30, frame.nowX, m.threadY + 30);
  for (final shape in frame.branches) {
    if (shape.opacity < 0.02) continue;
    branch('branch ${shape.id}', shape.curve);
    if (shape.isOpen) {
      final c = shape.curve;
      line('open end ${shape.id}', c.endX, c.levelY, c.endX + BranchBuilder.openRun, c.levelY);
    }
  }
  for (final pendant in frame.pendants) {
    if (pendant.showsStem && pendant.opacity > 0.02) {
      final joint = pendant.jointY;
      line('stem ${pendant.id}', pendant.stemX, m.threadY + 8, pendant.stemX, joint);
      line('stem ${pendant.id}', pendant.stemX, joint, pendant.stemX + pendant.side * 13, joint);
    }
  }
  for (final block in frame.blocks) {
    if (block.opacity < 0.02) continue;
    for (final y in [m.threadY - 10, m.threadY + 10]) {
      line('sleeve ${block.id}', block.left, y, block.right, y);
    }
  }
  for (final mark in frame.deadlines) {
    line('deadline ${mark.id}', mark.x, m.threadY - 25, mark.x, m.threadY + 3);
    line('diamond ${mark.id}', mark.x - 6, m.threadY - 18, mark.x + 6, m.threadY - 18);
  }
  for (final bead in frame.beads) {
    if (bead.opacity < 0.02) continue;
    line('bead ${bead.id}', bead.x - 7, bead.y, bead.x + 7, bead.y);
    line('bead ${bead.id}', bead.x, bead.y - 7, bead.x, bead.y + 7);
  }
  if (frame.deadlineThread case final thread?) curve('the deadline thread', thread.curve);
  if (frame.drag?.curve case final dragged?) branch('the dragged branch', dragged);
  return clashes;
}
