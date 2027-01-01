import 'geometry.dart';
import 'timeline_viewport.dart';

class _Line {
  const _Line(this.x0, this.y0, this.x1, this.y1, this.half, this.owner);
  final double x0, y0, x1, y1, half;
  final Object? owner;
}

/// The obstacle map that keeps text clear.
///
/// Lines and marks are entered first. Every label is then asked for its
/// clearance, and once placed becomes an obstacle for the next one. A label
/// whose clearance is zero is dropped, never drawn over something: that is
/// the guarantee that no line or label ever crosses a label.
///
/// Clearance also drives opacity ([opacityFor]), so a label fades as
/// something approaches it under the fingers instead of blinking out. The
/// fade is short: a view may come to rest inside it, and faint text at rest
/// looks like a fault.
class LabelField {
  final List<(Box, Object?)> _boxes = [];
  final List<_Line> _lines = [];

  final List<(Box, Object?)> _placed = [];

  /// The gap at which a label is fully visible.
  static const double comfortable = 7;

  /// Enters a mark. A label with the same [owner] may come near it.
  void addBox(Box box, {Object? owner}) => _boxes.add((box, owner));

  /// Enters a line drawn [width] pixels wide.
  void addSegment(double x0, double y0, double x1, double y1, {double width = 2, Object? owner}) =>
      _lines.add(_Line(x0, y0, x1, y1, width / 2, owner));

  /// Enters a curve drawn [width] pixels wide.
  void addCubic(CurveSegment curve, {double width = 2, Object? owner}) {
    const steps = 14;
    var (x, y) = (curve.x0, curve.y0);
    for (var i = 1; i <= steps; i++) {
      final (nextX, nextY) = curve.at(i / steps);
      // Half a pixel more covers the sagitta between two samples.
      addSegment(x, y, nextX, nextY, width: width + 1, owner: owner);
      (x, y) = (nextX, nextY);
    }
  }

  /// Enters a whole branch.
  void addBranch(BranchCurve curve, {double width = 2, Object? owner}) {
    addCubic(curve.outward, width: width, owner: owner);
    if (curve.levelEndX > curve.levelStartX) {
      addSegment(
        curve.levelStartX,
        curve.levelY,
        curve.levelEndX,
        curve.levelY,
        width: width,
        owner: owner,
      );
    }
    final inward = curve.inward;
    if (inward != null) addCubic(inward, width: width, owner: owner);
  }

  /// The gap between [box] and the nearest thing, at most [comfortable]. 0
  /// when it touches anything at all.
  ///
  /// Things of the same [owner] still block, but may be close: a branch's
  /// own label sits right on top of it. What belongs to [ignoring] is left out.
  double clearance(Box box, {Object? owner, Object? ignoring}) {
    var best = comfortable;
    void meet(double gap, Object? by) {
      final counted = owner != null && by == owner ? gap * 4 : gap;
      if (counted < best) best = counted;
    }

    final reach = box.inflate(comfortable);
    for (final (other, by) in _boxes) {
      if (ignoring != null && by == ignoring) continue;
      if (reach.overlaps(other)) meet(box.distanceTo(other), by);
      if (best <= 0) return 0;
    }
    for (final (other, by) in _placed) {
      if (ignoring != null && by == ignoring) continue;
      if (reach.overlaps(other)) meet(box.distanceTo(other), null);
      if (best <= 0) return 0;
    }
    for (final line in _lines) {
      if (ignoring != null && line.owner == ignoring) continue;
      final pad = comfortable + line.half;
      if ((line.x0 < box.left - pad && line.x1 < box.left - pad) ||
          (line.x0 > box.right + pad && line.x1 > box.right + pad) ||
          (line.y0 < box.top - pad && line.y1 < box.top - pad) ||
          (line.y0 > box.bottom + pad && line.y1 > box.bottom + pad)) {
        continue;
      }
      meet(box.distanceToSegment(line.x0, line.y0, line.x1, line.y1) - line.half, line.owner);
      if (best <= 0) return 0;
    }
    return best;
  }

  /// The clearance a label needs to take a place. It keeps the place until it has
  /// faded out there, so it never leaves one while it can be seen.
  static const double arrival = comfortable / 2;

  /// At this clearance a label has faded out. It gives up its place, and has to
  /// find one again like a new label.
  static const double gone = 0.5;

  /// How visible a label with [clearance] is.
  static double opacityFor(double clearance) => smoothRamp(clearance, gone, 3.5);

  /// Enters a placed label. It blocks everything alike; [owner] only matters for
  /// what a clearance ignores.
  void place(Box box, {Object? owner}) => _placed.add((box, owner));
}
