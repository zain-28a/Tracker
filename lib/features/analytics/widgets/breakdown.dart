import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../ui/controls/controls.dart';
import '../logic/analytics_report.dart';
import '../logic/analytics_text.dart';
import 'expandable.dart';

/// The categories with their adherence, each opening in place to its
/// trackers. A user without categories gets the trackers directly.
class Breakdown extends StatefulWidget {
  /// Creates the list.
  const Breakdown({super.key, required this.categories, required this.onTracker});

  /// The categories, in order.
  final List<CategorySlice> categories;

  /// Opens a tracker's own page.
  final ValueChanged<String> onTracker;

  @override
  State<Breakdown> createState() => _BreakdownState();
}

class _BreakdownState extends State<Breakdown> {
  /// The open categories; the trackers without one are under `null`.
  final Set<String?> _open = <String?>{};

  void _toggle(String? id) => setState(() => _open.remove(id) || _open.add(id));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final categories = widget.categories;
    if (categories.every((c) => c.category == null)) {
      return GroupedList(
        header: l10n.analyticsBreakdownTrackers,
        children: <Widget>[
          for (final slice in categories.expand((c) => c.trackers))
            _TrackerRow(
              key: ValueKey<String>(slice.tracker.id),
              slice: slice,
              onPressed: () => widget.onTracker(slice.tracker.id),
            ),
        ],
      );
    }
    return GroupedList(
      header: l10n.analyticsBreakdown,
      children: <Widget>[
        for (final group in categories)
          Expandable(
            key: ValueKey<String?>(group.category?.id),
            open: _open.contains(group.category?.id),
            header: (context, openness) => _CategoryRow(
              group: group,
              open: _open.contains(group.category?.id),
              openness: openness,
              onPressed: () => _toggle(group.category?.id),
            ),
            child: GroupPosition(
              isFirst: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final slice in group.trackers)
                    _TrackerRow(
                      key: ValueKey<String>(slice.tracker.id),
                      slice: slice,
                      indented: true,
                      onPressed: () => widget.onTracker(slice.tracker.id),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The width that lines up the names of categories and their trackers.
const double _leadingWidth = 22;

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.group,
    required this.open,
    required this.openness,
    required this.onPressed,
  });

  final CategorySlice group;
  final bool open;
  final Animation<double> openness;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = AnalyticsText.of(context);
    final adherence = group.adherence;
    return Semantics(
      expanded: open,
      hint: open ? l10n.analyticsCollapseHint : l10n.analyticsExpandHint,
      child: GroupedRow(
        leading: _Dots(
          colors: <int>{for (final t in group.trackers) t.tracker.color}.take(3).toList(),
        ),
        title: group.category?.name ?? l10n.analyticsNoCategory,
        subtitle: text.names(group.trackers.map((t) => t.tracker.name)),
        value: adherence == null
            ? null
            : AppFormat.ltr(l10n.analyticsPercentValue(AppFormat.percent(adherence))),
        trailing: SizedBox(
          width: 14,
          height: 44,
          child: RotationTransition(
            turns: openness.drive(Tween<double>(begin: 0, end: 0.25 * dirSign(context))),
            child: const Center(
              child: GlyphIcon(Glyph.chevron, size: 14, color: AppColors.faint, stroke: 1.8),
            ),
          ),
        ),
        onPressed: onPressed,
      ),
    );
  }
}

class _TrackerRow extends StatelessWidget {
  const _TrackerRow({
    super.key,
    required this.slice,
    required this.onPressed,
    this.indented = false,
  });

  final TrackerSlice slice;
  final VoidCallback onPressed;
  final bool indented;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tracker = slice.tracker;
    final adherence = slice.adherence;
    final color = Color(tracker.color);
    final dot = ColorDot(color: color);
    final hasGoal = tracker.currentConfig(dayStartHour: 0).hasGoal;
    final detail = adherence != null
        ? l10n.analyticsTrackerDays(slice.metDays, slice.scheduledDays)
        : hasGoal
        ? l10n.analyticsNoScheduledDays
        : l10n.analyticsNoGoal(slice.entryCount);
    return GroupedRow(
      leading: indented
          ? SizedBox(
              width: _leadingWidth,
              child: Align(alignment: AlignmentDirectional.centerEnd, child: dot),
            )
          : dot,
      title: tracker.name,
      subtitle: tracker.isArchived
          ? '${l10n.analyticsArchived}${l10n.analyticsListSeparator}$detail'
          : detail,
      value: adherence == null
          ? null
          : AppFormat.ltr(l10n.analyticsPercentValue(AppFormat.percent(adherence))),
      progress: adherence == null ? null : RowProgress(value: adherence, color: color),
      showChevron: true,
      onPressed: onPressed,
    );
  }
}

/// Up to three tracker colours, overlapping: the category has no colour of
/// its own.
class _Dots extends StatelessWidget {
  const _Dots({required this.colors});

  final List<int> colors;

  static const double _size = 10;
  static const double _step = 6;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: math.max(_leadingWidth, _size + _step * (colors.length - 1)),
    height: _size,
    child: Stack(
      children: <Widget>[
        for (final (i, color) in colors.indexed.toList().reversed)
          PositionedDirectional(
            start: _step * i,
            child: ColorDot(color: Color(color)),
          ),
      ],
    ),
  );
}
