import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/time/logical_day.dart';
import '../../../../ui/controls/controls.dart';
import '../../../../ui/sheets/app_sheet.dart';
import '../editor_text.dart';

/// Opens a wheel of dates for the first day of an interval: today and the
/// weeks ahead, and an earlier day only when that is the present choice.
Future<void> showStartDaySheet(
  BuildContext context, {
  required LogicalDate value,
  required LogicalDate today,
  required ValueChanged<LogicalDate> onChanged,
}) => showAppSheet<void>(
  context,
  title: context.l10n.editorScheduleStart,
  barrierLabel: context.l10n.actionClose,
  builder: (context) => _StartDayWheel(value: value, today: today, onChanged: onChanged),
  footer: (context) => PrimaryButton(
    label: context.l10n.actionDone,
    onPressed: () => AppSheetController.of(context).close(),
  ),
);

class _StartDayWheel extends StatefulWidget {
  const _StartDayWheel({required this.value, required this.today, required this.onChanged});

  final LogicalDate value;
  final LogicalDate today;
  final ValueChanged<LogicalDate> onChanged;

  @override
  State<_StartDayWheel> createState() => _StartDayWheelState();
}

class _StartDayWheelState extends State<_StartDayWheel> {
  static const int _daysAhead = 60;

  late final LogicalDate _first = widget.value.isBefore(widget.today) ? widget.value : widget.today;
  late int _index = widget.value.differenceInDays(_first);
  late final int _count = math.max(widget.today.differenceInDays(_first) + _daysAhead, _index) + 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = EditorText.of(context);
    return WheelGroup(
      direction: Directionality.of(context),
      slots: <WheelSlot>[
        WheelSlot(
          wheel: WheelPicker(
            itemCount: _count,
            index: _index,
            semanticLabel: l10n.editorScheduleStart,
            labelOf: (i) {
              final day = _first.addDays(i);
              return day == widget.today
                  ? l10n.editorScheduleToday(text.date(day))
                  : text.dayAndDate(day);
            },
            onChanged: (i) {
              setState(() => _index = i);
              widget.onChanged(_first.addDays(i));
            },
          ),
        ),
      ],
    );
  }
}
