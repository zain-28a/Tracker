import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/models/models.dart';

/// Writes days, times, values and goals in the current language.
class EntryText {
  /// The writer for [context]; it follows the language and the 12 or 24-hour
  /// clock of the device.
  EntryText.of(BuildContext context)
    : l10n = context.l10n,
      use24Hour = MediaQuery.alwaysUse24HourFormatOf(context),
      _locale = Localizations.localeOf(context).languageCode;

  /// The writer in the language of [l10n], for text outside the screen.
  EntryText(this.l10n, {required this.use24Hour}) : _locale = l10n.localeName;

  /// The strings.
  final AppLocalizations l10n;

  /// Whether times are written on a 24-hour clock.
  final bool use24Hour;

  final String _locale;

  /// Keeps a user's text whole inside a sentence of the other direction.
  static String isolate(String text) => '\u2068$text\u2069';

  /// "Today", "Yesterday" or "Monday 21 December", with the year when it is
  /// not this one.
  String day(LogicalDate day, LogicalDate today) => switch (today.differenceInDays(day)) {
    0 => l10n.entryToday,
    1 => l10n.entryYesterday,
    _ => fullDay(day, today),
  };

  /// "Monday 21 December". The digits are Western in both languages, which
  /// is why the date is put together here.
  String fullDay(LogicalDate day, LogicalDate today) {
    final date = DateTime(day.year, day.month, day.day);
    final weekday = DateFormat.EEEE(_locale).format(date);
    final month = DateFormat.MMMM(_locale).format(date);
    final year = day.year == today.year ? '' : ' ${day.year}';
    return '$weekday ${day.day} $month$year';
  }

  /// "December 2026".
  String month(LogicalDate day) =>
      '${DateFormat.MMMM(_locale).format(DateTime(day.year, day.month))} ${day.year}';

  /// The one-letter name of a weekday, 1 = Monday.
  String weekdayLetter(int weekday) =>
      // The first of June 2026 is a Monday.
      DateFormat('EEEEE', _locale).format(DateTime(2026, 6, weekday));

  /// A time of day from minutes since midnight.
  String minutes(num minutes) => AppFormat.clock(
    (minutes ~/ 60) % 24,
    minutes.toInt() % 60,
    use24Hour: use24Hour,
    am: l10n.timeAm,
    pm: l10n.timePm,
  );

  /// The time of day of an instant.
  String time(DateTime instant) {
    final local = instant.toLocal();
    return minutes(local.hour * 60 + local.minute);
  }

  /// "1 h 20 min".
  String duration(Duration duration) => l10n.durationShort(duration);

  /// The length held by a duration or a time range.
  String timed(FieldValue value) => switch (value) {
    TimeRangeValue() => duration(value.duration),
    DurationValue() => duration(value.duration),
    _ => '',
  };

  /// A number with its unit, if it has one.
  String number(num value, String? unit) =>
      unit == null || unit.isEmpty ? AppFormat.number(value) : '${AppFormat.number(value)} $unit';

  /// A stored value, as one short phrase.
  String value(FieldDefinition field, FieldValue value) => switch (value) {
    TimeRangeValue() => '${time(value.start)} – ${time(value.end)}',
    TimeOfDayValue() => minutes(value.minutes),
    DurationValue() => duration(value.duration),
    NumberValue() => number(value.value, field.unit),
    YesNoValue() => value.value ? l10n.entryDone : l10n.entryNotDone,
    RatingValue() => l10n.entryRatingOf(value.value, field.ratingMax),
    SingleSelectValue() => field.option(value.optionId)?.label ?? '',
    MultiSelectValue() => <String>[
      for (final option in field.options)
        if (value.optionIds.contains(option.id)) option.label,
    ].join(l10n.localeName == 'ar' ? '، ' : ', '),
    TextValue() => value.text,
  };

  /// The goal of [config] in words, or `null` when there is nothing to say:
  /// no goal, or a yes/no tracker, whose goal is plain from its name.
  String? goal(ScoringConfig config) {
    final goal = config.effectiveGoal;
    if (!goal.isSet || config.primaryFieldType == FieldType.yesNo) return null;
    String write(double value) => switch (config.primaryFieldType.measureUnit) {
      MeasureUnit.seconds => duration(Duration(seconds: value.round())),
      MeasureUnit.minutesIntoDay => minutes(value),
      MeasureUnit.number => number(value, config.unit),
      _ => AppFormat.number(value),
    };
    final isTime = config.primaryFieldType == FieldType.timeOfDay;
    return switch (goal.type) {
      GoalType.none => null,
      GoalType.atLeast when isTime => l10n.entryGoalAfter(write(goal.lower!)),
      GoalType.atMost when isTime => l10n.entryGoalBefore(write(goal.upper!)),
      GoalType.atLeast => l10n.entryGoalAtLeast(write(goal.lower!)),
      GoalType.atMost => l10n.entryGoalAtMost(write(goal.upper!)),
      GoalType.between => l10n.entryGoalBetween(write(goal.lower!), write(goal.upper!)),
    };
  }
}
