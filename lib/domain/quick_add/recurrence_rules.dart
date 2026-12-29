import '../recurrence/recurrence.dart';
import 'amount_rules.dart';
import 'calendar_rules.dart';
import 'date_rules.dart';
import 'deadline_rules.dart';
import 'findings.dart';
import 'quick_add_text.dart';
import 'quick_add_vocabulary.dart';
import 'time_rules.dart';
import 'weekday_vocabulary.dart';

/// Repetitions.
mixin RecurrenceRules
    on LexemeReader, AmountRules, CalendarRules, DateRules, TimeRules, DeadlineRules {
  static const Set<String> _every = <String>{'every', 'each', 'كل', 'وكل'};

  static const Map<String, RecurrenceUnit> _units = <String, RecurrenceUnit>{
    'day': RecurrenceUnit.day, 'days': RecurrenceUnit.day, 'week': RecurrenceUnit.week, //
    'weeks': RecurrenceUnit.week, 'month': RecurrenceUnit.month, 'months': RecurrenceUnit.month,
    'year': RecurrenceUnit.year, 'years': RecurrenceUnit.year,
    'يوم': RecurrenceUnit.day, 'ايام': RecurrenceUnit.day, 'اسبوع': RecurrenceUnit.week,
    'اسابيع': RecurrenceUnit.week, 'شهر': RecurrenceUnit.month, 'اشهر': RecurrenceUnit.month,
    'شهور': RecurrenceUnit.month, 'سنه': RecurrenceUnit.year, 'سنين': RecurrenceUnit.year,
    'سنوات': RecurrenceUnit.year,
  };

  static const Map<String, RecurrenceUnit> _duals = <String, RecurrenceUnit>{
    'يومين': RecurrenceUnit.day, 'اسبوعين': RecurrenceUnit.week, 'جمعتين': RecurrenceUnit.week, //
    'شهرين': RecurrenceUnit.month, 'سنتين': RecurrenceUnit.year,
  };

  static const Map<String, TimeMark> _everyPart = <String, TimeMark>{
    'morning': TimeMark.morning, 'afternoon': TimeMark.afternoon, 'evening': TimeMark.evening, //
    'night': TimeMark.night, 'صباح': TimeMark.morning, 'صبح': TimeMark.morning,
    'مساء': TimeMark.evening, 'مسا': TimeMark.evening, 'ليله': TimeMark.night,
    'ليل': TimeMark.night, 'عصر': TimeMark.afternoon, 'فجر': TimeMark.dawn,
  };

  /// Adverbs. The English ones are adjectives too ("weekly report"), so
  /// they count only where nothing follows for them to describe.
  static const Map<String, RecurrenceUnit> _adverbs = <String, RecurrenceUnit>{
    'everyday': RecurrenceUnit.day, 'daily': RecurrenceUnit.day, 'weekly': RecurrenceUnit.week, //
    'monthly': RecurrenceUnit.month, 'yearly': RecurrenceUnit.year,
    'annually': RecurrenceUnit.year, 'يوميا': RecurrenceUnit.day, 'اسبوعيا': RecurrenceUnit.week,
    'شهريا': RecurrenceUnit.month, 'سنويا': RecurrenceUnit.year,
  };

  /// "every Monday and Thursday", «كل يومين», "daily", "on Mondays".
  Finding? recurrenceAt(int i) {
    final adverb = look(_adverbs, i);
    if (adverb != null) {
      if (at(i).codeUnitAt(0) < 0x80 && !_canStop(adverb.end)) return null;
      return _finish(i, adverb.end, Recurrence(unit: adverb.value));
    }
    final plural = _pluralDays(at(i) == 'on' ? i + 1 : i);
    if (plural != null) {
      if (at(i) != 'on' && !_canStop(plural.end)) return null;
      return _finish(i, plural.end, _weekly(plural.days));
    }
    const alternate = <String>{'يوم ايه ويوم لا', 'يوم اي ويوم لا', 'يوم ويوم لا'};
    final everyOther = skip(alternate, i);
    if (everyOther != null) {
      return _finish(i, everyOther, const Recurrence(unit: RecurrenceUnit.day, interval: 2));
    }
    final monthly = _dayOfEveryMonth(i);
    if (monthly != null) return monthly;
    final every = skip(_every, i);
    if (every == null) return null;
    final found = _afterEvery(i, every);
    if (found is! RecurrenceFinding) return found;
    // "3 times every week", «أول خميس من كل شهر»: more than the rule can say.
    const partOf = <String>{
      'times',
      'of',
      'once',
      'twice',
      'مرات',
      'مرتين',
      'مره',
      'من',
      'in',
      'اخر',
    };
    return partOf.contains(at(i - 1)) ? PlainFinding(i, found.end) : found;
  }

  static const Set<String> _dayLeads = <String>{
    'on', 'on the', 'the', 'يوم', 'بيوم', 'ليوم', 'في يوم', 'ب', 'بتاريخ', //
  };

  static const Set<String> _firstDays = <String>{
    'اول', 'باول', 'اول يوم', 'باول يوم', 'اول يوم من', 'باول يوم من', 'اول يوم ب', //
  };

  /// "the 1st of every month", «يوم 15 من كل شهر», «أول كل شهر».
  RecurrenceFinding? _dayOfEveryMonth(int i) {
    final int day;
    int every;
    final opening = skip(_firstDays, i);
    if (opening != null) {
      day = 1;
      every = opening;
    } else {
      final lead = skip(_dayLeads, i);
      final from = lead ?? i;
      final number = dayNumber(from);
      if (number == null || isLabelled(from) || !(isNumber(from) || number.isOrdinal)) return null;
      if (number.value < 1 || number.value > 31) return null;
      day = number.value;
      every = number.end;
      final hasLink = const <String>{'of', 'من'}.contains(at(every));
      if (hasLink) every++;
      if (!hasLink && (lead == null || at(i).codeUnitAt(0) < 0x80)) return null;
    }
    final unitAt = skip(_every, every);
    final found = unitAt == null ? null : _afterEvery(i, unitAt);
    if (found is! RecurrenceFinding || found.recurrence.unit != RecurrenceUnit.month) return null;
    return RecurrenceFinding(i, found.end, found.recurrence, mark: found.mark, dayOfMonth: day);
  }

  Finding? _afterEvery(int i, int from) {
    // "every 2 hours" is not a repetition by days; keep its hours out of the
    // duration.
    final hours = amount(from, isLed: true) ?? _bareHour(from);
    if (hours != null) return PlainFinding(i, hours.end);
    const ordinals = <String>{'first', 'last', 'third', 'fourth', 'اول', 'اخر', 'ثالث', 'رابع'};
    if (ordinals.contains(at(from))) {
      final day = weekdayWord(from + 1, allowBare: true);
      return day == null ? null : PlainFinding(i, day.end);
    }

    final part = _everyPart[at(from)];
    if (part != null) {
      return _finish(i, from + 1, const Recurrence(unit: RecurrenceUnit.day), mark: part);
    }
    final dual = _duals[at(from)];
    if (dual != null) return _finish(i, from + 1, Recurrence(unit: dual, interval: 2));

    // «كل يوم خميس» before «كل يوم».
    final days = _dayList(at(from) == 'يوم' ? from + 1 : from);
    if (days != null) return _finish(i, days.end, _weekly(days.days));

    // "every 1st of the month".
    final day = dayNumber(at(from) == 'the' ? from + 1 : from);
    if (day != null && day.isOrdinal && day.value >= 1 && day.value <= 31) {
      final month = skip(const <String>{'of the month', 'of month'}, day.end);
      if (month != null) {
        const rule = Recurrence(unit: RecurrenceUnit.month);
        return _finish(i, month, rule, dayOfMonth: day.value);
      }
    }

    var interval = 1;
    var unitAt = from;
    if (const <String>{'other', 'second', 'ثاني', 'تاني'}.contains(at(from))) {
      interval = 2;
      unitAt = from + 1;
      final other = _dayList(unitAt);
      if (other != null) return _finish(i, other.end, _weekly(other.days, interval: 2));
    } else {
      final number = wholeNumber(from);
      if (number != null) {
        interval = number.value;
        unitAt = number.end;
        const suffixes = <String>{'nd', 'rd', 'th', 'st'};
        if (isGlued(unitAt) && suffixes.contains(at(unitAt))) unitAt++;
      }
    }
    final unit = _units[at(unitAt)];
    if (unit == null || interval < 1 || interval > Recurrence.maxInterval) return null;
    var end = unitAt + 1;
    // «كل سنة وأنت سالم» is a greeting.
    if (at(end).startsWith('وانت')) return PlainFinding(i, end);
    var rule = Recurrence(unit: unit, interval: interval);
    if (unit == RecurrenceUnit.week) {
      final on = skip(const <String>{'on', 'يوم'}, end);
      final named = on == null ? null : _dayList(on);
      if (named != null) {
        rule = _weekly(named.days, interval: interval);
        end = named.end;
      }
    }
    if (unit == RecurrenceUnit.month) {
      // «كل شهر يوم 15»; "every month on the 15th" is a repetition and a date.
      final on = skip(const <String>{'يوم', 'بيوم', 'في يوم', 'بتاريخ'}, end);
      final day = on != null && isNumber(on) ? dayNumber(on) : null;
      if (day != null && day.value >= 1 && day.value <= 31 && canEnd(day.end)) {
        return _finish(i, day.end, rule, dayOfMonth: day.value);
      }
    }
    return _finish(i, end, rule);
  }

  ({int minutes, int end})? _bareHour(int i) =>
      hourUnits.contains(at(i)) || minuteUnits.contains(at(i)) ? (minutes: 60, end: i + 1) : null;

  Recurrence _weekly(Set<int> days, {int interval = 1}) =>
      Recurrence(unit: RecurrenceUnit.week, interval: interval, weekdays: days);

  /// "Mon, Wed and Fri", «أحد وثلاثاء», «الاثنين والخميس».
  ({Set<int> days, int end})? _dayList(int i) {
    // «كل واحد» is "each one"; the regular reading would be «وأحد».
    final first = at(i) == 'واحد' ? null : weekdayWord(i, allowBare: true);
    if (first == null) return null;
    final days = <int>{first.weekday};
    var end = first.end;
    while (true) {
      final joined = skip(andWords, end);
      var next = joined ?? end;
      if (joined == null && !at(next).startsWith('و')) break;
      next = skip(const <String>{'يوم', 'ويوم', 'كل', 'وكل', 'every', 'وكل يوم'}, next) ?? next;
      final day = weekdayWord(next, allowBare: true);
      if (day == null) break;
      days.add(day.weekday);
      end = day.end;
    }
    return (days: days, end: end);
  }

  /// "Mondays and Thursdays", «أيام الأحد والثلاثاء».
  ({Set<int> days, int end})? _pluralDays(int i) {
    if (at(i) == 'ايام') return _dayList(i + 1);
    final days = <int>{};
    int? end;
    var next = i;
    while (pluralWeekdays[at(next)] != null) {
      days.add(pluralWeekdays[at(next)]!);
      end = next + 1;
      next = skip(andWords, end) ?? length;
    }
    return end == null ? null : (days: days, end: end);
  }

  /// Whether a phrase can stop before [end], because nothing there could be
  /// the noun it describes.
  bool _canStop(int end) {
    if (end >= length || !lexemes[end].isAlphanumeric) return true;
    const joining = <String>{
      'at',
      'for',
      'on',
      'in',
      'with',
      'until',
      'till',
      'from',
      'by',
      'starting',
    };
    if (joining.contains(at(end))) return true;
    return timeStartsAt(end) || dateAt(end) is DateFinding || durationAt(end) is DurationFinding;
  }

  /// Adds a part of the day and an end typed right after the rule.
  Finding _finish(int first, int end, Recurrence rule, {TimeMark? mark, int? dayOfMonth}) {
    var last = end;
    var part = mark;
    if (part == null) {
      final after = look(partsAfterDate, last);
      if (after != null) {
        part = after.value;
        last = after.end;
      }
    }
    final until = deadlineAt(last);
    if (until is UntilFinding) {
      return RecurrenceFinding(
        first,
        until.withoutTime.end,
        rule.copyWith(until: until.date),
        mark: part,
        dayOfMonth: dayOfMonth,
      );
    }
    final times = _times(last);
    if (times != null) {
      return RecurrenceFinding(
        first,
        times.end,
        rule.copyWith(count: times.count),
        mark: part,
        dayOfMonth: dayOfMonth,
      );
    }
    return RecurrenceFinding(first, last, rule, mark: part, dayOfMonth: dayOfMonth);
  }

  /// "10 times", «5 مرات», «مرتين».
  ({int count, int end})? _times(int i) {
    final from = skip(const <String>{'for', ',', 'لمده'}, i) ?? i;
    if (at(from) == 'مرتين') return (count: 2, end: from + 1);
    final number = wholeNumber(from);
    if (number == null || number.value < 1) return null;
    if (!const <String>{'times', 'مرات', 'مره'}.contains(at(number.end))) return null;
    return (count: number.value, end: number.end + 1);
  }
}
