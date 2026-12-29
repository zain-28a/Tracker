import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../ui/controls/controls.dart';

/// Wheels for a time of day in minutes since midnight, on the device's clock
/// style and in the language of the screen.
class TimeWheels extends StatelessWidget {
  /// Creates the wheels.
  const TimeWheels({super.key, required this.minutes, required this.onChanged});

  /// The time shown.
  final int minutes;

  /// Called with the new time as a wheel passes a value.
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TimeOfDayInput(
      value: TimeOfDay(hour: minutes ~/ 60 % 24, minute: minutes % 60),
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

/// Wheels for a length of time, in the language of the screen.
class DurationWheels extends StatelessWidget {
  /// Creates the wheels.
  const DurationWheels({super.key, required this.duration, required this.onChanged});

  /// The length shown.
  final Duration duration;

  /// Called with the new length as a wheel passes a value.
  final ValueChanged<Duration> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DurationInput(
      value: duration,
      onChanged: onChanged,
      hourUnit: l10n.unitHourShort,
      minuteUnit: l10n.unitMinuteShort,
      hoursLabel: l10n.entryHours,
      minutesLabel: l10n.entryMinutes,
    );
  }
}
