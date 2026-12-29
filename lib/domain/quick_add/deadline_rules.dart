import 'amount_rules.dart';
import 'calendar_rules.dart';
import 'date_rules.dart';
import 'findings.dart';
import 'quick_add_text.dart';
import 'time_rules.dart';
import 'weekday_vocabulary.dart';

enum _DeadlineLead { before, by, until }

/// Deadlines.
mixin DeadlineRules on LexemeReader, AmountRules, CalendarRules, DateRules, TimeRules {
  static const Map<String, _DeadlineLead> _deadlineLeads = <String, _DeadlineLead>{
    'before': _DeadlineLead.before, 'by': _DeadlineLead.by, 'due': _DeadlineLead.by, //
    'due on': _DeadlineLead.by, 'due by': _DeadlineLead.by, 'due :': _DeadlineLead.by,
    'deadline': _DeadlineLead.by, 'deadline :': _DeadlineLead.by, 'deadline is': _DeadlineLead.by,
    'deadline on': _DeadlineLead.by, 'no later than': _DeadlineLead.by,
    'until': _DeadlineLead.until, 'till': _DeadlineLead.until,
    'قبل': _DeadlineLead.before, 'لحد': _DeadlineLead.until, 'لغايه': _DeadlineLead.until,
    'حتي': _DeadlineLead.until, 'اخر موعد': _DeadlineLead.by, 'اخر موعد :': _DeadlineLead.by,
    'الموعد النهايي': _DeadlineLead.by, 'الموعد النهايي :': _DeadlineLead.by,
    'موعد نهايي': _DeadlineLead.by, 'موعد التسليم': _DeadlineLead.by,
    'موعد التسليم :': _DeadlineLead.by, 'ديدلاين': _DeadlineLead.by,
    'الديدلاين': _DeadlineLead.by, 'اخر يوم': _DeadlineLead.by, 'بموعد اقصاه': _DeadlineLead.by,
    'اقصاه': _DeadlineLead.by, 'في موعد اقصاه': _DeadlineLead.by,
  };

  /// "before Thursday", "by 5pm", «لحد بكرا المسا».
  Finding? deadlineAt(int i) {
    final lead = look(_deadlineLeads, i);
    if (lead == null) return null;
    final date = _deadlineDate(lead.end);
    if (date is PlainFinding) return PlainFinding(i, date.end);
    if (date is DateFinding) {
      final time = timeAt(date.end);
      final isTimed = time is TimeFinding && time.until == null;
      final deadline = DeadlineFinding(
        i,
        isTimed ? time.end : date.end,
        date: date,
        time: isTimed ? time : null,
        isBefore: lead.value == _DeadlineLead.before,
      );
      if (lead.value != _DeadlineLead.until) return deadline;
      final isArabic = at(i).codeUnitAt(0) > 0x7F;
      return UntilFinding(i, deadline.end, deadline, mayBeDeadline: isArabic);
    }
    if (lead.value == _DeadlineLead.until) return null;
    // Alone, "midnight" may be a name; "by midnight" is the hour.
    final time = at(lead.end) == 'midnight'
        ? TimeFinding(lead.end, lead.end + 1, start: TimeRules.midnight)
        : timeAt(lead.end);
    if (time is TimeFinding && time.until == null) {
      // "by 5pm tomorrow".
      final after = dateAt(time.end);
      return DeadlineFinding(
        i,
        after is DateFinding ? after.end : time.end,
        date: after is DateFinding ? after : null,
        time: time,
        isBefore: lead.value == _DeadlineLead.before,
      );
    }
    // «قبل ساعتين» is two hours ago, and "before 3 days" no clearer.
    final length = amount(lead.end, isLed: true);
    return length == null ? null : PlainFinding(i, length.end);
  }

  Finding? _deadlineDate(int i) {
    // «قبل الحد الأدنى» is caught by the weekday rule; «قبل الحد» alone is
    // the spoken Sunday.
    final spoken = weekdayWord(i);
    if (spoken != null && spoken.isAmbiguous && skip(notAfterWeekday, spoken.end) == null) {
      final asDay = dateAt(i);
      if (asDay != null) return asDay;
      return coming(i, spoken.end, spoken.weekday);
    }
    if (at(i) == 'the') {
      final calendar = calendarDateAt(i, isLed: true);
      return calendar == null ? null : DateFinding(i, calendar.end, date: calendar.date);
    }
    return dateAt(i);
  }
}
