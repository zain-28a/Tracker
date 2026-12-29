import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../domain/recurrence/recurrence.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../trackers/editor/schedule/weekday_row.dart';
import '../trackers/editor/widgets/reveal.dart';
import 'month_calendar.dart';
import 'planning_text.dart';

/// What the user chose in [showRecurrenceSheet]: a rule, or none.
@immutable
class RecurrenceChoice {
  /// Bundles the choice.
  const RecurrenceChoice(this.recurrence);

  /// The rule, or `null` for "Never".
  final Recurrence? recurrence;
}

/// Asks how something that begins on [start] repeats. Completes with `null`
/// when the sheet is closed without an answer. A weekly rule always names its
/// weekdays, so moving the start later does not change them silently.
Future<RecurrenceChoice?> showRecurrenceSheet(
  BuildContext context, {
  required Recurrence? value,
  required LogicalDate start,
}) {
  final choice = ValueNotifier<Recurrence?>(value);
  return showAppSheet<RecurrenceChoice>(
    context,
    title: context.l10n.planningRepeat,
    barrierLabel: context.l10n.actionClose,
    builder: (_) => _RecurrenceBody(choice: choice, start: start),
    footer: (context) => PrimaryButton(
      label: context.l10n.actionDone,
      onPressed: () => AppSheetController.of(context).close(RecurrenceChoice(choice.value)),
    ),
  );
}

enum _End { never, onDate, afterCount }

class _RecurrenceBody extends StatefulWidget {
  const _RecurrenceBody({required this.choice, required this.start});

  final ValueNotifier<Recurrence?> choice;
  final LogicalDate start;

  @override
  State<_RecurrenceBody> createState() => _RecurrenceBodyState();
}

class _RecurrenceBodyState extends State<_RecurrenceBody> {
  static const int _defaultCount = 10;

  Recurrence? get _rule => widget.choice.value;

  void _set(Recurrence? rule) => setState(() => widget.choice.value = rule);

  void _setUnit(RecurrenceUnit? unit) {
    if (unit == null) return _set(null);
    final old = _rule;
    _set(
      Recurrence(
        unit: unit,
        weekdays: unit == RecurrenceUnit.week ? <int>{widget.start.weekday} : const <int>{},
        until: old?.until,
        count: old?.count,
      ),
    );
  }

  _End get _end => _rule?.until != null
      ? _End.onDate
      : _rule?.count != null
      ? _End.afterCount
      : _End.never;

  void _setEnd(_End end) => _set(
    _rule!.copyWith(
      until: end == _End.onDate ? widget.start.addDays(30) : null,
      count: end == _End.afterCount ? _defaultCount : null,
    ),
  );

  @override
  void dispose() {
    widget.choice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rule = _rule;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SegmentedControl<RecurrenceUnit?>(
          segments: <Segment<RecurrenceUnit?>>[
            Segment<RecurrenceUnit?>(value: null, label: l10n.planningUnitNone),
            Segment<RecurrenceUnit?>(value: RecurrenceUnit.day, label: l10n.planningUnitDay),
            Segment<RecurrenceUnit?>(value: RecurrenceUnit.week, label: l10n.planningUnitWeek),
            Segment<RecurrenceUnit?>(value: RecurrenceUnit.month, label: l10n.planningUnitMonth),
            Segment<RecurrenceUnit?>(value: RecurrenceUnit.year, label: l10n.planningUnitYear),
          ],
          selected: rule?.unit,
          onChanged: _setUnit,
        ),
        Reveal(child: rule == null ? null : _details(context, rule)),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _details(BuildContext context, Recurrence rule) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: Text(PlanningText.of(context).recurrence(rule), style: AppText.body),
        ),
        const SizedBox(height: AppSpacing.md),
        _StepperRow(
          label: l10n.planningInterval,
          stepper: ValueStepper(
            value: rule.interval,
            min: 1,
            max: 99,
            valueWidth: 40,
            semanticLabel: l10n.planningInterval,
            decreaseLabel: l10n.planningIntervalLess,
            increaseLabel: l10n.planningIntervalMore,
            onChanged: (value) => _set(rule.copyWith(interval: value.toInt())),
          ),
        ),
        Reveal(
          child: rule.unit != RecurrenceUnit.week
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: WeekdayRow(
                    selected: rule.weekdays.isEmpty ? <int>{widget.start.weekday} : rule.weekdays,
                    // A weekly rule keeps at least one day.
                    onChanged: (days) => days.isEmpty ? null : _set(rule.copyWith(weekdays: days)),
                  ),
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.planningEnds, style: AppText.caption),
        SegmentedControl<_End>(
          segments: <Segment<_End>>[
            Segment<_End>(value: _End.never, label: l10n.planningEndsNever),
            Segment<_End>(value: _End.onDate, label: l10n.planningEndsOn),
            Segment<_End>(value: _End.afterCount, label: l10n.planningEndsAfter),
          ],
          selected: _end,
          onChanged: _setEnd,
        ),
        Reveal(
          child: switch (_end) {
            _End.never => null,
            _End.onDate => Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: MonthCalendar(
                value: rule.until,
                first: widget.start,
                onChanged: (day) => _set(rule.copyWith(until: day)),
              ),
            ),
            _End.afterCount => _StepperRow(
              label: l10n.planningCount,
              stepper: ValueStepper(
                value: rule.count!,
                min: 1,
                max: 999,
                valueWidth: 48,
                semanticLabel: l10n.planningCount,
                decreaseLabel: l10n.planningCountLess,
                increaseLabel: l10n.planningCountMore,
                onChanged: (value) => _set(rule.copyWith(count: value.toInt())),
              ),
            ),
          },
        ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({required this.label, required this.stepper});

  final String label;
  final Widget stepper;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(child: Text(label, style: AppText.rowTitle)),
      stepper,
    ],
  );
}
