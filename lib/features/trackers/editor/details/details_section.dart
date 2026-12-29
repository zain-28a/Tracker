import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../app/app_scope.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../editor_controller.dart';
import '../widgets/editor_section.dart';
import 'category_sheet.dart';

/// The settings most trackers leave alone: entries per day, category, and the
/// line of the day.
class DetailsSection extends StatefulWidget {
  /// Creates the section.
  const DetailsSection({super.key, required this.controller});

  /// The editor's state.
  final EditorController controller;

  @override
  State<DetailsSection> createState() => _DetailsSectionState();
}

class _DetailsSectionState extends State<DetailsSection> {
  final ValueNotifier<List<Category>> _categories = ValueNotifier<List<Category>>(
    const <Category>[],
  );
  StreamSubscription<List<Category>>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = AppScope.of(context).repositories.categories
        .watchAll()
        .listen((all) => _categories.value = all);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _categories.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = widget.controller;
    final tracker = controller.tracker;
    return EditorSection(
      title: l10n.editorDetailsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.tilePadding,
              AppSpacing.md,
              AppSpacing.tilePadding,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(l10n.editorEntryMode, style: AppText.rowTitle),
                const SizedBox(height: AppSpacing.xs),
                SegmentedControl<EntryMode>(
                  segments: <Segment<EntryMode>>[
                    Segment<EntryMode>(value: EntryMode.once, label: l10n.editorEntryOnce),
                    Segment<EntryMode>(value: EntryMode.many, label: l10n.editorEntryMany),
                  ],
                  selected: tracker.entryMode,
                  onChanged: (mode) => controller.edit((t) => t.copyWith(entryMode: mode)),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  tracker.entryMode == EntryMode.once
                      ? l10n.editorEntryOnceHint
                      : l10n.editorEntryManyHint,
                  style: AppText.meta,
                ),
              ],
            ),
          ),
          ValueListenableBuilder<List<Category>>(
            valueListenable: _categories,
            builder: (context, categories, _) => GroupPosition(
              isFirst: false,
              child: GroupedRow(
                title: l10n.editorCategory,
                value:
                    categories.where((c) => c.id == tracker.categoryId).firstOrNull?.name ??
                    l10n.editorCategoryNone,
                showChevron: true,
                onPressed: () => showCategorySheet(context, controller, _categories),
              ),
            ),
          ),
          GroupPosition(
            isFirst: false,
            child: GroupedRow(
              title: l10n.editorTimeline,
              subtitle: l10n.editorTimelineHint,
              trailing: AppToggle(
                value: tracker.showOnTimeline,
                semanticLabel: l10n.editorTimeline,
                onChanged: (on) => controller.edit((t) => t.copyWith(showOnTimeline: on)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
