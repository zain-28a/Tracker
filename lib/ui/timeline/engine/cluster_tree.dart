import 'dart:collection';

import 'timeline_viewport.dart';

/// One mark on the thread after gathering: a single item or a counted group.
class ClusterBead {
  /// Creates a bead for the items [first] to [last] (inclusive, in time
  /// order) of the tree.
  const ClusterBead({
    required this.ms,
    required this.first,
    required this.last,
    required this.reveal,
    required this.fade,
    required this.canPart,
  });

  /// Where it sits now. While a group parts, its members travel from the
  /// group's place to their own.
  final double ms;

  /// Index of its first item.
  final int first;

  /// Index of its last item.
  final int last;

  /// How far it has parted from the group it belongs to, 0 to 1. Labels
  /// appear with it.
  final double reveal;

  /// The opacity of the mark. Below 1 only for a group that is dissolving
  /// into its members.
  final double fade;

  /// Whether zooming in can take it apart.
  final bool canPart;

  /// How many items it holds.
  int get count => last - first + 1;
}

class _Node {
  _Node(this.first, this.last, this.startMs, this.endMs, [this.left, this.right]);

  final int first, last;
  final double startMs, endMs;
  final _Node? left, right;

  double get diameter => endMs - startMs;
  double get center => (startMs + endMs) / 2;
}

/// Gathers items into groups by how close they are on screen.
///
/// The grouping is decided once, in time: neighbours are merged smallest
/// union first (complete linkage) into a tree. A zoom level only chooses how
/// deep to look, so panning never regroups anything, zooming out only joins
/// and zooming in only parts, and the parting is a continuous function of the
/// zoom that the fingers drive. Nothing can flicker.
///
/// Two settled beads are never closer than half of [gatherPx].
class ClusterTree {
  /// Builds the tree over [times], which must be ascending.
  factory ClusterTree(List<double> times) {
    final count = times.length;
    if (count == 0) return ClusterTree._(times, null);
    final nodes = List<_Node?>.generate(count, (i) => _Node(i, i, times[i], times[i]));
    final next = List<int>.generate(count, (i) => i + 1 < count ? i + 1 : -1);
    final previous = List<int>.generate(count, (i) => i - 1);
    // Candidate merges of slot i with the slot after it, smallest first.
    final diameters = List<double>.filled(count, 0);
    final queue = SplayTreeSet<int>((a, b) {
      final byDiameter = diameters[a].compareTo(diameters[b]);
      return byDiameter != 0 ? byDiameter : a.compareTo(b);
    });
    for (var i = 0; i + 1 < count; i++) {
      diameters[i] = times[i + 1] - times[i];
      queue.add(i);
    }
    while (queue.isNotEmpty) {
      final slot = queue.first;
      queue.remove(slot);
      final other = next[slot];
      if (next[other] >= 0) queue.remove(other);
      final before = previous[slot];
      if (before >= 0) queue.remove(before);
      final left = nodes[slot]!;
      final right = nodes[other]!;
      final merged = _Node(left.first, right.last, left.startMs, right.endMs, left, right);
      nodes[slot] = merged;
      nodes[other] = null;
      next[slot] = next[other];
      if (next[slot] >= 0) {
        previous[next[slot]] = slot;
        diameters[slot] = nodes[next[slot]]!.endMs - merged.startMs;
        queue.add(slot);
      }
      if (before >= 0) {
        diameters[before] = merged.endMs - nodes[before]!.startMs;
        queue.add(before);
      }
    }
    return ClusterTree._(times, nodes[0]);
  }

  ClusterTree._(this.times, this._root);

  /// The instants the tree was built over.
  final List<double> times;

  final _Node? _root;

  /// A group whose items span at most this many pixels is one bead.
  static const double gatherPx = 50;

  /// A group whose items span at least this many pixels has fully parted.
  static const double partPx = 68;

  /// The beads at [pxPerMs] that fall between [fromMs] and [toMs], in time
  /// order. [maxPxPerMs] is the closest zoom there is, for
  /// [ClusterBead.canPart].
  List<ClusterBead> beads({
    required double pxPerMs,
    required double fromMs,
    required double toMs,
    double maxPxPerMs = double.infinity,
  }) {
    final result = <ClusterBead>[];
    void visit(_Node node, double parentMs, double reveal) {
      if (node.endMs < fromMs || node.startMs > toMs) return;
      final place = parentMs + (node.center - parentMs) * reveal;
      final left = node.left;
      final open = left == null ? 0.0 : smoothRamp(node.diameter * pxPerMs, gatherPx, partPx);
      if (open < 1) {
        final fade = left == null ? 1.0 : 1 - smoothRamp(open, 0.2, 0.45);
        if (fade > 0) {
          result.add(
            ClusterBead(
              ms: place,
              first: node.first,
              last: node.last,
              reveal: reveal,
              fade: fade,
              canPart: left != null && node.diameter * maxPxPerMs > partPx,
            ),
          );
        }
      }
      if (left != null && open > 0) {
        visit(left, place, open);
        visit(node.right!, place, open);
      }
    }

    final root = _root;
    if (root != null) visit(root, root.center, 1);
    return result;
  }
}
