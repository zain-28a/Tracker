import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/time/logical_day.dart';
import '../../domain/recurrence/recurrence.dart';
import '../../domain/tasks/task_date.dart';
import '../entry/entry_text.dart';
import '../trackers/editor/editor_text.dart';

/// Writes the days, times and rules of tasks and appointments in the current
/// language, with days near today by name.
class PlanningText {
  /// The writer for [context], as things stand now.
  PlanningText.of(BuildContext context)
    : l10n = context.l10n,
      _entry = EntryText.of(context),
      _editor = EditorText.of(context),
      rule = AppScope.of(context).logicalDay,
      now = AppScope.of(context).clock.now().toLocal();

  /// The strings.
  final AppLocalizations l10n;

  /// The logical-day rule.
  final LogicalDay rule;

  /// The present moment.
  final DateTime now;

  final EntryText _entry;
  final EditorText _editor;

  /// The logical day of the present moment.
  LogicalDate get today => rule.dateOf(now);

  /// The date on the calendar, which after midnight is ahead of [today].
  LogicalDate get _calendarToday => LogicalDate(now.year, now.month, now.day);

  /// "Today", "Tomorrow", a weekday within the next six days, else the full
  /// date.
  ///
  /// With [inSentence] it is written to stand inside a sentence.
  String day(LogicalDate date, {bool inSentence = false}) => _day(date, today, inSentence);

  String _day(LogicalDate date, LogicalDate today, bool inSentence) =>
      switch (date.differenceInDays(today)) {
        0 => inSentence ? l10n.planningTodayIn : l10n.planningToday,
        1 => inSentence ? l10n.planningTomorrowIn : l10n.planningTomorrow,
        -1 => inSentence ? l10n.planningYesterdayIn : l10n.planningYesterday,
        > 1 && < 7 => _editor.weekday(date.weekday),
        _ => fullDay(date),
      };

  /// "Monday 28 December", with the year when it is not this one.
  String fullDay(LogicalDate date) => _entry.fullDay(date, today);

  /// "December 2026".
  String month(LogicalDate date) => _entry.month(date);

  /// The one-letter name of a weekday, 1 = Monday.
  String weekdayLetter(int weekday) => _entry.weekdayLetter(weekday);

  /// A time of day from minutes since midnight.
  String time(int minutes) => _entry.minutes(minutes);

  /// The time of day of [instant].
  String timeOf(DateTime instant) => _entry.time(instant);

  /// "1 h 20 min", which never breaks over two lines.
  String duration(Duration duration) => _entry.duration(duration).replaceAll(' ', '\u00A0');

  /// A task's date, with its time if it has one. The small hours are named by
  /// the day the calendar shows then.
  String taskDate(TaskDate date, {bool inSentence = false}) {
    final minutes = date.minutes;
    if (minutes == null) return day(date.date, inSentence: inSentence);
    final start = date.startIn(rule);
    return l10n.planningDayAndTime(
      _day(LogicalDate(start.year, start.month, start.day), _calendarToday, inSentence),
      time(minutes),
    );
  }

  /// [instant] as a calendar day and a time.
  String moment(DateTime instant, {bool inSentence = false}) => l10n.planningDayAndTime(
    _day(LogicalDate(instant.year, instant.month, instant.day), _calendarToday, inSentence),
    timeOf(instant),
  );

  /// "Every 2 weeks on Sunday and Tuesday, until Monday 1 March".
  String recurrence(Recurrence recurrence) {
    final interval = recurrence.interval;
    var text = switch (recurrence.unit) {
      RecurrenceUnit.day => l10n.planningEveryDays(interval),
      RecurrenceUnit.week => l10n.planningEveryWeeks(interval),
      RecurrenceUnit.month => l10n.planningEveryMonths(interval),
      RecurrenceUnit.year => l10n.planningEveryYears(interval),
    };
    if (recurrence.unit == RecurrenceUnit.week && recurrence.weekdays.isNotEmpty) {
      text = l10n.planningOnDays(
        text,
        _editor.list(<String>[
          for (final day in weekDaysInOrder)
            if (recurrence.weekdays.contains(day)) _editor.weekday(day),
        ]),
      );
    }
    if (recurrence.until case final until?) text = l10n.planningUntil(text, fullDay(until));
    if (recurrence.count case final count?) text = l10n.planningTimes(count, text);
    return text;
  }
}
