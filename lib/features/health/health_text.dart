import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/health/health_data.dart';
import '../today/today_format.dart';
import 'health_controller.dart';

/// Writes the health figures in the current language.
class HealthText {
  /// Reads the language and the clock style from [context].
  HealthText(BuildContext context)
    : l10n = context.l10n,
      _format = TodayFormat(context),
      _use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);

  /// The strings.
  final AppLocalizations l10n;
  final TodayFormat _format;
  final bool _use24Hour;

  /// A day by name.
  String day(HealthDay day) => _format.day(day.date);

  /// A day of the week in one letter.
  String weekday(HealthDay day) => _format.weekday(day.date);

  /// A length of sleep, such as `7 h 25 min`.
  String duration(Duration duration) => AppFormat.durationShort(
    duration,
    hourUnit: l10n.unitHourShort,
    minuteUnit: l10n.unitMinuteShort,
    secondUnit: l10n.unitSecondShort,
  );

  String _time(DateTime time) => AppFormat.ltr(
    AppFormat.clock(
      time.hour,
      time.minute,
      use24Hour: _use24Hour,
      am: l10n.timeAm,
      pm: l10n.timePm,
    ),
  );

  /// From when to when, one range for each sleep of the day.
  String times(HealthDay day) =>
      <String>[for (final span in day.sleeps) l10n.healthRange(_time(span.start), _time(span.end))]
          .join(l10n.healthJoin);

  /// Beats per minute with the unit.
  String bpm(int value) => l10n.healthBpm(AppFormat.ltr('$value'));

  /// The lowest and highest reading of a day.
  String extremes(HeartDay heart) =>
      l10n.healthMinMax(AppFormat.ltr('${heart.min}'), AppFormat.ltr('${heart.max}'));

  /// What to say instead of figures, or `null` when there is nothing to say.
  String? problem(HealthController health) => switch (health.status) {
    HealthStatus.unavailable => l10n.healthUnavailable,
    HealthStatus.needsInstall => l10n.healthNeedsInstall,
    HealthStatus.needsPermission =>
      health.needsSettings ? l10n.healthRefused : l10n.healthNeedsPermission,
    HealthStatus.failed => l10n.healthFailed,
    HealthStatus.off || HealthStatus.checking || HealthStatus.ready => null,
  };

  /// What the button under [problem] says, or `null` for no button.
  String? action(HealthController health) => switch (health.status) {
    HealthStatus.needsInstall => l10n.healthInstall,
    HealthStatus.needsPermission => allow(health),
    HealthStatus.failed => l10n.healthRetry,
    _ => null,
  };

  /// What the button that leads to the permission says.
  String allow(HealthController health) =>
      health.needsSettings ? l10n.healthOpenSettings : l10n.healthAllow;

  /// Why there is no sleep to show.
  String noSleep(HealthController health) => !health.grant.sleep
      ? l10n.healthSleepDenied
      : health.unread.sleep
      ? l10n.healthFailed
      : l10n.healthNoSleep;

  /// Why there is no heart rate to show.
  String noHeart(HealthController health) => !health.grant.heart
      ? l10n.healthHeartDenied
      : health.unread.heart
      ? l10n.healthFailed
      : l10n.healthNoHeart;
}
