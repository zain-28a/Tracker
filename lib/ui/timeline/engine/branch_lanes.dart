import 'dart:math' as math;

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

  /// Whether both are away from the thread at some moment. Two that are open
  /// always are, also when one only begins now.
  bool overlaps(BranchExtent other) =>
      (isOpen && other.isOpen) || (fromMs < other.toMs && other.fromMs < toMs);
}

/// The lanes given to a set of branches.
class BranchLanes {
  /// Creates a result.
  const BranchLanes(this.laneOf, [this.folded = const [], this.foldLane = 0]);

  /// The outermost lane in use, 0 for none.
  int get count => laneOf.values.fold(foldLane, math.max);

  /// The lane of the fold, 0 without one.
  final int foldLane;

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
///    that would take more than [easyLanes], the rule gives way: beyond that lanes lie
///    closer together.
/// 4. When lanes still run out, a branch takes any lane that is free.
/// 5. After that overdue branches fold into one, which takes the outermost lane,
///    and closed branches that do not fit are left out.
///
/// Lanes are decided in time, not in pixels, so they do not change while
/// zooming.
BranchLanes assignBranchLanes(
  List<BranchExtent> branches, {
  required int maxLanes,
  int? easyLanes,
}) {
  final easy = easyLanes ?? maxLanes;
  assert(easy >= 1 && easy <= maxLanes);
  final sorted = [...branches]
    ..sort((a, b) {
      final byLength = a.lengthMs.compareTo(b.lengthMs);
      return byLength != 0 ? byLength : a.id.compareTo(b.id);
    });
  final wanted = _assign(sorted, (branch) => branch.postponements.clamp(1, easy));
  if (wanted.values.every((lane) => lane <= easy)) return BranchLanes(wanted);

  final compact = _assign(sorted, (_) => 1);
  if (compact.values.every((lane) => lane <= maxLanes)) return BranchLanes(compact);

  // Still too many. Keep what fits, in any lane that is free, and only then fold
  // overdue branches. The outermost lane is the fold's alone, also when it is
  // the only one: two overdue tasks drawn over each other would look like one.
  final kept = _fit(sorted, compact, maxLanes);
  if (sorted.every((b) => !b.isOpen || kept.containsKey(b.id))) return BranchLanes(kept);
  final beside = _fit(sorted, compact, maxLanes - 1);
  final folded = [
    for (final branch in sorted.reversed)
      if (branch.isOpen && !beside.containsKey(branch.id)) branch,
  ];
  // What was over before the fold begins may still use its lane.
  final begin = folded.map((b) => b.fromMs).reduce((a, b) => a < b ? a : b);
  for (final branch in sorted) {
    if (beside.containsKey(branch.id) || branch.isOpen || branch.toMs > begin) continue;
    if (_isFree(maxLanes, branch, sorted, beside)) beside[branch.id] = maxLanes;
  }
  return BranchLanes(beside, [for (final branch in folded) branch.id], maxLanes);
}

/// The lanes of [compact] up to [limit]. What lies further out takes a free lane
/// further in, if there is one: it may cross another then, which is better than
/// not being there. Overdue branches choose first.
Map<String, int> _fit(List<BranchExtent> sorted, Map<String, int> compact, int limit) {
  final kept = {
    for (final MapEntry(:key, :value) in compact.entries)
      if (value <= limit) key: value,
  };
  for (final isOpen in [true, false]) {
    for (final branch in sorted) {
      if (branch.isOpen != isOpen || kept.containsKey(branch.id)) continue;
      for (var lane = 1; lane <= limit; lane++) {
        if (!_isFree(lane, branch, sorted, kept)) continue;
        kept[branch.id] = lane;
        break;
      }
    }
  }
  return kept;
}

bool _isFree(int lane, BranchExtent branch, List<BranchExtent> all, Map<String, int> lanes) =>
    !all.any((other) => lanes[other.id] == lane && other.overlaps(branch));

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
