import 'dart:math' as math;

/// One place a dragged row can be dropped.
class DropSlot {
  /// Describes the place before [beforeId] in [groupId] (last when `null`).
  const DropSlot({
    required this.groupId,
    required this.beforeId,
    required this.top,
    this.reach = 0,
    this.isHome = false,
  });

  /// The group it is in.
  final String groupId;

  /// The row it is in front of, or `null` for the end of the group.
  final String? beforeId;

  /// Where the row's top edge rests once dropped here, in the list's own
  /// coordinates.
  final double top;

  /// How far below [top] a held row still counts as exactly here.
  ///
  /// An empty group below the row stands lower while the row's old place is
  /// open than once it has closed. Holding the row over what the eye sees
  /// there must choose it, so its one place reaches down that far.
  final double reach;

  /// Whether this is where the row was picked up.
  final bool isHome;

  /// How far a row held at [y] is from here.
  double distanceTo(double y) => y < top ? top - y : math.max(0, y - top - reach);
}

/// The measured rows of one group at the moment of picking up.
class GroupMeasure {
  /// Describes a group whose rows start at [top].
  const GroupMeasure({required this.id, required this.top, required this.rows});

  /// The group's id.
  final String id;

  /// The top of its first row (or of its placeholder).
  final double top;

  /// Its rows, top to bottom: id and height.
  final List<({String id, double height})> rows;
}

/// Every place the row [draggedId] can be dropped, top to bottom.
///
/// The tops are those of the settled layout, so the choice never depends on
/// neighbours that are still moving. [placeholderHeight] is what a group
/// shows in place of rows when it has none.
List<DropSlot> dropSlots(
  List<GroupMeasure> groups,
  String draggedId, {
  required double placeholderHeight,
}) {
  final slots = <DropSlot>[];
  // How far everything below the dragged row moves once it is gone.
  var shift = 0.0;
  for (final group in groups) {
    final home = group.rows.indexWhere((row) => row.id == draggedId);
    var top = group.top + shift;
    for (final (i, row) in group.rows.indexed) {
      if (i == home) {
        slots.add(
          DropSlot(
            groupId: group.id,
            beforeId: i + 1 < group.rows.length ? group.rows[i + 1].id : null,
            top: top,
            isHome: true,
          ),
        );
        continue;
      }
      if (home < 0 || i != home + 1) {
        slots.add(DropSlot(groupId: group.id, beforeId: row.id, top: top));
      }
      top += row.height;
    }
    if (home < 0 || home != group.rows.length - 1) {
      final reach = group.rows.isEmpty ? math.max<double>(0, -shift) : 0.0;
      slots.add(DropSlot(groupId: group.id, beforeId: null, top: top, reach: reach));
    }
    if (home >= 0) {
      shift = -group.rows[home].height;
      if (group.rows.length == 1) shift += placeholderHeight;
    }
  }
  return slots;
}

/// The slot whose rest position is nearest to a row held at [top]. The
/// [current] one wins unless another is clearly nearer, so a finger resting
/// between two places does not make them flicker.
DropSlot nearestSlot(List<DropSlot> slots, double top, DropSlot current, {double bias = 6}) {
  var best = current;
  var distance = current.distanceTo(top) - bias;
  for (final slot in slots) {
    final d = slot.distanceTo(top);
    if (d < distance) {
      best = slot;
      distance = d;
    }
  }
  return best;
}
