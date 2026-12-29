import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import 'wheel_group.dart';
import 'wheel_picker.dart';

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// Chooses a length of time on an hours wheel and a minutes wheel.
class DurationInput extends StatefulWidget {
  /// Creates a duration input.
  const DurationInput({
    super.key,
    required this.value,
    required this.onChanged,
    required this.hourUnit,
    required this.minuteUnit,
    required this.hoursLabel,
    required this.minutesLabel,
    this.maxHours = 23,
    this.minuteStep = 1,
  }) : assert(maxHours > 0),
       assert(minuteStep > 0 && 60 % minuteStep == 0);

  /// The current length. Seconds are ignored; a value between two steps
  /// shows the step before it.
  final Duration value;

  /// Called with the new length, in whole minutes.
  final ValueChanged<Duration> onChanged;

  /// The short unit beside the hours, such as `h`.
  final String hourUnit;

  /// The short unit beside the minutes, such as `min`.
  final String minuteUnit;

  /// Names the hours wheel for assistive technology.
  final String hoursLabel;

  /// Names the minutes wheel for assistive technology.
  final String minutesLabel;

  /// The most hours that can be chosen.
  final int maxHours;

  /// The distance between two minutes on the wheel: a divisor of 60.
  final int minuteStep;

  @override
  State<DurationInput> createState() => _DurationInputState();
}

class _DurationInputState extends State<DurationInput> {
  // Kept here rather than read from the widget: two wheels can spin at once
  // and report in the same frame, before the parent has rebuilt.
  late int _hours;
  late int _minuteIndex;

  void _read() {
    final total = widget.value.isNegative ? 0 : widget.value.inMinutes;
    _hours = (total ~/ 60).clamp(0, widget.maxHours);
    _minuteIndex = (total % 60) ~/ widget.minuteStep;
  }

  void _report() =>
      widget.onChanged(Duration(hours: _hours, minutes: _minuteIndex * widget.minuteStep));

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(DurationInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  @override
  Widget build(BuildContext context) => WheelGroup(
    direction: directionOfText(widget.hourUnit),
    slots: <WheelSlot>[
      WheelSlot(
        width: 56,
        unit: widget.hourUnit,
        wheel: WheelPicker(
          itemCount: widget.maxHours + 1,
          index: _hours,
          labelOf: (i) => '$i',
          semanticLabel: widget.hoursLabel,
          onChanged: (hours) {
            _hours = hours;
            _report();
          },
        ),
      ),
      WheelSlot(
        width: 56,
        unit: widget.minuteUnit,
        wheel: WheelPicker(
          itemCount: 60 ~/ widget.minuteStep,
          index: _minuteIndex,
          labelOf: (i) => '${i * widget.minuteStep}',
          semanticLabel: widget.minutesLabel,
          looping: true,
          onChanged: (index) {
            _minuteIndex = index;
            _report();
          },
        ),
      ),
    ],
  );
}

/// Chooses a time of day on wheels: hours and minutes, and the half of the
/// day on a 12-hour clock.
///
/// Turning the hours past 11 changes the half of the day by itself.
class TimeOfDayInput extends StatefulWidget {
  /// Creates a time input.
  const TimeOfDayInput({
    super.key,
    required this.value,
    required this.onChanged,
    required this.use24Hour,
    required this.am,
    required this.pm,
    required this.hourLabel,
    required this.minuteLabel,
    required this.periodLabel,
    this.minuteStep = 1,
  }) : assert(minuteStep > 0 && 60 % minuteStep == 0);

  /// The current time. A minute between two steps shows the step before it.
  final TimeOfDay value;

  /// Called with the new time.
  final ValueChanged<TimeOfDay> onChanged;

  /// Whether the clock runs to 24; from `MediaQuery.alwaysUse24HourFormatOf`.
  final bool use24Hour;

  /// The marker of the first half of the day.
  final String am;

  /// The marker of the second half of the day.
  final String pm;

  /// Names the hours wheel for assistive technology.
  final String hourLabel;

  /// Names the minutes wheel for assistive technology.
  final String minuteLabel;

  /// Names the am or pm wheel for assistive technology.
  final String periodLabel;

  /// The distance between two minutes on the wheel: a divisor of 60.
  final int minuteStep;

  @override
  State<TimeOfDayInput> createState() => _TimeOfDayInputState();
}

class _TimeOfDayInputState extends State<TimeOfDayInput> {
  // See _DurationInputState: the wheels may report in the same frame.
  late int _hour;
  late int _minuteIndex;

  void _read() {
    _hour = widget.value.hour;
    _minuteIndex = widget.value.minute ~/ widget.minuteStep;
  }

  void _report() =>
      widget.onChanged(TimeOfDay(hour: _hour, minute: _minuteIndex * widget.minuteStep));

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(TimeOfDayInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  @override
  Widget build(BuildContext context) => WheelGroup(
    slots: <WheelSlot>[
      WheelSlot(
        width: 60,
        wheel: WheelPicker(
          itemCount: 24,
          index: _hour,
          labelOf: (h) => widget.use24Hour ? _twoDigits(h) : '${h % 12 == 0 ? 12 : h % 12}',
          semanticLabel: widget.hourLabel,
          looping: true,
          onChanged: (hour) {
            _hour = hour;
            _report();
          },
        ),
      ),
      const WheelSlot.mark(':'),
      WheelSlot(
        width: 60,
        wheel: WheelPicker(
          itemCount: 60 ~/ widget.minuteStep,
          index: _minuteIndex,
          labelOf: (i) => _twoDigits(i * widget.minuteStep),
          semanticLabel: widget.minuteLabel,
          looping: true,
          onChanged: (index) {
            _minuteIndex = index;
            _report();
          },
        ),
      ),
      if (!widget.use24Hour)
        WheelSlot(
          width: 60,
          wheel: WheelPicker(
            itemCount: 2,
            index: _hour ~/ 12,
            labelOf: (i) => i == 0 ? widget.am : widget.pm,
            semanticLabel: widget.periodLabel,
            onChanged: (half) {
              _hour = _hour % 12 + half * 12;
              _report();
            },
          ),
        ),
    ],
  );
}
