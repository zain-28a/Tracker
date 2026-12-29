import '../../core/time/logical_day.dart';
import '../recurrence/recurrence.dart';
import 'findings.dart';
import 'quick_add_token.dart';
import 'quick_add_vocabulary.dart';

/// A time of day once its half of the day is settled.
typedef SettledTime = ({int minute, bool isAssumed, bool isNight});

/// Turns what was typed into dates and instants, seen from one moment.
class QuickAddResolver {
  /// Creates a resolver for text typed at [now].
  QuickAddResolver({required DateTime now, required this.day})
    : now = now.toLocal(),
      today = day.dateOf(now);

  /// The reference instant, local.
  final DateTime now;

  /// The rule for logical days.
  final LogicalDay day;

  /// The logical date of [now].
  final LogicalDate today;

  static const int _halfDay = 12 * 60;
  static const int _fullDay = 24 * 60;

  /// The instant of [minute] in the logical day [date]: the small hours are
  /// on the next calendar date.
  DateTime instantIn(LogicalDate date, int minute) {
    final isSmall = minute < day.startHour * 60;
    return DateTime(date.year, date.month, date.day + (isSmall ? 1 : 0), minute ~/ 60, minute % 60);
  }

  /// Settles [clock]. [around] is the part of the day named elsewhere, as in
  /// "tomorrow evening at 7". [mayBeToday] lets an hour that has passed this
  /// morning mean this evening.
  SettledTime settle(ClockTime clock, {TimeMark? around, bool mayBeToday = false}) {
    final isNight = (clock.mark ?? around) == TimeMark.night;
    final fixed = clock.fixedMinute;
    if (fixed != null) return (minute: fixed, isAssumed: false, isNight: isNight);
    final hinted = around?.apply(clock.hour);
    if (hinted != null) {
      return (minute: hinted * 60 + clock.minute, isAssumed: false, isNight: isNight);
    }
    // Waking hours: 7 to 11 in the morning, 12 to 6 after noon.
    final hour = clock.hour < 7 ? clock.hour + 12 : clock.hour;
    var minute = hour * 60 + clock.minute;
    if (mayBeToday && minute < _halfDay && !instantIn(today, minute).isAfter(now)) {
      final later = minute + _halfDay;
      if (instantIn(today, later).isAfter(now)) minute = later;
    }
    return (minute: minute, isAssumed: true, isNight: false);
  }

  /// Settles both ends of a range; an end that is clear settles the other.
  ({SettledTime start, int end}) settleRange(
    ClockTime from,
    ClockTime to, {
    TimeMark? around,
    bool mayBeToday = false,
  }) {
    final fixedEnd = to.fixedMinute;
    if (from.fixedMinute == null && fixedEnd != null) {
      final early = from.hour % 12 * 60 + from.minute;
      final late = early + _halfDay;
      // The nearest start before the end; "10 to 2am" starts the evening before.
      final minute = late < fixedEnd || early >= fixedEnd ? late : early;
      return (
        start: (minute: minute, isAssumed: false, isNight: to.mark == TimeMark.night),
        end: fixedEnd,
      );
    }
    final start = settle(from, around: around, mayBeToday: mayBeToday);
    if (fixedEnd != null) return (start: start, end: fixedEnd);
    final early = to.hour % 12 * 60 + to.minute;
    return (
      start: start,
      end: early > start.minute || early + _halfDay <= start.minute ? early : early + _halfDay,
    );
  }

  /// The moment for a day and a time, either of which may be missing.
  QuickAddMoment? moment({DateFinding? date, SettledTime? time, TimeMark? part}) {
    if (time == null) return _untimed(date, part);
    final minute = time.minute;
    if (date == null) {
      final instant = _nextAt(minute);
      return QuickAddMoment(
        date: day.dateOf(instant),
        minuteOfDay: minute,
        instant: instant,
        isHalfOfDayAssumed: time.isAssumed,
        isDateImplied: true,
      );
    }
    // "Tonight at 1" follows the day it is named with; "5 January 3am" is on
    // the calendar date itself, which is the end of the logical day before.
    final isSmall = minute < day.startHour * 60;
    // "Tomorrow 3am", typed at 1:30, is not an hour and a half away.
    final isPastMidnight = date.isRelative && now.hour < day.startHour;
    final isOnCalendarDate = isSmall && !date.isToday && !time.isNight && !isPastMidnight;
    final logical = isOnCalendarDate ? date.date.previous : date.date;
    return QuickAddMoment(
      date: logical,
      minuteOfDay: minute,
      instant: instantIn(logical, minute),
      isHalfOfDayAssumed: time.isAssumed,
    );
  }

  QuickAddMoment? _untimed(DateFinding? date, TimeMark? part) {
    if (part == null) return date == null ? null : QuickAddMoment(date: date.date);
    final minute = part.part.hour * 60;
    if (date == null) {
      final instant = _nextAt(minute);
      return QuickAddMoment(
        date: day.dateOf(instant),
        minuteOfDay: minute,
        instant: instant,
        isApproximate: true,
        isDateImplied: true,
      );
    }
    final instant = instantIn(date.date, minute);
    // "Tonight", typed late at night: the stand-in hour has gone.
    if (date.isToday && !instant.isAfter(now)) return QuickAddMoment(date: date.date);
    return QuickAddMoment(
      date: date.date,
      minuteOfDay: minute,
      instant: instant,
      isApproximate: true,
    );
  }

  DateTime _nextAt(int minute) {
    DateTime on(int offset) =>
        DateTime(now.year, now.month, now.day + offset, minute ~/ 60, minute % 60);
    return on(0).isAfter(now) ? on(0) : on(1);
  }

  /// The moment [minutes] from now.
  QuickAddMoment after(int minutes) {
    final exact = now.add(Duration(minutes: minutes));
    final instant = DateTime(exact.year, exact.month, exact.day, exact.hour, exact.minute);
    return QuickAddMoment(
      date: day.dateOf(instant),
      minuteOfDay: instant.hour * 60 + instant.minute,
      instant: instant,
      isDateImplied: true,
    );
  }

  /// The first occurrence of [rule], from [date] or, without one, the first
  /// still to come, and the rule as counted in logical days from there.
  ///
  /// [rule] is as typed. "Every Friday at 3am" is in the small hours of the
  /// calendar Friday, which end the logical Thursday, so it comes back as a
  /// rule for Thursdays. [dayOfMonth] is the day in "the 1st of every month".
  ({QuickAddMoment start, Recurrence rule}) repeating(
    Recurrence rule, {
    DateFinding? date,
    SettledTime? time,
    TimeMark? part,
    int? dayOfMonth,
  }) {
    final minute = time?.minute ?? (part == null ? null : part.part.hour * 60);
    final isOnCalendarDate =
        time != null &&
        time.minute < day.startHour * 60 &&
        !time.isNight &&
        !(date?.isToday ?? false);
    LogicalDate logical(LogicalDate typed) => isOnCalendarDate ? typed.previous : typed;

    var first = _firstFrom(rule, date?.date ?? today, dayOfMonth);
    if (minute != null && date == null) {
      while (!instantIn(logical(first), minute).isAfter(now)) {
        first = _firstFrom(rule, first.next, dayOfMonth);
      }
    }
    final start = logical(first);
    return (
      start: QuickAddMoment(
        date: start,
        minuteOfDay: minute,
        instant: minute == null ? null : instantIn(start, minute),
        isApproximate: time == null && part != null,
        isHalfOfDayAssumed: time?.isAssumed ?? false,
        isDateImplied: date == null && dayOfMonth == null,
      ),
      rule: isOnCalendarDate ? rule.shiftedDays(-1) : rule,
    );
  }

  /// The first date on or after [from] at which [rule] can begin. "Every
  /// other Sunday" begins on the next Sunday, whichever week it is in.
  LogicalDate _firstFrom(Recurrence rule, LogicalDate from, int? dayOfMonth) {
    if (dayOfMonth != null) {
      // A short month has no 31st: go on to the next that has.
      for (var offset = 0; ; offset++) {
        final date = LogicalDate(from.year, from.month + offset, dayOfMonth);
        if (date.day == dayOfMonth && !date.isBefore(from)) return date;
      }
    }
    return rule.copyWith(interval: 1, until: null, count: null).next(from, from.previous)!;
  }

  /// The length of a range in minutes; one that ends at or before its start
  /// crosses midnight.
  static int rangeLength(int start, int end) {
    final length = (end - start) % _fullDay;
    return length == 0 ? _fullDay : length;
  }
}
