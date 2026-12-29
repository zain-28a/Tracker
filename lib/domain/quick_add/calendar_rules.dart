import '../../core/time/logical_day.dart';
import 'amount_rules.dart';
import 'quick_add_text.dart';
import 'quick_add_vocabulary.dart';
import 'weekday_vocabulary.dart';

/// Dates written with a day of the month: "5 January", «5 شهر 3»,
/// "2027-01-05", "25/12", "on the 15th".
mixin CalendarRules on LexemeReader, AmountRules {
  /// The logical date of now.
  LogicalDate get today;

  /// Whether a time of day starts at [i]. Provided by the time rules.
  bool timeStartsAt(int i);

  /// A dated phrase at [i].
  ///
  /// [isLed] says that "on", «يوم» or the like came before, which allows
  /// "the 15th". [isArabicLed] settles "5/1" as day first, and
  /// [isDayLed], for «يوم», allows «يوم 15 الساعة 4». [weekday] is a
  /// weekday typed right before; it picks between the two readings of "5/1".
  ({LogicalDate date, int end})? calendarDateAt(
    int i, {
    bool isLed = false,
    bool isArabicLed = false,
    bool isDayLed = false,
    int? weekday,
  }) {
    if (isLabelled(i)) return null;
    return _isoDate(i) ??
        _slashDate(i, isLed: isLed, isDayFirst: isArabicLed, weekday: weekday) ??
        _dayThenMonth(i) ??
        _monthThenDay(i) ??
        _dayOfMonth(i, isLed: isLed, isDayLed: isDayLed, isAfterWeekday: weekday != null);
  }

  /// The date, or `null` when it does not exist or, with a [year], is past.
  /// Without a year it is the next such date, today included.
  LogicalDate? _resolve(int day, int month, int? year) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    if (year != null) {
      final date = LogicalDate(year, month, day);
      return date.day == day && !date.isBefore(today) ? date : null;
    }
    // Eight years always hold a 29 February.
    for (var candidate = today.year; candidate <= today.year + 8; candidate++) {
      final date = LogicalDate(candidate, month, day);
      if (date.day == day && !date.isBefore(today)) return date;
    }
    return null;
  }

  int? _digits(int i, {int max = 2}) =>
      isNumber(i) && at(i).length <= max ? int.parse(at(i)) : null;

  int? _year(int i) {
    if (!isNumber(i) || at(i).length != 4) return null;
    final year = int.parse(at(i));
    return year >= 2000 && year < 2200 ? year : null;
  }

  ({LogicalDate date, int end})? _isoDate(int i) {
    final year = _year(i);
    final separator = at(i + 1);
    if (year == null || (separator != '-' && separator != '/') || at(i + 3) != separator) {
      return null;
    }
    final month = _digits(i + 2);
    final day = _digits(i + 4);
    if (month == null || day == null || !_isTight(i, i + 5)) return null;
    final date = _resolve(day, month, year);
    return date == null ? null : (date: date, end: i + 5);
  }

  bool _isTight(int from, int end) {
    for (var i = from + 1; i < end; i++) {
      if (!isGlued(i)) return false;
    }
    return true;
  }

  ({LogicalDate date, int end})? _slashDate(
    int i, {
    required bool isLed,
    required bool isDayFirst,
    int? weekday,
  }) {
    final a = _digits(i);
    final separator = at(i + 1);
    final b = _digits(i + 2);
    if (a == null || b == null || !const <String>{'/', '-', '.'}.contains(separator)) return null;
    var end = i + 3;
    int? year;
    if (at(end) == separator && isGlued(end)) {
      year = _year(end + 1);
      if (year == null) return null;
      end += 2;
    }
    if (!_isTight(i, end)) return null;
    // "10-12" and "5.1" are ranges and numbers unless a year follows.
    if (separator != '/' && year == null) return null;
    // Round the clock, a screen shape.
    if (!isLed && year == null && ((a == 24 && b == 7) || (a == 16 && b == 9))) return null;

    final dayFirst = _resolve(a, b, year);
    final monthFirst = _resolve(b, a, year);
    LogicalDate? date;
    if (isDayFirst) {
      date = dayFirst;
    } else if (weekday != null) {
      final readings = <LogicalDate>{?dayFirst, ?monthFirst}.where((d) => d.weekday == weekday);
      date = readings.length == 1 ? readings.single : null;
    } else if (a > 12 || b > 12) {
      date = dayFirst ?? monthFirst;
    } else if (a == b && (isLed || year != null)) {
      date = dayFirst;
    }
    return date == null ? null : (date: date, end: end);
  }

  static const Map<String, int> _ordinalDays = <String, int>{
    'first': 1, 'second': 2, 'third': 3, 'fourth': 4, 'fifth': 5, 'tenth': 10, //
  };

  static const Set<String> _suffixes = <String>{'st', 'nd', 'rd', 'th'};

  /// A day number, perhaps with its English suffix.
  ({int value, int end, bool isOrdinal})? dayNumber(int i) {
    final ordinal = _ordinalDays[at(i)];
    if (ordinal != null) return (value: ordinal, end: i + 1, isOrdinal: true);
    final digits = _digits(i);
    if (digits == null) {
      final word = isNumber(i) ? null : smallNumbers[at(i)];
      return word == null ? null : (value: word, end: i + 1, isOrdinal: false);
    }
    if (_suffixes.contains(at(i + 1)) && isGlued(i + 1)) {
      return (value: digits, end: i + 2, isOrdinal: true);
    }
    return (value: digits, end: i + 1, isOrdinal: false);
  }

  ({LogicalDate date, int end})? _dayThenMonth(int i) {
    final start = at(i) == 'the' ? i + 1 : i;
    final day = dayNumber(start);
    if (day == null) return null;
    var next = day.end;
    if (at(next) == 'of' || at(next) == '-') next++;
    int? month;
    int end;
    final named = look(months, next);
    if (named != null) {
      // «أب» is a father; the month is «آب» or, typed in haste, «اب».
      if (at(next) == 'اب' && raw(next).startsWith('أ')) return null;
      if (at(next) == 'may' && at(next + 1) == 'be') return null;
      month = named.value;
      end = named.end;
    } else if (const <String>{'شهر', 'بشهر', 'لشهر'}.contains(at(next))) {
      final number = wholeNumber(next + 1);
      if (number == null) return null;
      month = number.value;
      end = number.end;
    } else {
      return null;
    }
    return _withYear(day.value, month, end);
  }

  ({LogicalDate date, int end})? _monthThenDay(int i) {
    final named = look(months, i);
    // Arabic never puts the month first.
    if (named == null || at(i).codeUnitAt(0) > 0x7F) return null;
    final start = at(named.end) == 'the' ? named.end + 1 : named.end;
    final day = isNumber(start) || at(start - 1) == 'the' ? dayNumber(start) : null;
    if (day == null) return null;
    // "March 3 km" and "May 5 people" count something; a date is followed
    // by a break, a time or a lower-case joining word.
    if (const <String>{'km', 'kg', 'people', 'items', 'times', '%'}.contains(at(day.end))) {
      return null;
    }
    return _withYear(day.value, named.value, day.end);
  }

  ({LogicalDate date, int end})? _withYear(int day, int month, int end) {
    final comma = at(end) == ',' ? end + 1 : end;
    final year = _year(comma);
    final date = _resolve(day, month, year);
    return date == null ? null : (date: date, end: year == null ? end : comma + 1);
  }

  static const Set<String> _ofTheMonth = <String>{
    'of the month', 'of this month', 'بالشهر', 'في الشهر', 'من الشهر', 'هالشهر', //
    'من هالشهر', 'من هذا الشهر', 'بهالشهر',
  };

  static const Set<String> _ofNextMonth = <String>{
    'of next month', 'من الشهر الجاي', 'من الشهر القادم', 'الشهر الجاي', 'الشهر القادم', //
    'بالشهر الجاي',
  };

  /// "the 15th", "15th of next month", «15 بالشهر».
  ({LogicalDate date, int end})? _dayOfMonth(
    int i, {
    required bool isLed,
    required bool isDayLed,
    required bool isAfterWeekday,
  }) {
    final hasArticle = at(i) == 'the';
    final day = dayNumber(hasArticle ? i + 1 : i);
    if (day == null || day.value < 1 || day.value > 31) return null;
    final nextMonth = skip(_ofNextMonth, day.end);
    if (nextMonth != null) {
      final date = LogicalDate(today.year, today.month + 1, day.value);
      return date.day == day.value ? (date: date, end: nextMonth) : null;
    }
    final month = skip(_ofTheMonth, day.end);
    if (month == null) {
      // "on the 15th" and "Sunday the 10th", but not "on the 15th floor" or
      // "on the second try".
      final isDate =
          day.isOrdinal &&
          isNumber(hasArticle ? i + 1 : i) &&
          (isAfterWeekday || (isLed && hasArticle));
      final isBroken = day.end >= length || _isBreak(day.end);
      // «يوم 15 الساعة 4» is a date; «يوم 15» alone may be day 15 of a plan.
      final isTimedDay = isDayLed && isNumber(i) && timeStartsAt(day.end);
      if (!(isDate && isBroken) && !isTimedDay) return null;
    }
    for (var offset = 0; offset <= 2; offset++) {
      final date = LogicalDate(today.year, today.month + offset, day.value);
      if (date.day == day.value && !date.isBefore(today)) {
        return (date: date, end: month ?? day.end);
      }
    }
    return null;
  }

  bool _isBreak(int i) =>
      !lexemes[i].isAlphanumeric ||
      isNumber(i) ||
      const <String>{'at', 'for', 'with', 'in', 'from', 'and', 'by', 'before'}.contains(at(i));

  /// The first day of next week or month, the last of this month, or a
  /// number of days, weeks or months from now.
  ({LogicalDate date, int end})? periodAt(int i) {
    final week = skip(nextWeekWords, i);
    if (week != null) return (date: startOfNextWeek, end: week);
    final month = skip(nextMonthWords, i);
    if (month != null) {
      // "next month on the 3rd", «الشهر الجاي يوم 5».
      final on = skip(const <String>{'on the', 'the', 'يوم', 'بيوم'}, month);
      final day = on == null ? null : dayNumber(on);
      final date = LogicalDate(today.year, today.month + 1, day?.value ?? 1);
      return day != null && date.day == day.value
          ? (date: date, end: day.end)
          : (date: LogicalDate(today.year, today.month + 1, 1), end: month);
    }
    const monthEnds = <String>{
      'end of the month', 'end of month', 'the end of the month', 'اخر الشهر', 'نهايه الشهر', //
      'باخر الشهر', 'بنهايه الشهر',
    };
    final last = skip(monthEnds, i);
    if (last != null) {
      if (skip(comingWords, last) != null) {
        return (date: LogicalDate(today.year, today.month + 2, 0), end: last + 1);
      }
      return (date: LogicalDate(today.year, today.month + 1, 0), end: last);
    }
    return _distance(i);
  }

  /// The Sunday (or whichever day weeks start on) after this week.
  LogicalDate get startOfNextWeek {
    final offset = (today.weekday - kWeekStart) % DateTime.daysPerWeek;
    return today.addDays(DateTime.daysPerWeek - offset);
  }

  static const Map<String, (int, int)> _units = <String, (int, int)>{
    // Days and months per unit.
    'day': (1, 0), 'days': (1, 0), 'week': (7, 0), 'weeks': (7, 0), //
    'month': (0, 1), 'months': (0, 1),
    'يوم': (1, 0), 'ايام': (1, 0), 'اسبوع': (7, 0), 'اسابيع': (7, 0), 'شهر': (0, 1),
    'اشهر': (0, 1), 'شهور': (0, 1), 'تشهر': (0, 1), 'تيام': (1, 0),
  };

  static const Map<String, (int, int)> _duals = <String, (int, int)>{
    'يومين': (2, 0), 'اسبوعين': (14, 0), 'جمعتين': (14, 0), 'شهرين': (0, 2), //
  };

  ({LogicalDate date, int end})? _distance(int i) {
    final lead = skip(const <String>{'in', 'بعد', 'عقب'}, i);
    final from = lead ?? i;
    final measured = _daysAndMonths(from);
    if (measured == null) return null;
    var end = measured.end;
    final fromNow = skip(const <String>{
      'from now',
      'from today',
      'من اليوم',
      'من الان',
      'من هلق',
    }, end);
    if (lead == null && fromNow == null) return null;
    end = fromNow ?? end;
    // «بعد يوم طويل», «بعد شهر من الإجازة»: one unit needs a clear end.
    if (fromNow == null) {
      if (at(end) == 'من' || at(end) == 'of') return null;
      if (measured.isSingle && end < length && !_isBreak(end)) return null;
    }
    final moved = LogicalDate(today.year, today.month + measured.months, 1);
    final lastDay = LogicalDate(moved.year, moved.month + 1, 0).day;
    final day = today.day < lastDay ? today.day : lastDay;
    return (date: LogicalDate(moved.year, moved.month, day).addDays(measured.days), end: end);
  }

  /// "3 days", "a week", «يومين», «أسبوع».
  ({int days, int months, int end, bool isSingle})? _daysAndMonths(int i) {
    final dual = _duals[at(i)];
    if (dual != null) return (days: dual.$1, months: dual.$2, end: i + 1, isSingle: false);
    final hasArticle = at(i) == 'a';
    final number = hasArticle ? (value: 1, end: i + 1) : wholeNumber(i);
    final unit = _units[at(number?.end ?? i)];
    if (unit == null || (number == null && at(i).codeUnitAt(0) < 0x80)) return null;
    final count = number?.value ?? 1;
    if (count < 1 || count > 366) return null;
    return (
      days: unit.$1 * count,
      months: unit.$2 * count,
      end: (number?.end ?? i) + 1,
      isSingle: number == null || hasArticle,
    );
  }
}
