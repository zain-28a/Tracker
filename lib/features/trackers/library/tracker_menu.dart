import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../domain/models/tracker.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../categories/category_sheets.dart';
import 'library_actions.dart';
import 'tracker_row.dart';

/// Opens the actions of [tracker]. Everything a swipe does is here too.
Future<void> showTrackerMenu(LibraryActions actions, Tracker tracker) => showAppSheet<void>(
  actions.context,
  title: tracker.name,
  barrierLabel: actions.context.l10n.actionClose,
  builder: (context) => _TrackerMenu(actions: actions, tracker: tracker),
);

class _TrackerMenu extends StatelessWidget {
  const _TrackerMenu({required this.actions, required this.tracker});

  final LibraryActions actions;
  final Tracker tracker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final category = actions.controller.categories
        .where((c) => c.id == tracker.categoryId)
        .firstOrNull;

    void closeAnd(FutureOr<void> Function(Tracker tracker) action) {
      AppSheetController.of(context).close();
      unawaited(Future<void>.sync(() => action(tracker)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GroupedList(
          children: <Widget>[
            GroupedRow(
              leading: actionIcon(Icons.edit_outlined),
              title: l10n.actionEdit,
              onPressed: () => closeAnd(actions.edit),
            ),
            GroupedRow(
              leading: actionIcon(Icons.insights_rounded),
              title: l10n.trackersStatistics,
              onPressed: () => closeAnd(actions.showStatistics),
            ),
            GroupedRow(
              leading: actionIcon(Icons.folder_outlined),
              title: l10n.trackersCategory,
              trailing: Text(
                category?.name ?? l10n.trackersNoCategory,
                style: const TextStyle(color: AppColors.muted),
              ),
              showChevron: true,
              onPressed: () => showCategoryPicker(actions, tracker),
            ),
            GroupedRow(
              leading: actionIcon(Icons.copy_rounded),
              title: l10n.trackersDuplicate,
              onPressed: () => closeAnd(actions.duplicate),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GroupedList(
          children: <Widget>[
            if (tracker.isArchived)
              GroupedRow(
                leading: actionIcon(Icons.unarchive_outlined),
                title: l10n.trackersUnarchive,
                onPressed: () => closeAnd(actions.unarchive),
              )
            else
              GroupedRow(
                leading: actionIcon(Icons.archive_outlined),
                title: l10n.trackersArchive,
                onPressed: () => closeAnd(actions.archive),
              ),
            GroupedRow(
              leading: actionIcon(Icons.delete_outline_rounded),
              title: l10n.actionDelete,
              onPressed: () => closeAnd(actions.delete),
            ),
          ],
        ),
      ],
    );
  }
}
