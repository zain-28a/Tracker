import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../domain/tasks/task_date.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/timeline/timeline.dart';
import '../../planning/date_sheet.dart';
import '../../trackers/library/tracker_row.dart' show actionIcon;

/// How much time the thread shows, and the way to a date. It follows a pinch.
class LevelBar extends StatelessWidget {
  /// Creates the bar for [controller].
  const LevelBar({super.key, required this.controller});

  /// The thread.
  final TimelineController controller;

  Future<void> _jump(BuildContext context) async {
    final app = AppScope.of(context);
    final rule = app.logicalDay;
    UndoToastHost.maybeOf(context)?.dismiss();
    final range = controller.visibleRange;
    final middle = range == null
        ? app.clock.now()
        : range.$1.add(Duration(microseconds: range.$2.difference(range.$1).inMicroseconds ~/ 2));
    final choice = await showDateSheet(
      context,
      title: context.l10n.timelineGoTo,
      value: TaskDate(rule.dateOf(middle)),
      allowsTime: false,
      allowsNone: false,
    );
    final day = choice?.date?.date;
    if (day == null) return;
    // From far away a day is a hair: come close enough to see it.
    final isFar = switch (controller.level) {
      TimelineLevel.month || TimelineLevel.year => true,
      _ => false,
    };
    controller.goTo(
      rule.startOf(day).add(const Duration(hours: 12)),
      level: isFar ? TimelineLevel.week : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Row(
        children: <Widget>[
          Expanded(
            child: SegmentedControl<TimelineLevel>(
              segments: <Segment<TimelineLevel>>[
                Segment(value: TimelineLevel.day, label: l10n.timelineDay),
                Segment(value: TimelineLevel.week, label: l10n.timelineWeek),
                Segment(value: TimelineLevel.month, label: l10n.timelineMonth),
                Segment(value: TimelineLevel.year, label: l10n.timelineYear),
              ],
              selected: switch (controller.level) {
                null || TimelineLevel.hours => TimelineLevel.day,
                final level => level,
              },
              onChanged: controller.goToLevel,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconCircleButton(
            icon: actionIcon(Icons.event_outlined),
            diameter: 40,
            semanticLabel: l10n.timelineGoTo,
            onPressed: () => unawaited(_jump(context)),
          ),
        ],
      ),
    );
  }
}
