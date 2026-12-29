import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/tracker.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../library/library_actions.dart';
import '../library/reorderable_groups.dart';
import '../library/tracker_row.dart';
import 'category_form.dart';

/// Opens the list of categories: tap to edit, hold and drag to reorder,
/// swipe to delete, and a button to create one.
Future<void> showCategories(LibraryActions actions) => showAppSheet<void>(
  actions.context,
  title: actions.context.l10n.trackersCategories,
  barrierLabel: actions.context.l10n.actionClose,
  builder: (context) => _CategoryList(actions),
  footer: (context) => PrimaryButton(
    label: context.l10n.trackersCategoryNew,
    icon: const GlyphIcon(Glyph.plus, size: 14, color: AppColors.onWhite),
    onPressed: () => showCategoryForm(actions, onDone: (_) => showCategories(actions)),
  ),
);

/// Asks which category [tracker] belongs to, and moves it there.
Future<void> showCategoryPicker(LibraryActions actions, Tracker tracker) => showAppSheet<void>(
  actions.context,
  title: actions.context.l10n.trackersCategory,
  barrierLabel: actions.context.l10n.actionClose,
  builder: (context) => _CategoryPicker(actions, tracker),
  footer: (context) => GhostButton(
    label: context.l10n.trackersCategoryNew,
    icon: const GlyphIcon(Glyph.plus, size: 14),
    onPressed: () => showCategoryForm(
      actions,
      onDone: (category) {
        final setting = category == null
            ? null
            : actions.controller.setCategory(tracker.id, category.id);
        if (setting != null) unawaited(setting);
        // The sheet is still open on the form: this closes it.
        Navigator.of(actions.context, rootNavigator: true).pop();
      },
    ),
  ),
);

class _CategoryList extends StatelessWidget {
  const _CategoryList(this.actions);

  final LibraryActions actions;

  static const String _group = 'categories';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: actions.controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final controller = actions.controller;
      final categories = controller.categories;
      if (categories.isEmpty) return EmptyState(message: l10n.trackersCategoriesEmpty);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ReorderableGroups(
            groups: <ReorderGroup>[
              ReorderGroup(
                id: _group,
                placeholder: l10n.trackersCategoriesEmpty,
                items: <ReorderItem>[
                  for (final (i, category) in categories.indexed)
                    _item(context, category, i, categories.length),
                ],
              ),
            ],
            onMove: (id, _, beforeId) => unawaited(controller.moveCategory(id, beforeId: beforeId)),
          ),
          if (categories.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
              child: Transform.translate(
                // The groups leave the space between two tiles below them.
                offset: const Offset(0, -AppSpacing.md),
                child: Text(l10n.trackersCategoriesHint, style: AppText.meta),
              ),
            ),
        ],
      );
    },
  );

  ReorderItem _item(BuildContext context, Category category, int index, int count) {
    final l10n = context.l10n;
    final controller = actions.controller;
    final amount = Text(l10n.trackersCount(controller.countIn(category.id)), style: AppText.meta);
    Widget row({VoidCallback? onPressed}) => GroupedRow(
      title: category.name,
      trailing: SizedBox(
        height: AppSizes.minTouch,
        child: Center(widthFactor: 1, child: amount),
      ),
      showChevron: true,
      onPressed: onPressed,
    );
    return ReorderItem(
      id: category.id,
      lifted: row(),
      child: MoveSemantics(
        onMoveUp: index == 0 ? null : () => controller.moveCategoryBy(category.id, -1),
        onMoveDown: index == count - 1 ? null : () => controller.moveCategoryBy(category.id, 1),
        child: SwipeActionRow(
          endAction: SwipeAction(
            icon: (color) => actionIcon(Icons.delete_outline_rounded, color),
            label: l10n.actionDelete,
            removesRow: true,
            onTriggered: () => actions.deleteCategory(category),
          ),
          child: row(
            onPressed: () => showCategoryForm(
              actions,
              category: category,
              onDone: (_) => showCategories(actions),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker(this.actions, this.tracker);

  final LibraryActions actions;
  final Tracker tracker;

  @override
  Widget build(BuildContext context) {
    final categories = actions.controller.categories;
    final current = categories.where((c) => c.id == tracker.categoryId).firstOrNull;

    Widget choice(Category? category) {
      final chosen = category?.id == current?.id;
      return Semantics(
        inMutuallyExclusiveGroup: true,
        selected: chosen,
        child: GroupedRow(
          title: category?.name ?? context.l10n.trackersNoCategory,
          trailing: SizedBox.square(
            dimension: AppSizes.minTouch,
            child: chosen
                ? const Center(child: GlyphIcon(Glyph.check, size: 16, stroke: 2.2))
                : null,
          ),
          onPressed: () {
            AppSheetController.of(context).close();
            unawaited(actions.controller.setCategory(tracker.id, category?.id));
          },
        ),
      );
    }

    return GroupedList(
      children: <Widget>[for (final category in categories) choice(category), choice(null)],
    );
  }
}
