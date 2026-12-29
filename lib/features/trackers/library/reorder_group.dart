import 'package:flutter/widgets.dart';

/// One row of a [ReorderGroup].
@immutable
class ReorderItem {
  /// Describes a row. [child] is the row in place, [lifted] the same row
  /// without its swipe actions, shown under the finger.
  const ReorderItem({required this.id, required this.child, required this.lifted});

  /// A stable id, unique across all groups.
  final String id;

  /// The row in the list.
  final Widget child;

  /// The row while it is carried.
  final Widget lifted;
}

/// Rows on one tile, under a heading.
@immutable
class ReorderGroup {
  /// Describes a group.
  const ReorderGroup({
    required this.id,
    required this.items,
    required this.placeholder,
    this.header,
  });

  /// A stable id.
  final String id;

  /// The heading above the tile, if any.
  final String? header;

  /// The rows, top to bottom.
  final List<ReorderItem> items;

  /// A short line shown while the group has no rows.
  final String placeholder;
}

/// Tells the owner where a row was dropped: in the group `groupId`, just
/// before `beforeId`, or last when that is `null`.
typedef RowDropCallback = void Function(String id, String groupId, String? beforeId);
