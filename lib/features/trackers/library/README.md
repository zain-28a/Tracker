# features/trackers/library

The lists of the Trackers screen and what their rows do.

- `library_controller.dart`: `LibraryController`, the state: lists, filter and every action.
- `library_actions.dart`: `LibraryActions`, the actions with their undo toasts and navigation.
- `library_lists.dart`: `ActiveList`, `ArchivedList`, `DeletedList`.
- `tracker_groups.dart`: grouping by category and the order after a move. Pure Dart.
- `tracker_row.dart`, `tracker_summary.dart`: a row, and its second line in words.
- `tracker_menu.dart`: the sheet of actions behind a row's button.
- `reorderable_groups.dart`: `ReorderableGroups`, tiles whose rows are carried between groups.
  Its parts: `reorder_group.dart` (the data), `reorder_geometry.dart` (where a row can land),
  `reorder_proxy.dart` (the row in the air), `reorder_parts.dart`, `edge_scroller.dart`.
- `presence_column.dart`: `PresenceColumn`, children that open and close their own space.
