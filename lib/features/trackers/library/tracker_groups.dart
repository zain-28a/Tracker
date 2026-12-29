import '../../../domain/models/category.dart';
import '../../../domain/models/tracker.dart';

/// A category with its trackers, as the library shows them.
class TrackerGroup {
  /// Creates a group; a `null` [category] is the group without one.
  const TrackerGroup({required this.category, required this.trackers});

  /// The category, or `null` for the trackers that have none.
  final Category? category;

  /// The trackers, in the user's order.
  final List<Tracker> trackers;

  /// The id of [TrackerGroup]s without a category.
  static const String noCategoryId = '';

  /// A stable id: the category's, or [noCategoryId].
  String get id => category?.id ?? noCategoryId;
}

/// Sorts [trackers] into groups: one per category in the order of
/// [categories], then the ones without a category.
///
/// A tracker whose category no longer exists counts as having none. An empty
/// category is kept only with [keepEmpty]; the last group only when it holds
/// something.
List<TrackerGroup> groupTrackers(
  List<Tracker> trackers,
  List<Category> categories, {
  bool keepEmpty = false,
}) {
  final byCategory = <String, List<Tracker>>{
    for (final category in categories) category.id: <Tracker>[],
  };
  final loose = <Tracker>[];
  for (final tracker in trackers) {
    (byCategory[tracker.categoryId] ?? loose).add(tracker);
  }
  return <TrackerGroup>[
    for (final category in categories)
      if (keepEmpty || byCategory[category.id]!.isNotEmpty)
        TrackerGroup(category: category, trackers: byCategory[category.id]!),
    if (loose.isNotEmpty) TrackerGroup(category: null, trackers: loose),
  ];
}

/// The new overall order after [movedId] is put into a group just before
/// [beforeId], or after the last of [groupIds] when [beforeId] is `null`.
///
/// Only the moved tracker changes place: the trackers of other groups keep
/// their positions relative to one another.
List<String> orderAfterMove(
  List<String> order, {
  required String movedId,
  required List<String> groupIds,
  String? beforeId,
}) {
  final result = List<String>.of(order)..remove(movedId);
  final others = groupIds.where((id) => id != movedId);
  final int index;
  if (beforeId != null) {
    index = result.indexOf(beforeId);
  } else if (others.isNotEmpty) {
    index = result.indexOf(others.last) + 1;
  } else {
    index = result.length;
  }
  return result..insert(index < 0 ? result.length : index, movedId);
}
