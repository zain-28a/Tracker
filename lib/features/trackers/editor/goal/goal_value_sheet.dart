import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../../../../ui/sheets/app_sheet.dart';

/// Opens the control that fits [field] for one value of its goal: wheels for
/// a duration or a time, the number pad for a number. The value applies as it
/// changes. Ratings are stepped in the form itself and never get here.
///
/// Completes with true when the user pressed the button, false otherwise.
Future<bool> showGoalValueSheet(
  BuildContext context, {
  required String title,
  required FieldDefinition field,
  required double? value,
  required ValueChanged<double?> onChanged,
}) async {
  final done = field.type == FieldType.number
      ? await _showNumber(context, title, field, value, onChanged)
      : await showAppSheet<bool>(
          context,
          title: title,
          barrierLabel: context.l10n.actionClose,
          builder: (context) => _TimeWheels(field: field, value: value ?? 0, onChanged: onChanged),
          footer: (context) => PrimaryButton(
            label: context.l10n.actionDone,
            onPressed: () => AppSheetController.of(context).close(true),
          ),
        );
  return done ?? false;
}

Future<bool?> _showNumber(
  BuildContext context,
  String title,
  FieldDefinition field,
  double? value,
  ValueChanged<double?> onChanged,
) async {
  final typed = NumberPadController(initial: value, maxDecimals: 2, maxIntegerDigits: 7);
  typed.addListener(() => onChanged(typed.number));
  final unit = (field.unit ?? '').trim();
  final done = await showAppSheet<bool>(
    context,
    title: title,
    barrierLabel: context.l10n.actionClose,
    builder: (context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Center(
        child: NumberReadout(controller: typed, unit: unit.isEmpty ? null : unit),
      ),
    ),
    footer: (context) {
      final l10n = context.l10n;
      void close() => AppSheetController.of(context).close(true);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          NumberPad(
            controller: typed,
            deleteLabel: l10n.editorPadDelete,
            pointLabel: l10n.editorPadPoint,
            onSubmitted: close,
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(label: l10n.actionDone, onPressed: close),
        ],
      );
    },
  );
  // The sheet is still sliding away and shows the number until it is gone.
  Future<void>.delayed(const Duration(seconds: 2), typed.dispose);
  return done;
}

class _TimeWheels extends StatefulWidget {
  const _TimeWheels({required this.field, required this.value, required this.onChanged});

  final FieldDefinition field;
  final double value;
  final ValueChanged<double?> onChanged;

  @override
  State<_TimeWheels> createState() => _TimeWheelsState();
}

class _TimeWheelsState extends State<_TimeWheels> {
  late double _value = widget.value;

  void _set(double value) {
    setState(() => _value = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (widget.field.type == FieldType.timeOfDay) {
      final minutes = _value.toInt();
      return TimeOfDayInput(
        value: TimeOfDay(hour: minutes ~/ 60 % 24, minute: minutes % 60),
        onChanged: (t) => _set(t.hour * 60.0 + t.minute),
        use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
        am: l10n.timeAm,
        pm: l10n.timePm,
        hourLabel: l10n.editorWheelHours,
        minuteLabel: l10n.editorWheelMinutes,
        periodLabel: l10n.editorWheelPeriod,
      );
    }
    return DurationInput(
      value: Duration(seconds: _value.round()),
      onChanged: (d) => _set(d.inSeconds.toDouble()),
      hourUnit: l10n.unitHourShort,
      minuteUnit: l10n.unitMinuteShort,
      hoursLabel: l10n.editorWheelHours,
      minutesLabel: l10n.editorWheelMinutes,
    );
  }
}
