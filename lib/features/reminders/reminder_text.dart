import '../../core/l10n/l10n.dart';
import '../../core/time/logical_day.dart';
import '../../domain/reminders/reminder.dart';
import '../../domain/reminders/reminder_times.dart';
import '../entry/entry_text.dart';

/// Writes reminders: the choices on the screen and the notifications.
class ReminderText {
  /// The writer over the days and times of [_text].
  const ReminderText(this._text);

  final EntryText _text;

  AppLocalizations get _l10n => _text.l10n;

  /// "10 minutes before". With [wholeDay] the reminder is of something without
  /// a time and says at which time it comes: "The day before at 9:00 AM".
  String choice(int minutes, {required bool wholeDay}) {
    const day = Duration.minutesPerDay;
    if (wholeDay && minutes % day == 0) {
      final time = _text.minutes(ReminderTimes.wholeDayMinute);
      return minutes == 0
          ? _l10n.remindersOnTheDay(time)
          : _l10n.remindersDaysBeforeAt(minutes ~/ day, time);
    }
    if (minutes == 0) return _l10n.remindersAtTheTime;
    if (minutes % day == 0) return _l10n.remindersDaysBefore(minutes ~/ day);
    if (minutes % 60 == 0) return _l10n.remindersHoursBefore(minutes ~/ 60);
    if (minutes < 60) return _l10n.remindersMinutesBefore(minutes);
    return _l10n.remindersBefore(_text.duration(Duration(minutes: minutes)));
  }

  /// The line under the title of a notification. It names the day unless that
  /// is the day the reminder comes on: a "tomorrow" that is read a day late
  /// would mislead.
  String body(Reminder reminder) {
    final at = LogicalDate(reminder.at.year, reminder.at.month, reminder.at.day);
    final day = _text.fullDay(reminder.day, at);
    final minute = reminder.minute;
    final when = minute == null
        ? day
        : reminder.day == at
        ? _text.minutes(minute)
        : _l10n.planningDayAndTime(day, _text.minutes(minute));
    return <String>[
      if (reminder.isDeadline) _l10n.remindersDeadline(when) else when,
      if (reminder.place.isNotEmpty) EntryText.isolate(reminder.place),
    ].join(' · ');
  }
}
