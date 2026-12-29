/// A branch before it has a lane: the time between leaving the thread and
/// coming back to it.
class BranchExtent {
  /// Creates an extent that leaves at [fromMs] and rejoins (or, when
  /// [isOpen], has run on to now) at [toMs].
  const BranchExtent({
    required this.id,
    required this.fromMs,
    required this.toMs,
    required this.postponements,
    this.isOpen = false,
  });

  /// The task's id.
  final String id;

  /// Where it leaves the thread.
  final double fromMs;

  /// Where it rejoins, or now.
  final double toMs;

  /// How many times the task was postponed: the lane it wants at least.
  final int postponements;

  /// Whether the task is overdue, so the branch has no end yet.
  final bool isOpen;

  /// How long it runs.
  double get lengthMs => toMs - fromMs;

  /// Whether both are away from the thread at some moment.
  bool overlaps(BranchExtent other) => fromMs < other.toMs && other.fromMs < toMs;
}

/// The lanes given to a set of branches.
class BranchLanes {
  /// Creates a result.
  const BranchLanes(this.laneOf, this.folded);

  /// The lane of each branch by id. Lane 1 is next to the thread.
  final Map<String, int> laneOf;

  /// Overdue branches there was no lane for, longest first. They are shown
  /// as one counted branch.
  final List<String> folded;
}

/// Gives every branch a lane.
///
/// Rules, in order of weight:
/// 1. Two branches that are away at the same time never share a lane.
/// 2. A branch that lies inside another's time runs inside it. Overdue
///    branches all run on to now, so they nest and never cross each other.
/// 3. A branch is at least as many lanes out as the task was postponed. When
///    that would push branches past [maxLanes], the rule gives way.
/// 4. If lanes still run out, overdue branches fold into one, which takes the
///    outermost lane, and closed branches that do not fit are left out.
///
/// Lanes are decided in time, not in pixels, so they do not change while
/// zooming.
BranchLanes assignBranchLanes(List<BranchExtent> branches, {required int maxLanes}) {
  assert(maxLanes >= 1);
  final sorted = [...branches]
    ..sort((a, b) {
      final byLength = a.lengthMs.compareTo(b.lengthMs);
      return byLength != 0 ? byLength : a.id.compareTo(b.id);
    });
  final wanted = _assign(sorted, (branch) => branch.postponements.clamp(1, maxLanes));
  if (wanted.values.every((lane) => lane <= maxLanes)) return BranchLanes(wanted, const []);

  final compact = _assign(sorted, (_) => 1);
  if (compact.values.every((lane) => lane <= maxLanes)) return BranchLanes(compact, const []);

  // Still too many. Keep what fits below the outermost lane and fold the rest.
  final folded = <String>[];
  final kept = <String, int>{};
  final anyOpenOver = sorted.any((b) => b.isOpen && compact[b.id]! > maxLanes);
  // The outermost lane is the fold's alone, also when it is the only one: two
  // overdue tasks drawn over each other would look like one.
  final limit = anyOpenOver ? maxLanes - 1 : maxLanes;
  for (final branch in sorted) {
    final lane = compact[branch.id]!;
    if (lane <= limit) {
      kept[branch.id] = lane;
    } else if (branch.isOpen) {
      folded.insert(0, branch.id);
    }
  }
  return BranchLanes(kept, folded);
}

Map<String, int> _assign(List<BranchExtent> sorted, int Function(BranchExtent) least) {
  final lanes = <String, int>{};
  for (var i = 0; i < sorted.length; i++) {
    final branch = sorted[i];
    var lane = least(branch);
    for (var j = 0; j < i; j++) {
      if (!sorted[j].overlaps(branch)) continue;
      final inner = lanes[sorted[j].id]!;
      if (inner >= lane) lane = inner + 1;
    }
    lanes[branch.id] = lane;
  }
  return lanes;
}
