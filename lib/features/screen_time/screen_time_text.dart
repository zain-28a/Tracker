import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/time/logical_day.dart';
import '../../domain/screen_time/screen_time.dart';
import '../today/today_format.dart';
import 'screen_time_controller.dart';

/// Writes the screen time figures in the current language.
class ScreenTimeText {
  /// Reads the language from [context].
  ScreenTimeText(BuildContext context) : l10n = context.l10n, _format = TodayFormat(context);

  /// The strings.
  final AppLocalizations l10n;
  final TodayFormat _format;

  /// A day by name.
  String day(LogicalDate date) => _format.day(date);

  /// A day of the week in one letter.
  String weekday(LogicalDate date) => _format.weekday(date);

  /// A length of time, such as `2 h 5 min`.
  String duration(Duration duration) => AppFormat.durationShort(
    duration,
    hourUnit: l10n.unitHourShort,
    minuteUnit: l10n.unitMinuteShort,
    secondUnit: l10n.unitSecondShort,
  );

  /// Where [day] stands against its limit, or `null` without one.
  String? limit(ScreenDay day) {
    final limit = day.limit;
    if (limit == null) return null;
    return day.isOver
        ? l10n.screenTimeOver(duration(day.total - limit), duration(limit))
        : l10n.screenTimeWithin(duration(limit));
  }

  /// An app's name.
  String app(AppUsage usage) => usage.name ?? l10n.screenTimeOtherApps;

  /// What to say instead of figures, or `null` when there is nothing to say.
  String? problem(ScreenTimeStatus status) => switch (status) {
    ScreenTimeStatus.needsPermission => l10n.screenTimeNeedsPermission,
    ScreenTimeStatus.failed => l10n.screenTimeFailed,
    ScreenTimeStatus.off || ScreenTimeStatus.checking || ScreenTimeStatus.ready => null,
  };
}
