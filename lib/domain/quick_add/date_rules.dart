import '../../core/time/logical_day.dart';
import 'amount_rules.dart';
import 'calendar_rules.dart';
import 'findings.dart';
import 'quick_add_text.dart';
import 'quick_add_vocabulary.dart';
import 'weekday_vocabulary.dart';

/// A weekday name as found in the text.
typedef WeekdayWord = ({int weekday, int end, bool isAmbiguous, bool isThis});

/// Dates: relative words, weekday names and everything in [CalendarRules],
/// with the words that lead into them and a part of the day after them.
mixin DateRules on LexemeReader, AmountRules, CalendarRules {
  static const Set<String> _englishLeads = <String>{
    'on',
    'starting',
    'starting on',
    'starting from',
  };
  static const Set<String> _arabicLeads = <String>{
    'يوم', 'نهار', 'في يوم', 'بيوم', 'ليوم', 'بنهار', 'لنهار', 'ويوم', 'في', 'ب', 'ل', 'بتاريخ', //
    'تاريخ', 'في تاريخ', 'لتاريخ', 'ابتداء من', 'ابتداءا من', 'بدءا من', 'اعتبارا من', 'من',
    'من يوم', 'ابتداء من يوم', 'من تاريخ',
  };

  /// Leads that make the next word a day beyond doubt.
  static const Set<String> _dayLeads = <String>{
    'يوم', 'نهار', 'في يوم', 'بيوم', 'ليوم', 'بنهار', 'لنهار', 'ويوم', 'من يوم', 'ابتداء من يوم', //
  };

  /// The date phrase at [i]: a [DateFinding], a [PlainFinding] for one that
  /// only looks like a date, or `null`.
  Finding? dateAt(int i) {
    final tonight = look(partsOfToday, i);
    if (tonight != null) {
      return DateFinding(i, tonight.end, date: today, mark: tonight.value, isToday: true);
    }
    final opening = look(partsBeforeDate, i);
    if (opening != null) {
      final rest = _ledDate(opening.end);
      if (rest is DateFinding && rest.mark == null) {
        return rest.copyWith(first: i, mark: opening.value, isClear: true);
      }
    }
    final date = _ledDate(i);
    if (date is! DateFinding) return date;
    final part = look(partsAfterDate, date.end);
    return part == null ? date : date.copyWith(end: part.end, mark: part.value, isClear: true);
  }

  Finding? _ledDate(int i) {
    final englishLead = skip(_englishLeads, i);
    if (englishLead != null) return _core(i, englishLead, isLed: true, isArabicLed: false);
    final arabicLead = skip(_arabicLeads, i);
    if (arabicLead != null) {
      final phrase = <String>[for (var j = i; j < arabicLead; j++) at(j)].join(' ');
      final isDay = _dayLeads.contains(phrase);
      final found = _core(i, arabicLead, isLed: true, isArabicLed: true, isDayLed: isDay);
      if (found != null) return found;
      // «يوم غد» and «من بعد بكرا» start with a lead that is part of them.
    }
    return _core(i, i, isLed: false, isArabicLed: false);
  }

  Finding? _core(
    int first,
    int i, {
    required bool isLed,
    required bool isArabicLed,
    bool isDayLed = false,
  }) {
    final relative = _relativeDay(first, i);
    if (relative != null) return relative;
    final weekday = _weekdayDate(first, i, isLed: isLed, isDayLed: isDayLed);
    if (weekday != null) return weekday;
    final period = periodAt(i);
    if (period != null) {
      // «الأسبوع الجاي يوم الخميس».
      if (period.date == startOfNextWeek && skip(nextWeekWords, i) != null) {
        final dayAt = skip(_dayLeads, period.end) ?? period.end;
        final day = weekdayWord(dayAt);
        if (day != null) return DateFinding(first, day.end, date: _inNextWeek(day.weekday));
      }
      return DateFinding(first, period.end, date: period.date);
    }
    final calendar = calendarDateAt(i, isLed: isLed, isArabicLed: isArabicLed, isDayLed: isDayLed);
    if (calendar == null) return null;
    return DateFinding(first, calendar.end, date: calendar.date);
  }

  /// "today", «بكرا», "the day after tomorrow", with «و» or «ل» in front.
  Finding? _relativeDay(int first, int i) {
    var days = 0;
    var end = _skipWithPrefix(dayAfterTomorrowWords, i);
    if (end != null) {
      days = 2;
    } else {
      end = _skipWithPrefix(tomorrowWords, i);
      if (end != null) days = 1;
    }
    end ??= _skipWithPrefix(todayWords, i);
    if (end == null) return null;
    if (days == 0) {
      final after = skip(notAfterToday, end);
      if (after != null) return PlainFinding(first, after);
      // «اليوم 3» is day three of something, unless the number is an hour.
      if (at(i) == 'اليوم' && isNumber(end) && !timeStartsAt(end)) {
        final calendar = calendarDateAt(end);
        if (calendar == null) return PlainFinding(first, end + 1);
      }
    }
    final date = today.addDays(days);
    // «غدا» without its tanween is also how "lunch" is written.
    final isLunchToo = at(i) == 'غدا' && end == i + 1 && !raw(i).contains('\u064B');
    final agreed = _agreeing(end, date) ?? end;
    return DateFinding(
      first,
      agreed,
      date: date,
      isToday: days == 0,
      isRelative: days > 0,
      isClear: !isLunchToo || agreed != end,
      mayBeLunch: isLunchToo && agreed == end,
    );
  }

  int? _skipWithPrefix(Set<String> phrases, int i) {
    final plain = skip(phrases, i);
    if (plain != null) return plain;
    final word = at(i);
    for (final prefix in const <String>['ول', 'و', 'ل']) {
      if (!word.startsWith(prefix) || word.length <= prefix.length) continue;
      final rest = word.substring(prefix.length);
      if (phrases.contains(rest)) return i + 1;
      final phrase = '$rest ${at(i + 1)}';
      if (phrases.contains(phrase)) return i + 2;
    }
    return null;
  }

  /// The end of a second phrase right after [end] that names the same
  /// [date]: "Monday, 4 January", «بكرا الثلاثاء».
  int? _agreeing(int end, LogicalDate date) {
    final comma = at(end) == ',' ? end + 1 : end;
    final start = skip(_dayLeads, comma) ?? comma;
    final weekday = weekdayWord(start);
    if (weekday != null && weekday.weekday == date.weekday) {
      return _agreeing(weekday.end, date) ?? weekday.end;
    }
    final calendar = calendarDateAt(start, weekday: date.weekday);
    return calendar != null && calendar.date == date ? calendar.end : null;
  }

  static final RegExp _arabicWeekday = RegExp(r'^(و)?(هال|عال|بال|لل|ال)?(.+)$');

  /// The weekday name at [i]. [allowBare] accepts Arabic names without
  /// «ال», which are also first names («خميس», «جمعة»); only «كل» allows it.
  WeekdayWord? weekdayWord(int i, {bool allowBare = false}) {
    if (i >= length) return null;
    final word = at(i);
    final english = englishWeekdays[word];
    if (english != null) return (weekday: english, end: i + 1, isAmbiguous: false, isThis: false);
    final short = ambiguousEnglishWeekdays[word];
    if (short != null) return (weekday: short, end: i + 1, isAmbiguous: true, isThis: false);
    final match = _arabicWeekday.firstMatch(word);
    if (match == null) return null;
    final name = match[3]!;
    final weekday = arabicWeekdays[name];
    if (weekday == null || (match[2] == null && !allowBare)) return null;
    final isThis = match[2] == 'هال';
    // «للحد من» is "to limit"; «عالحد» and «بالحد» are no better.
    final isAmbiguous = ambiguousArabicWeekdays.contains(name) && match[2] != null && !isThis;
    return (weekday: weekday, end: i + 1, isAmbiguous: isAmbiguous, isThis: isThis);
  }

  /// The next [weekday] after today, as the date of the lexemes from [first]
  /// up to [end].
  DateFinding coming(int first, int end, int weekday) =>
      DateFinding(first, end, date: _coming(weekday));

  LogicalDate _coming(int weekday, {bool includeToday = false}) {
    final days = (weekday - today.weekday) % DateTime.daysPerWeek;
    return today.addDays(days == 0 && !includeToday ? DateTime.daysPerWeek : days);
  }

  LogicalDate _inNextWeek(int weekday) =>
      startOfNextWeek.addDays((weekday - kWeekStart) % DateTime.daysPerWeek);

  Finding? _weekdayDate(int first, int i, {required bool isLed, required bool isDayLed}) {
    final isNext = at(i) == 'next';
    final isThis = const <String>{'this', 'coming', 'هذا', 'هاد'}.contains(at(i));
    final start = isNext || isThis ? i + 1 : i;
    final word = weekdayWord(start);
    if (word == null) return null;
    final end = word.end;
    final isEnglish = at(start).codeUnitAt(0) < 0x80;

    final past = skip(pastWords, end);
    if (past != null || at(i - 1) == 'last') return PlainFinding(first, past ?? end);
    final name = skip(notAfterWeekday, end);
    if (name != null) return PlainFinding(first, name);

    if (isNext) return DateFinding(first, end, date: _inNextWeek(word.weekday));
    final nextWeek = skip(nextWeekWords, end);
    if (nextWeek != null) return DateFinding(first, nextWeek, date: _inNextWeek(word.weekday));
    final thisWeek = skip(thisWeekWords, end);
    if (thisWeek != null || isThis || word.isThis) {
      return DateFinding(first, thisWeek ?? end, date: _coming(word.weekday, includeToday: true));
    }
    final afterComing = skip(afterComingWords, end);
    if (afterComing != null) {
      return DateFinding(first, afterComing, date: _coming(word.weekday).addDays(7));
    }
    final coming = skip(comingWords, end);
    if (coming != null) return DateFinding(first, coming, date: _coming(word.weekday));

    // An explicit date after the name decides, if the two agree.
    final comma = at(end) == ',' || at(end) == '-' ? end + 1 : end;
    final calendar = calendarDateAt(comma, weekday: word.weekday);
    if (calendar != null) {
      return calendar.date.weekday == word.weekday
          ? DateFinding(first, calendar.end, date: calendar.date)
          : PlainFinding(first, end);
    }

    final isStrong = isEnglish ? isLed : isDayLed;
    if (!isStrong) {
      if (notBeforeWeekday.contains(at(first - 1))) return PlainFinding(first, end);
      if (word.isAmbiguous && !_isSettled(start, end, isEnglish: isEnglish)) return null;
    }
    return DateFinding(first, end, date: _coming(word.weekday), isClear: isStrong);
  }

  /// Whether what surrounds a doubtful weekday name shows that it is one.
  bool _isSettled(int i, int end, {required bool isEnglish}) {
    if (look(partsAfterDate, end) != null || timeStartsAt(end)) return true;
    // «التنين» at either end of the line is the spoken Monday.
    return !isEnglish && at(i).endsWith('التنين') && (end == length || i == 0);
  }
}
