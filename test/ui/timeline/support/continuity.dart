import 'package:disciline/ui/timeline/engine/geometry.dart';
import 'package:disciline/ui/timeline/scene/timeline_frame.dart';

/// Something the eye sees in a frame: what it is, where, and how clearly.
typedef Seen = ({String what, Box box, double opacity});

/// Everything in [frame] that is text or a mark.
List<Seen> seenIn(TimelineFrame frame, {bool axis = true}) => [
  for (final l in [...frame.labels, if (axis) ...frame.axis])
    (what: 'label "${l.text.text}"', box: l.box, opacity: l.opacity),
  if (frame.nowChip case final chip?) (what: 'now', box: chip.box, opacity: chip.opacity),
  if (frame.deadlineThread case final t?) (what: 'pill', box: t.labelBox, opacity: t.opacity),
  for (final b in frame.beads)
    (what: 'bead ${b.id}', box: Box(b.x - 11, b.y - 11, b.x + 11, b.y + 11), opacity: b.opacity),
  for (final d in frame.deadlines)
    (what: 'deadline ${d.id}', box: Box(d.x - 7, 0, d.x + 7, 14), opacity: d.opacity),
  for (final p in frame.pendants)
    (what: 'stem ${p.id}', box: Box(p.stemX, p.top, p.stemX + 13, p.jointY), opacity: p.opacity),
  for (final s in frame.spans)
    (what: 'span ${s.id}', box: Box(s.left, 0, s.right, 10), opacity: s.opacity),
  for (final b in frame.blocks)
    (what: 'sleeve ${b.id}', box: Box(b.left, 0, b.right, 20), opacity: b.opacity),
];

/// The heights and opacities of every line over the thread at [x], give or take
/// [slack].
List<(String, double, double)> linesAt(TimelineFrame frame, double x, {double slack = 0}) {
  final found = <(String, double, double)>[];
  void segment(String what, CurveSegment s, double opacity) {
    final (from, to) = s.x0 < s.x3 ? (s.x0, s.x3) : (s.x3, s.x0);
    if (x >= from - slack && x <= to + slack) found.add((what, s.yAt(x), opacity));
  }

  for (final b in frame.branches) {
    final what = 'branch ${b.id}';
    segment(what, b.curve.outward, b.opacity);
    if (b.curve.inward case final inward?) segment(what, inward, b.opacity);
    if (x > b.curve.levelStartX - slack && x < b.curve.levelEndX + slack) {
      found.add((what, b.curve.levelY, b.opacity));
    }
  }
  if (frame.deadlineThread case final t?) segment('deadline thread', t.curve, t.opacity);
  return found;
}

/// Lists what moved, came or went at once between two frames that are [step]
/// pixels apart at most, on a screen [width] wide.
///
/// Whatever can be seen in one has to be in the other, near the same place and
/// about as clear: a name that something runs into fades over three pixels. Only what is at the very edge of the screen may be missing.
/// It knows nothing of how the layout works.
List<String> leapsBetween(
  TimelineFrame a,
  TimelineFrame b, {
  required double width,
  required double step,
  double fade = 0.5,
  bool axis = true,
}) {
  final leaps = <String>[];
  void look(TimelineFrame from, TimelineFrame to, String verb) {
    final others = seenIn(to, axis: axis);
    for (final one in seenIn(from, axis: axis)) {
      if (one.opacity <= fade) continue;
      if (one.box.right < step + 1 || one.box.left > width - step - 1) continue;
      final twins = others.where(
        (other) =>
            other.what == one.what &&
            (other.box.left - one.box.left).abs() <= step + 1 &&
            (other.box.top - one.box.top).abs() <= step + 1,
      );
      final clearest = twins.fold(0.0, (m, t) => t.opacity > m ? t.opacity : m);
      if (one.opacity - clearest > fade) {
        leaps.add(
          '${one.what} $verb at ${one.box} (${one.opacity.toStringAsFixed(2)}'
          ', then ${clearest.toStringAsFixed(2)})',
        );
      }
    }
  }

  look(a, b, 'left');
  look(b, a, 'came');
  return leaps;
}

/// Lists the lines that [b] does not draw where [a] does, when the content has
/// moved by [dx] in between: panning must carry every line along as it is.
List<String> bentLines(TimelineFrame a, TimelineFrame b, {required double width, double dx = 0}) {
  final leaps = <String>[];
  for (var x = 4.0; x < width - 4; x += 12) {
    final after = linesAt(b, x + dx, slack: 0.01);
    for (final (what, y, opacity) in linesAt(a, x)) {
      if (opacity <= 0.02) continue;
      final kept = after.any((o) => (o.$2 - y).abs() < 0.5 && (o.$3 - opacity).abs() < 0.05);
      if (!kept) leaps.add('$what at $x, height $y, has changed');
    }
  }
  return leaps;
}
