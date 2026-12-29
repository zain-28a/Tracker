import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../editor_controller.dart';
import '../editor_text.dart';
import '../widgets/editor_section.dart';
import '../widgets/reveal.dart';
import 'start_day_sheet.dart';
import 'weekday_row.dart';

/// On which days the goal is due. Without a goal no day is scored, so there
/// is nothing to schedule and the section says so.
class ScheduleSection extends StatelessWidget {
  /// Creates the section. Shown once there is a field.
  const ScheduleSection({super.key, required this.controller});

  /// The editor's state.
  final EditorController controller;

  static const int _maxInterval = 90;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = controller.draft;
    final issues = controller.shownIssues;
    final scored = draft.isScored;
    return EditorSection(
      title: l10n.editorScheduleTitle,
      error: (issues?.weekdaysMissing ?? false) ? l10n.editorScheduleNoDays : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Reveal(child: scored ? _choices(context) : null),
          Reveal(
            child: scored
                ? null
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.tilePadding),
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(l10n.editorScheduleNeedsGoal, style: AppText.body),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _choices(BuildContext context) {
    final l10n = context.l10n;
    final schedule = controller.draft.schedule;
    final labels = <ScheduleType, String>{
      ScheduleType.daily: l10n.editorScheduleDaily,
      ScheduleType.weekdays: l10n.editorScheduleWeekdays,
      ScheduleType.timesPerWeek: l10n.editorScheduleWeekly,
      ScheduleType.everyNDays: l10n.editorScheduleInterval,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tilePadding,
            AppSpacing.sm,
            AppSpacing.tilePadding,
            0,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            children: <Widget>[
              for (final MapEntry(key: type, value: label) in labels.entries)
                AppChip(
                  key: ValueKey<ScheduleType>(type),
                  label: label,
                  selected: schedule.type == type,
                  onPressed: () => controller.editSchedule((s) => s.copyWith(type: type)),
                ),
            ],
          ),
        ),
        Reveal(
          child: schedule.type != ScheduleType.weekdays
              ? null
              : Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.xs,
                    AppSpacing.sm,
                    0,
                  ),
                  child: WeekdayRow(
                    selected: schedule.weekdays,
                    onChanged: (days) => controller.editSchedule((s) => s.copyWith(weekdays: days)),
                  ),
                ),
        ),
        Reveal(child: schedule.type != ScheduleType.timesPerWeek ? null : _timesRow(context)),
        Reveal(child: schedule.type != ScheduleType.everyNDays ? null : _intervalRows(context)),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tilePadding,
            AppSpacing.xs,
            AppSpacing.tilePadding,
            AppSpacing.tilePadding,
          ),
          child: PreviewText(EditorText.of(context).schedule(controller.draft, controller.today)),
        ),
      ],
    );
  }

  Widget _timesRow(BuildContext context) {
    final l10n = context.l10n;
    return GroupedRow(
      title: l10n.editorScheduleTimesLabel,
      trailing: ValueStepper(
        value: controller.draft.schedule.times,
        min: 1,
        max: 7,
        semanticLabel: l10n.editorScheduleTimesLabel,
        decreaseLabel: l10n.editorDecrease,
        increaseLabel: l10n.editorIncrease,
        valueWidth: 96,
        format: (n) => l10n.editorScheduleTimes(n.toInt()),
        onChanged: (n) => controller.editSchedule((s) => s.copyWith(times: n.toInt())),
      ),
    );
  }

  Widget _intervalRows(BuildContext context) {
    final l10n = context.l10n;
    final text = EditorText.of(context);
    final schedule = controller.draft.schedule;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GroupedRow(
          title: l10n.editorScheduleGap,
          trailing: ValueStepper(
            value: schedule.interval,
            // Every single day is the first choice; 1 stays only if stored.
            min: math.min(2, schedule.interval),
            max: math.max(_maxInterval, schedule.interval),
            semanticLabel: l10n.editorScheduleGap,
            decreaseLabel: l10n.editorDecrease,
            increaseLabel: l10n.editorIncrease,
            valueWidth: 96,
            format: (n) => l10n.editorScheduleDays(n.toInt()),
            onChanged: (n) => controller.editSchedule((s) => s.copyWith(interval: n.toInt())),
          ),
        ),
        GroupPosition(
          isFirst: false,
          child: GroupedRow(
            title: l10n.editorScheduleStart,
            value: schedule.anchor == controller.today
                ? l10n.editorScheduleToday(text.date(schedule.anchor))
                : text.dayAndDate(schedule.anchor),
            showChevron: true,
            onPressed: () => showStartDaySheet(
              context,
              value: schedule.anchor,
              today: controller.today,
              onChanged: (day) => controller.editSchedule((s) => s.copyWith(anchor: day)),
            ),
          ),
        ),
      ],
    );
  }
}
