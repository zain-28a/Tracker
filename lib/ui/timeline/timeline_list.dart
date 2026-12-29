import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import 'engine/timeline_index.dart';
import 'timeline_controller.dart';
import 'timeline_items.dart';
import 'timeline_strings.dart';

/// The timeline as a list of days, for screen readers and for anyone who
/// prefers one.
///
/// It opens at today; earlier days are above. Every item is one sentence and
/// one button that selects it, as a tap on the picture would.
class TimelineList extends StatelessWidget {
  /// Creates the list.
  const TimelineList({
    super.key,
    required this.data,
    required this.strings,
    required this.clock,
    required this.controller,
    this.logicalDay = const LogicalDay(),
    this.insets = EdgeInsets.zero,
    this.onSelect,
  });

  /// What to list.
  final TimelineData data;

  /// Every word on it.
  final TimelineStrings strings;

  /// Tells the present.
  final Clock clock;

  /// Holds the selection.
  final TimelineController controller;

  /// The rule for day boundaries.
  final LogicalDay logicalDay;

  /// What floating bars cover.
  final EdgeInsets insets;

  /// An item was chosen.
  final ValueChanged<String?>? onSelect;

  static const Key _center = ValueKey('timeline-today');

  @override
  Widget build(BuildContext context) {
    final days = _days();
    if (days.isEmpty) {
      return Center(child: Text(strings.emptyList, style: AppText.body));
    }
    final today = logicalDay.today(clock);
    final before = [
      for (final day in days)
        if (day.date.isBefore(today)) day,
    ].reversed.toList();
    final after = [
      for (final day in days)
        if (!day.date.isBefore(today)) day,
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: strings.viewLabel,
      child: ReadingDirection(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => LayoutBuilder(
            builder: (context, constraints) => CustomScrollView(
              center: _center,
              // Today starts below the bar, not under it.
              anchor: (insets.top / constraints.maxHeight).clamp(0.0, 1.0),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.only(top: insets.top),
                  sliver: SliverList.builder(
                    itemCount: before.length,
                    itemBuilder: (context, i) => _buildDay(before[i]),
                  ),
                ),
                SliverPadding(
                  key: _center,
                  padding: EdgeInsets.only(bottom: insets.bottom),
                  sliver: SliverList.builder(
                    itemCount: after.length,
                    itemBuilder: (context, i) => _buildDay(after[i]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDay(_Day day) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            strings.dayHeading(DateTime(day.date.year, day.date.month, day.date.day)),
            style: AppText.heading,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final item in day.items)
          Pressable(
            key: ValueKey(item.id),
            onPressed: () {
              controller.select(item.id);
              onSelect?.call(item.id);
            },
            selected: item.id == controller.selectedId,
            semanticLabel: item.summary,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: item.color, shape: BoxShape.circle),
                  ),
                  Expanded(child: Text(item.summary, style: AppText.body)),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  /// Everything by logical day, in time order. Overdue tasks are listed
  /// today, where they are waiting.
  List<_Day> _days() {
    final now = msOf(clock.now());
    final index = TimelineIndex(data, now, logicalDay);
    final items = <(double, _Item)>[
      for (final span in index.spans)
        (msOf(span.start), _Item(span.id, strings.spanSummary(span), span.color)),
      for (final point in index.points.values)
        (
          index.overdue.contains(point.id) ? now : index.anchors[point.id]!,
          _Item(
            point.id,
            strings.pointSummary(point, isOverdue: index.overdue.contains(point.id)),
            point.color ?? AppColors.ink,
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final days = <_Day>[];
    for (final (ms, item) in items) {
      final date = logicalDay.dateOf(DateTime.fromMillisecondsSinceEpoch(ms.floor()));
      if (days.isEmpty || days.last.date != date) days.add(_Day(date));
      days.last.items.add(item);
    }
    return days;
  }
}

class _Day {
  _Day(this.date);
  final LogicalDate date;
  final List<_Item> items = [];
}

class _Item {
  const _Item(this.id, this.summary, this.color);
  final String id;
  final String summary;
  final Color color;
}
