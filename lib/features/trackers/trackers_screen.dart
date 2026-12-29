import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../shell/shell_metrics.dart';
import 'categories/category_sheets.dart';
import 'library/library_actions.dart';
import 'library/library_controller.dart';
import 'library/library_lists.dart';

/// The Trackers tab: the user's trackers, with create, reorder, archive and delete.
class TrackersScreen extends StatefulWidget {
  /// Creates the screen.
  const TrackersScreen({super.key});

  @override
  State<TrackersScreen> createState() => _TrackersScreenState();
}

class _TrackersScreenState extends State<TrackersScreen> {
  /// The widest the lists grow on a laptop: longer rows are harder to read.
  static const double _maxWidth = 680;

  late final LibraryController _controller = LibraryController(AppScope.of(context));
  late final LibraryActions _actions = LibraryActions(context, _controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = ShellMetrics.scrollPadding(context, MediaQuery.sizeOf(context).width);
    final bars = EdgeInsets.only(
      top: padding.top - ShellMetrics.barGap,
      bottom: padding.bottom - ShellMetrics.barGap,
    );
    return ColoredBox(
      color: AppColors.black,
      child: SingleChildScrollView(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Header(actions: _actions),
                  const SizedBox(height: AppSpacing.sm),
                  _buildFilter(context),
                  const SizedBox(height: AppSpacing.lg),
                  if (_controller.isReady) _buildLists(context, bars),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilter(BuildContext context) => SegmentedControl<LibraryFilter>(
    segments: <Segment<LibraryFilter>>[
      Segment<LibraryFilter>(value: LibraryFilter.active, label: context.l10n.trackersFilterActive),
      Segment<LibraryFilter>(
        value: LibraryFilter.archived,
        label: context.l10n.trackersFilterArchived,
      ),
      Segment<LibraryFilter>(
        value: LibraryFilter.deleted,
        label: context.l10n.trackersFilterDeleted,
      ),
    ],
    selected: _controller.filter,
    onChanged: (filter) => _controller.filter = filter,
  );

  Widget _buildLists(BuildContext context, EdgeInsets bars) {
    final filter = _controller.filter;
    return AnimatedSwitcher(
      duration: MotionPolicy.of(context)
          .duration(AppDurations.medium, reduced: AppDurations.reducedFade),
      // The old list fades out first, then the new one fades in.
      switchInCurve: AppCurves.swapIn,
      switchOutCurve: const Interval(0.7, 1),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: <Widget>[...previous, ?current],
      ),
      child: KeyedSubtree(
        key: ValueKey<LibraryFilter>(filter),
        child: switch (filter) {
          LibraryFilter.active => ActiveList(actions: _actions, scrollInsets: bars),
          LibraryFilter.archived => ArchivedList(actions: _actions),
          LibraryFilter.deleted => DeletedList(actions: _actions),
        },
      ),
    );
  }
}

/// The page title with the two buttons that make things: categories and a
/// new tracker.
class _Header extends StatelessWidget {
  const _Header({required this.actions});

  final LibraryActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: <Widget>[
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              l10n.tabTrackers,
              style: AppText.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        IconCircleButton(
          icon: const Icon(Icons.folder_outlined, size: 18, color: AppColors.ink),
          semanticLabel: l10n.trackersCategories,
          onPressed: () => showCategories(actions),
        ),
        IconCircleButton(
          tone: CircleTone.white,
          icon: const GlyphIcon(Glyph.plus, size: 13, color: AppColors.onWhite),
          semanticLabel: l10n.trackersNew,
          onPressed: actions.create,
        ),
      ],
    );
  }
}
