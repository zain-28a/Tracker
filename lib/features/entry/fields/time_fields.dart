import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/controls/controls.dart';
import '../entry_form.dart';
import '../entry_inputs.dart';
import '../entry_text.dart';
import '../entry_total.dart';
import '../time_range_draft.dart';
import 'choice_target.dart';

/// The wheels for one time of day.
class _TimeWheels extends StatelessWidget {
  const _TimeWheels({required this.minutes, required this.onChanged});

  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TimeOfDayInput(
      value: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      onChanged: (time) => onChanged(time.hour * 60 + time.minute),
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
      am: l10n.timeAm,
      pm: l10n.timePm,
      hourLabel: l10n.entryHours,
      minuteLabel: l10n.entryMinutes,
      periodLabel: l10n.entryPeriod,
    );
  }
}

/// A time of day on wheels.
class TimeOfDayField extends StatelessWidget {
  /// Edits [field] of [form].
  const TimeOfDayField({super.key, required this.form, required this.field});

  /// The sheet's state.
  final EntryForm form;

  /// A time-of-day field.
  final FieldDefinition field;

  @override
  Widget build(BuildContext context) => _TimeWheels(
    minutes: switch (form.inputs.valueOf(field)) {
      TimeOfDayValue(:final minutes) => minutes,
      _ => 0,
    },
    onChanged: (minutes) => form.inputs.setValue(field, TimeOfDayValue(minutes)),
  );
}

/// A start and an end, with the length between them shown live.
///
/// Where there is room both sets of wheels stand side by side. On a narrow
/// screen two targets hold the start and the end, and the wheels turn
/// whichever is lit, at full size.
class TimeRangeField extends StatefulWidget {
  /// Edits [field] of [form].
  const TimeRangeField({super.key, required this.form, required this.field});

  /// The sheet's state.
  final EntryForm form;

  /// A time range field.
  final FieldDefinition field;

  @override
  State<TimeRangeField> createState() => _TimeRangeFieldState();
}

class _TimeRangeFieldState extends State<TimeRangeField> {
  bool _onEnd = false;

  /// What one set of wheels needs to stand at full size.
  static double _wheelsWidth(BuildContext context) =>
      MediaQuery.alwaysUse24HourFormatOf(context) ? 142 : 202;

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    final draft = form.inputs.rangeOf(widget.field);
    if (draft == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final value = form.inputs.valueOf(widget.field)! as TimeRangeValue;
    final problem = form.inputs.problemOf(widget.field);

    void set({int? start, int? end}) => form.inputs.setRange(
      widget.field,
      // Read again: both wheels may turn before the next build.
      (form.inputs.rangeOf(widget.field) ?? draft).copyWith(startMinutes: start, endMinutes: end),
    );
    final start = _TimeWheels(
      minutes: draft.startMinutes,
      onChanged: (m) => set(start: m),
    );
    final end = _TimeWheels(
      minutes: draft.endMinutes,
      onChanged: (m) => set(end: m),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Length(duration: value.duration, problem: problem),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final fits = constraints.maxWidth >= _wheelsWidth(context) * 2 + AppSpacing.tileGap;
            return GeometryLtr(
              child: fits
                  ? Row(
                      children: <Widget>[
                        Expanded(
                          child: _Labelled(label: l10n.entryStart, child: start),
                        ),
                        const SizedBox(width: AppSpacing.tileGap),
                        Expanded(
                          child: _Labelled(label: l10n.entryEnd, child: end),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            _end(context, isEnd: false, minutes: draft.startMinutes),
                            const SizedBox(width: AppSpacing.tileGap),
                            _end(context, isEnd: true, minutes: draft.endMinutes),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        // A key per end: the wheels must not spin from one
                        // value to the other when the target changes.
                        KeyedSubtree(key: ValueKey<bool>(_onEnd), child: _onEnd ? end : start),
                      ],
                    ),
            );
          },
        ),
      ],
    );
  }

  Widget _end(BuildContext context, {required bool isEnd, required int minutes}) {
    final text = EntryText.of(context);
    final label = isEnd ? text.l10n.entryEnd : text.l10n.entryStart;
    final time = text.minutes(minutes);
    return Expanded(
      child: ChoiceTarget(
        lit: _onEnd == isEnd,
        selected: _onEnd == isEnd,
        color: AppColors.ink,
        height: 64,
        semanticLabel: '$label: $time',
        onPressed: () => setState(() => _onEnd = isEnd),
        child: (color) => ReadingDirection(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(label, style: AppText.meta.copyWith(color: color.withValues(alpha: 0.62))),
              Text(
                time,
                style: AppText.weighted(
                  AppText.figureHeroUnit,
                  FontWeight.w700,
                ).copyWith(color: color, height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      ReadingDirection(
        child: Text(label, style: AppText.caption, textAlign: TextAlign.center),
      ),
      const SizedBox(height: AppSpacing.xs),
      child,
    ],
  );
}

/// The derived length, or what is wrong with the range.
class _Length extends StatelessWidget {
  const _Length({required this.duration, required this.problem});

  final Duration duration;
  final RangeProblem? problem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: <Widget>[
        Center(
          child: Opacity(
            opacity: problem == null ? 1 : 0.4,
            child: RollingDuration(
              duration: duration,
              style: AppText.figureHero.copyWith(fontSize: 48),
            ),
          ),
        ),
        if (problem != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Semantics(
              liveRegion: true,
              child: Text(
                problem == RangeProblem.ahead ? l10n.entryRangeAhead : l10n.entryRangeEmpty,
                style: AppText.caption.copyWith(color: AppColors.soft),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

/// A length of time: on wheels, or in minutes on the sheet's pad. The timer
/// is the third way and has its own button beside "Save".
class DurationField extends StatelessWidget {
  /// Edits [field] of [form].
  const DurationField({super.key, required this.form, required this.field});

  /// The sheet's state.
  final EntryForm form;

  /// A duration field.
  final FieldDefinition field;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = form.inputs.modeOf(field);
    final duration = switch (form.inputs.valueOf(field)) {
      DurationValue(:final duration) => duration,
      _ => Duration.zero,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SegmentedControl<DurationMode>(
          segments: <Segment<DurationMode>>[
            Segment<DurationMode>(value: DurationMode.wheels, label: l10n.entryWheels),
            Segment<DurationMode>(value: DurationMode.keypad, label: l10n.entryKeypad),
          ],
          selected: mode,
          onChanged: (mode) => form.inputs.setMode(field, mode),
        ),
        const SizedBox(height: AppSpacing.md),
        if (mode == DurationMode.wheels)
          DurationInput(
            value: duration,
            onChanged: (value) => form.inputs.setValue(field, DurationValue(value)),
            hourUnit: l10n.unitHourShort,
            minuteUnit: l10n.unitMinuteShort,
            hoursLabel: l10n.entryHours,
            minutesLabel: l10n.entryMinutes,
          )
        else ...<Widget>[
          Center(
            child: NumberReadout(controller: form.inputs.padOf(field), unit: l10n.unitMinuteShort),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            EntryText.of(context).duration(duration),
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
