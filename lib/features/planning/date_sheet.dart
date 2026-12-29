import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../domain/tasks/task_date.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../trackers/editor/widgets/reveal.dart';
import 'month_calendar.dart';
import 'planning_text.dart';
import 'wheels.dart';

/// What the user chose in [showDateSheet]: a date, or none.
@immutable
class DateChoice {
  /// Bundles the choice.
  const DateChoice(this.date);

  /// The date, or `null` for "No date".
  final TaskDate? date;
}

/// Asks for a day, with a time on it when [allowsTime] is set. Completes with
/// `null` when the sheet is closed without an answer.
///
/// The day is a logical one: a time before the day's start hour is that
/// night, and the sheet says so. With [calendarDays] the day is the one on
/// the calendar, as appointments use it. [first] is the earliest day offered.
Future<DateChoice?> showDateSheet(
  BuildContext context, {
  required String title,
  required TaskDate? value,
  bool allowsTime = true,
  bool allowsNone = true,
  bool calendarDays = false,
  LogicalDate? first,
}) {
  final choice = ValueNotifier<TaskDate?>(value);
  return showAppSheet<DateChoice>(
    context,
    title: title,
    barrierLabel: context.l10n.actionClose,
    builder: (_) => _DateBody(
      choice: choice,
      allowsTime: allowsTime,
      allowsNone: allowsNone,
      calendarDays: calendarDays,
      first: first,
    ),
    footer: (context) => PrimaryButton(
      label: context.l10n.actionDone,
      onPressed: () => AppSheetController.of(context).close(DateChoice(choice.value)),
    ),
  );
}

class _DateBody extends StatefulWidget {
  const _DateBody({
    required this.choice,
    required this.allowsTime,
    required this.allowsNone,
    required this.calendarDays,
    required this.first,
  });

  final ValueNotifier<TaskDate?> choice;
  final bool allowsTime;
  final bool allowsNone;
  final bool calendarDays;
  final LogicalDate? first;

  @override
  State<_DateBody> createState() => _DateBodyState();
}

class _DateBodyState extends State<_DateBody> {
  TaskDate? get _value => widget.choice.value;

  void _set(TaskDate? value) => setState(() => widget.choice.value = value);

  void _setDay(LogicalDate day) => _set(TaskDate(day, minutes: _value?.minutes));

  /// The next full hour, a likely start.
  int _nextHour() => (AppScope.of(context).clock.now().toLocal().hour + 1) % 24 * 60;

  @override
  void dispose() {
    widget.choice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final today = text.today;
    final value = _value;
    final minutes = value?.minutes;
    final nextWeek = today.addDays(7 - (today.weekday - kWeekStart) % 7);
    final atNight = !widget.calendarDays && minutes != null && minutes < text.rule.startHour * 60;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sm,
          children: <Widget>[
            for (final (label, day) in <(String, LogicalDate)>[
              (l10n.planningToday, today),
              (l10n.planningTomorrow, today.next),
              if (nextWeek != today.next) (l10n.planningNextWeek, nextWeek),
            ])
              if (!(widget.first?.isAfter(day) ?? false))
                AppChip(label: label, selected: value?.date == day, onPressed: () => _setDay(day)),
            if (widget.allowsNone)
              AppChip(
                label: l10n.planningNoDate,
                selected: value == null,
                onPressed: () => _set(null),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        MonthCalendar(value: value?.date, first: widget.first, onChanged: _setDay),
        if (widget.allowsTime) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          GroupedList(
            children: <Widget>[
              GroupedRow(
                title: l10n.planningTime,
                value: minutes == null ? null : text.time(minutes),
                trailing: AppToggle(
                  value: minutes != null,
                  semanticLabel: minutes == null ? l10n.planningAddTime : l10n.planningRemoveTime,
                  onChanged: (on) =>
                      _set(TaskDate(value?.date ?? today, minutes: on ? _nextHour() : null)),
                ),
              ),
            ],
          ),
          Reveal(
            child: minutes == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: TimeWheels(
                      minutes: minutes,
                      onChanged: (minutes) => _set(TaskDate(_value!.date, minutes: minutes)),
                    ),
                  ),
          ),
          Reveal(
            child: !atNight
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      l10n.planningNightNote(
                        text.fullDay(value!.date),
                        text.fullDay(value.date.next),
                      ),
                      style: AppText.caption,
                    ),
                  ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
