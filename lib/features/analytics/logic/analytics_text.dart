import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/models/models.dart';
import 'analytics_period.dart';
import 'summary.dart';
import 'time_stats.dart';
import 'tracker_report.dart';

/// Turns the numbers and dates of the reports into words in the language of
/// the screen. Digits are Western in both languages.
class AnalyticsText {
  /// Reads the language and the clock style from [context].
  factory AnalyticsText.of(BuildContext context) => AnalyticsText._(
    context.l10n,
    Localizations.localeOf(context).languageCode,
    MediaQuery.alwaysUse24HourFormatOf(context),
  );

  const AnalyticsText._(this.l10n, this._language, this._use24Hour);

  /// The strings.
  final AppLocalizations l10n;
  final String _language;
  final bool _use24Hour;

  String _date(String pattern, LogicalDate date) => (DateFormat(
    pattern,
    _language,
  )..useNativeDigits = false).format(DateTime(date.year, date.month, date.day, 12));

  /// Keeps a user's own text from disturbing the sentence around it.
  static String isolate(String text) => '\u2068$text\u2069';

  // Dates

  /// "Tuesday 22 December", with the year when it is not that of [today].
  String day(LogicalDate date, {LogicalDate? today}) =>
      _date(today == null || today.year == date.year ? 'EEEE d MMMM' : 'EEEE d MMMM y', date);

  /// "Tue 22 Dec 2026", in full enough to be unique on a chart.
  String dayWithYear(LogicalDate date) => _date('EEE d MMM y', date);

  /// "Tue".
  String weekday(LogicalDate date) => _date('EEE', date);

  /// The full name of [weekday], 1 for Monday.
  String weekdayName(int weekday) =>
      // The 1st of January 2024 was a Monday.
      _date('EEEE', LogicalDate(2024, 1, weekday));

  /// A whole [hour] of the day, 0 to 23.
  String hour(int hour) =>
      AppFormat.hourLabel(hour, use24Hour: _use24Hour, am: l10n.timeAm, pm: l10n.timePm);

  /// The day of the week in one letter.
  String weekdayLetter(LogicalDate date) => _date('EEEEE', date);

  /// "Dec".
  String month(LogicalDate date) => _date('MMM', date);

  /// "20–26 December" or "27 December – 2 January".
  String range(LogicalDate first, LogicalDate last, {LogicalDate? today}) {
    if (first == last) return day(first, today: today);
    final withYear = today != null && last.year != today.year;
    final end = _date(withYear ? 'd MMMM y' : 'd MMMM', last);
    if (first.year == last.year && first.month == last.month) return '${first.day}–$end';
    final start = _date(first.year != last.year && withYear ? 'd MMMM y' : 'd MMMM', first);
    return l10n.analyticsDateRange(start, end);
  }

  /// The dates of a period: "20–26 December", "December 2026", "2026".
  String dates(AnalyticsPeriod period, LogicalDate today) => switch (period.kind) {
    PeriodKind.day || PeriodKind.week => range(period.first, period.last, today: today),
    PeriodKind.month => _date('MMMM y', period.first),
    PeriodKind.year => '${period.first.year}',
  };

  /// A chart mark's dates: a day, a week or a whole month.
  String span(LogicalDate first, LogicalDate last, LogicalDate today) {
    final wholeMonth = first.day == 1 && last.next.day == 1 && first.month == last.month;
    return wholeMonth ? _date('MMMM y', first) : range(first, last, today: today);
  }

  // Values

  /// "3 h 20 min".
  String duration(num seconds) => l10n.durationShort(
    // To the minute once there is one: seconds are noise in a summary.
    Duration(seconds: seconds < 60 ? seconds.round() : (seconds / 60).round() * 60),
  );

  /// "7:05 AM" for minutes since midnight.
  String clock(num minutes) {
    final total = minutes.round() % TimeOfDayValue.minutesPerDay;
    return AppFormat.clock(
      total ~/ 60,
      total % 60,
      use24Hour: _use24Hour,
      am: l10n.timeAm,
      pm: l10n.timePm,
    );
  }

  /// The marker after a clock time, or an empty string on a 24-hour clock.
  String dayHalf(num minutes) {
    if (_use24Hour) return '';
    return minutes.round() % TimeOfDayValue.minutesPerDay < 720 ? l10n.timeAm : l10n.timePm;
  }

  /// The hour figure of a clock time.
  int clockHour(num minutes) {
    final hour = minutes.round() % TimeOfDayValue.minutesPerDay ~/ 60;
    if (_use24Hour) return hour;
    return hour % 12 == 0 ? 12 : hour % 12;
  }

  /// "90 pages".
  String amount(num value, String? unit) {
    final figure = AppFormat.number(value);
    return unit == null || unit.isEmpty ? AppFormat.ltr(figure) : '$figure ${isolate(unit)}';
  }

  /// A figure of [report]'s measure as text.
  String measure(TrackerReport report, double value) => switch (report.measure) {
    TrackerMeasure.clock => clock(value + report.dayStartHour * 60),
    TrackerMeasure.done => AppFormat.number(value),
    TrackerMeasure.entries => AppFormat.number(value),
    TrackerMeasure.total || TrackerMeasure.mean => switch (report.tracker.primaryField?.type) {
      FieldType.duration || FieldType.timeRange => duration(value),
      FieldType.rating => AppFormat.number(value, maxDecimals: 1),
      _ => amount(value, report.tracker.primaryField?.unit),
    },
  };

  /// "+5" or "−5 min", with a true minus sign. The sign stays on the left of
  /// the first number in Arabic too, where it would otherwise move behind it.
  static String signed(num value, String magnitude) => magnitude.replaceFirstMapped(
    RegExp('^(\u2067\u200F)?\u2066?([0-9.,]+)\u2069?'),
    (match) => '${match[1] ?? ''}${AppFormat.ltr('${value < 0 ? '\u2212' : '+'}${match[2]}')}',
  );

  /// One value of an entry, or `null` when it has none to show.
  String? value(FieldDefinition field, FieldValue? value, {ScoringConfig? snapshot}) =>
      switch (value) {
        null => null,
        TimeRangeValue() => duration(value.duration.inSeconds),
        TimeOfDayValue(:final minutes) => clock(minutes),
        DurationValue(duration: final d) => duration(d.inSeconds),
        // An old entry keeps the unit it was logged with.
        NumberValue(value: final number) => amount(
          number,
          snapshot?.primaryFieldId == field.id ? snapshot?.unit ?? field.unit : field.unit,
        ),
        YesNoValue(value: final yes) => yes ? l10n.analyticsDone : l10n.analyticsNotDone,
        RatingValue(value: final stars) => AppFormat.ltr('$stars / ${field.ratingMax}'),
        SingleSelectValue(:final optionId) => field.option(optionId)?.label,
        MultiSelectValue(:final optionIds) => switch (<String>[
          for (final option in field.options)
            if (optionIds.contains(option.id)) option.label,
        ]) {
          [] => null,
          final labels => names(labels),
        },
        TextValue(:final text) => text.trim().isEmpty ? null : text.trim(),
      };

  /// "11:10 PM – 7:00 AM".
  String clockRange(TimeRangeValue range) =>
      l10n.analyticsDateRange(clock(clockMinutes(range.start)), clock(clockMinutes(range.end)));

  /// Names in one line, each kept apart from its neighbours.
  String names(Iterable<String> names) => names.map(isolate).join(l10n.analyticsListSeparator);

  /// The sentence for [summary].
  String summary(Summary summary, PeriodKind period) => switch (summary) {
    AllMetInDay(:final goals) => l10n.analyticsSummaryAllMetInDay(goals),
    AllMet() => l10n.analyticsSummaryAllMet,
    MoreTime(:final tracker, :final gain) => l10n.analyticsSummaryMoreTime(
      period.name,
      isolate(tracker.name),
      duration(gain.inSeconds),
    ),
    Improved(:final tracker, :final points) => l10n.analyticsSummaryImproved(
      period.name,
      isolate(tracker.name),
      points,
    ),
    WithinLimit(:final tracker, :final met, :final days) => l10n.analyticsSummaryWithinLimit(
      isolate(tracker.name),
      met,
      days,
    ),
    BestDay(day: final date, :final percent) => l10n.analyticsSummaryBestDay(day(date), percent),
    Strongest(:final tracker, :final percent) => l10n.analyticsSummaryStrongest(
      isolate(tracker.name),
      percent,
    ),
  };
}
