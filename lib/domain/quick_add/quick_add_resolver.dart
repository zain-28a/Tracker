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
    final isOnCalendarDate = isSmall && !date.isToday && !time.isNight;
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

  /// The first occurrence of [rule], from [date] or, without one, from now.
  QuickAddMoment firstOccurrence(
    Recurrence rule, {
    DateFinding? date,
    SettledTime? time,
    TimeMark? part,
  }) {
    final endless = rule.copyWith(until: null, count: null);
    final from = date?.date ?? today;
    var first = endless.next(from, from.previous)!;
    final minute = time?.minute ?? (part == null ? null : part.part.hour * 60);
    if (minute != null && date == null && !instantIn(first, minute).isAfter(now)) {
      first = endless.next(from, first)!;
    }
    return QuickAddMoment(
      date: first,
      minuteOfDay: minute,
      instant: minute == null ? null : instantIn(first, minute),
      isApproximate: time == null && part != null,
      isHalfOfDayAssumed: time?.isAssumed ?? false,
      isDateImplied: date == null,
    );
  }

  /// The length of a range in minutes; one that ends at or before its start
  /// crosses midnight.
  static int rangeLength(int start, int end) {
    final length = (end - start) % _fullDay;
    return length == 0 ? _fullDay : length;
  }
}
