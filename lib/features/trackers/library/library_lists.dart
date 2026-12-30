import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/tracker.dart';
import '../../../ui/controls/controls.dart';
import '../editor/widgets/template_tiles.dart';
import 'library_actions.dart';
import 'reorderable_groups.dart';
import 'tracker_groups.dart';
import 'tracker_menu.dart';
import 'tracker_row.dart';

/// The trackers in use, by category. Rows can be dragged anywhere, into
/// another category too, and swiped to archive or delete.
class ActiveList extends StatelessWidget {
  /// Creates the list.
  const ActiveList({super.key, required this.actions, required this.scrollInsets});

  /// What the rows do.
  final LibraryActions actions;

  /// The parts of the screen that bars cover.
  final EdgeInsets scrollInsets;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = actions.controller;
    if (controller.active.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DepthTile(
            hero: true,
            child: EmptyState(
              glowing: true,
              message: l10n.trackersEmptyActive,
              actionLabel: l10n.trackersNew,
              onAction: actions.create,
            ),
          ),
          TemplateTiles(onChosen: actions.create),
        ],
      );
    }
    final list = ReorderableGroups(
      scrollInsets: scrollInsets,
      groups: _groupsOf(context, controller.activeGroups, _row),
      onMove: (id, groupId, beforeId) =>
          unawaited(controller.move(id, groupId: groupId, beforeId: beforeId)),
    );
    // Nothing shows that a row can be picked up, so it is said.
    if (controller.active.length < 2) return list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tilePadding,
            0,
            AppSpacing.tilePadding,
            AppSpacing.md,
          ),
          child: Text(l10n.trackersDragHint, style: AppText.meta),
        ),
        list,
      ],
    );
  }

  Widget _row(BuildContext context, TrackerGroup group, int index) {
    final l10n = context.l10n;
    final controller = actions.controller;
    final tracker = group.trackers[index];
    return MoveSemantics(
      onMoveUp: index == 0 ? null : () => controller.moveBy(tracker.id, -1),
      onMoveDown: index == group.trackers.length - 1
          ? null
          : () => controller.moveBy(tracker.id, 1),
      child: SwipeActionRow(
        mergeSemantics: false,
        startAction: SwipeAction(
          icon: (color) => actionIcon(Icons.archive_outlined, color),
          label: l10n.trackersArchive,
          removesRow: true,
          onTriggered: () => actions.archive(tracker),
        ),
        endAction: _deleteAction(context, actions, tracker),
        child: _rowOf(actions, tracker),
      ),
    );
  }
}

/// The archived trackers, by category, swiped to return or delete.
class ArchivedList extends StatelessWidget {
  /// Creates the list.
  const ArchivedList({super.key, required this.actions});

  /// What the rows do.
  final LibraryActions actions;

  @override
  Widget build(BuildContext context) {
    final controller = actions.controller;
    if (controller.archived.isEmpty) {
      return EmptyState(message: context.l10n.trackersEmptyArchived);
    }
    return ReorderableGroups(
      groups: _groupsOf(context, controller.archivedGroups, (context, group, index) {
        final tracker = group.trackers[index];
        return SwipeActionRow(
          mergeSemantics: false,
          startAction: SwipeAction(
            icon: (color) => actionIcon(Icons.unarchive_outlined, color),
            label: context.l10n.trackersUnarchive,
            removesRow: true,
            onTriggered: () => actions.unarchive(tracker),
          ),
          endAction: _deleteAction(context, actions, tracker),
          child: _rowOf(actions, tracker),
        );
      }),
    );
  }
}

/// What was deleted in the last 30 days, trackers and categories, each with
/// a button that brings it back.
class DeletedList extends StatelessWidget {
  /// Creates the list.
  const DeletedList({super.key, required this.actions});

  /// What the rows do.
  final LibraryActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = actions.controller;
    final trackers = controller.deleted;
    final categories = controller.deletedCategories;
    if (trackers.isEmpty && categories.isEmpty) {
      return EmptyState(message: l10n.trackersEmptyDeleted);
    }

    Widget restoreButton(VoidCallback onPressed) =>
        GhostButton(compact: true, label: l10n.trackersRestore, onPressed: onPressed);
    ReorderItem item(String id, Widget row) => ReorderItem(id: id, child: row, lifted: row);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ReorderableGroups(
          groups: <ReorderGroup>[
            if (trackers.isNotEmpty)
              ReorderGroup(
                id: 'trackers',
                header: l10n.tabTrackers,
                placeholder: '',
                items: <ReorderItem>[
                  for (final tracker in trackers)
                    item(
                      tracker.id,
                      TrackerRow(
                        tracker: tracker,
                        subtitle: l10n.trackersDeletedDaysLeft(controller.daysLeft(tracker)),
                        trailing: restoreButton(() => controller.restore(tracker.id)),
                      ),
                    ),
                ],
              ),
            if (categories.isNotEmpty)
              ReorderGroup(
                id: 'categories',
                header: l10n.trackersCategories,
                placeholder: '',
                items: <ReorderItem>[
                  for (final category in categories)
                    item(
                      category.id,
                      GroupedRow(
                        title: category.name,
                        subtitle: l10n.trackersDeletedDaysLeft(controller.daysLeft(category)),
                        trailing: restoreButton(() => controller.restoreCategory(category.id)),
                      ),
                    ),
                ],
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
          child: Text(l10n.trackersDeletedFooter, style: AppText.meta),
        ),
      ],
    );
  }
}

Widget _rowOf(LibraryActions actions, Tracker tracker) => TrackerRow(
  tracker: tracker,
  onPressed: () => actions.edit(tracker),
  onMore: () => showTrackerMenu(actions, tracker),
);

SwipeAction _deleteAction(BuildContext context, LibraryActions actions, Tracker tracker) =>
    SwipeAction(
      icon: (color) => actionIcon(Icons.delete_outline_rounded, color),
      label: context.l10n.actionDelete,
      removesRow: true,
      onTriggered: () => actions.delete(tracker),
    );

List<ReorderGroup> _groupsOf(
  BuildContext context,
  List<TrackerGroup> groups,
  Widget Function(BuildContext context, TrackerGroup group, int index) row,
) {
  final l10n = context.l10n;
  // One group without a category needs no heading to tell it apart.
  final plain = groups.length == 1 && groups.first.category == null;
  return <ReorderGroup>[
    for (final group in groups)
      ReorderGroup(
        id: group.id,
        header: plain ? null : group.category?.name ?? l10n.trackersNoCategory,
        placeholder: l10n.trackersCategoryEmpty,
        items: <ReorderItem>[
          for (final (i, tracker) in group.trackers.indexed)
            ReorderItem(
              id: tracker.id,
              child: row(context, group, i),
              lifted: TrackerRow(tracker: tracker),
            ),
        ],
      ),
  ];
}
