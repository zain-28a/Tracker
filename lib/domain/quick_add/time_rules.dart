import 'amount_rules.dart';
import 'calendar_rules.dart';
import 'date_rules.dart';
import 'findings.dart';
import 'quick_add_text.dart';
import 'quick_add_vocabulary.dart';
import 'weekday_vocabulary.dart';

/// How sure the words before an hour make it.
enum _Lead {
  /// Nothing before it.
  none,

  /// "from", «من»: an hour only if something else says so.
  open,

  /// «ع 5»: an hour if the phrase ends there.
  short,

  /// "at", «الساعة».
  strong,
}

/// [hasFraction] is for minutes in words: «4 ونص».
typedef _Clock = ({ClockTime time, int end, bool isColon, bool hasFraction});

/// Times of day. A bare number is never one: it takes "at", «الساعة», a
/// part of the day, am or pm, or the form 6:30.
mixin TimeRules on LexemeReader, AmountRules, CalendarRules, DateRules {
  static const Map<String, _Lead> _leads = <String, _Lead>{
    'at': _Lead.strong, '@': _Lead.strong, 'at about': _Lead.strong, //
    'at around': _Lead.strong, 'from': _Lead.open, 'between': _Lead.open,
    'الساعه': _Lead.strong, 'عالساعه': _Lead.strong, 'بالساعه': _Lead.strong,
    'والساعه': _Lead.strong, 'للساعه': _Lead.strong, 'في الساعه': _Lead.strong,
    'علي الساعه': _Lead.strong, 'ع الساعه': _Lead.strong, 'من الساعه': _Lead.strong,
    'حوالي الساعه': _Lead.strong, 'بين الساعه': _Lead.strong, 'من ساعه': _Lead.strong,
    'ساعه': _Lead.short, 'ع': _Lead.short, 'عال': _Lead.short, 'ع ال': _Lead.short,
    'علي ال': _Lead.short, 'من': _Lead.open, 'بين': _Lead.open, 'في': _Lead.open,
  };

  static const Set<String> _joins = <String>{
    '-', 'to', 'till', 'until', 'ل', 'لل', 'الي', 'حتي', 'لحد', 'للساعه', 'الي الساعه', //
    'حتي الساعه', 'لحد الساعه', 'لساعه',
  };

  /// Words that settle an hour typed before them: "8 tonight".
  static const Set<String> _tonight = <String>{'tonight', 'الليله', 'هالليله'};

  static const Set<String> _notBeforeAt = <String>{'look', 'looking', 'good', 'bad', 'great'};

  static const Set<String> _determiners = <String>{'the', 'my', 'our', 'your', 'his', 'her'};

  /// What an hour after "at" is not followed by.
  static const Set<String> _counted = <String>{
    'km', 'kg', 'percent', r'$', '€', '£', 'x', 'dollars', 'usd', 'mph', //
  };

  @override
  bool timeStartsAt(int i) => timeAt(i) is TimeFinding;

  /// The time phrase at [i].
  Finding? timeAt(int i) {
    final named = _namedTime(i);
    if (named != null) return named;
    final leading = look(_leads, i);
    var lead = leading?.value ?? _Lead.none;
    final from = leading?.end ?? i;
    if (_notBeforeAt.contains(at(i - 1))) lead = _Lead.open;

    final spoken = _spokenEnglish(from, isLed: lead == _Lead.strong);
    if (spoken != null) return TimeFinding(i, spoken.end, start: spoken.time);

    final first = _clock(from, lead);
    if (first == null) return null;
    if (leading == null && _joinedHour(at(i)) != null) lead = _Lead.short;
    final range = _range(i, first, lead);
    if (range != null) return range;
    if (!_isTime(from, first, lead)) return null;
    // "the 3pm meeting" names a meeting.
    if (lead == _Lead.none && _determiners.contains(at(i - 1))) return PlainFinding(i, first.end);
    return TimeFinding(
      i,
      first.end,
      start: first.time,
      isClear: lead != _Lead.none || first.time.mark != null || first.time.is24Hour,
    );
  }

  bool _isTime(int from, _Clock clock, _Lead lead) {
    if (clock.time.mark != null) return true;
    // «سورة البقرة 2:55» is a verse.
    if (clock.isColon) return !isLabelled(from) && at(from - 2) != 'سوره';
    if (_tonight.contains(at(clock.end))) return true;
    // «الجمعة 10 ونص»: a half right after a day is a time, not a number.
    if (clock.hasFraction && _followsDay(from) && _isBreak(clock.end)) return true;
    if (at(clock.end - 1) == 'clock') return true;
    return switch (lead) {
      _Lead.strong => !_isCounting(clock.end),
      _Lead.short => _isBreak(clock.end),
      _Lead.open || _Lead.none => false,
    };
  }

  /// Whether the word before [i] ends the name of a day. It looks at that
  /// word only: the date rules ask the time rules in turn.
  bool _followsDay(int i) =>
      todayWords.contains(at(i - 1)) ||
      tomorrowWords.contains(at(i - 1)) ||
      comingWords.contains(at(i - 1)) ||
      (i > 0 && weekdayWord(i - 1) != null);

  /// "at 3 houses", "at 5%".
  bool _isCounting(int end) {
    final next = at(end);
    if (next == '%' || _counted.contains(next)) return true;
    return end < length &&
        next.length > 3 &&
        next.codeUnitAt(0) < 0x80 &&
        next.endsWith('s') &&
        !next.endsWith('ss') &&
        next != 'this' &&
        next != 'physics';
  }

  /// Whether the phrase that ends before [end] can stop there.
  bool _isBreak(int end) {
    if (end >= length || (!lexemes[end].isAlphanumeric && at(end) != '%')) return true;
    const joining = <String>{'مع', 'عند', 'في', 'لمده', 'بعد', 'قبل', 'with', 'for', 'in', 'on'};
    return joining.contains(at(end)) || dateAt(end) is DateFinding;
  }

  /// Midnight is the end of the day it is named with, as every night hour is.
  static const ClockTime midnight = ClockTime(0, 0, mark: TimeMark.night, is24Hour: true);

  static const Map<String, ClockTime> _names = <String, ClockTime>{
    'noon': ClockTime(12, 0, is24Hour: true), 'midday': ClockTime(12, 0, is24Hour: true), //
    'at noon': ClockTime(12, 0, is24Hour: true), 'at midday': ClockTime(12, 0, is24Hour: true),
    'at midnight': midnight,
    'منتصف الليل': midnight,
    'نص الليل': midnight, 'عند منتصف الليل': midnight,
    'بنص الليل': midnight,
  };

  Finding? _namedTime(int i) {
    final named = look(_names, i);
    return named == null ? null : TimeFinding(i, named.end, start: named.value);
  }

  /// "half past six", "quarter to 7pm", "at ten to eight".
  ({ClockTime time, int end})? _spokenEnglish(int i, {required bool isLed}) {
    const spoken = <String, int>{
      'half past': 30, 'quarter past': 15, 'a quarter past': 15, 'quarter after': 15, //
      'quarter to': -15, 'a quarter to': -15,
    };
    int? offset;
    var from = i;
    final phrase = look(spoken, i);
    if (phrase != null) {
      offset = phrase.value;
      from = phrase.end;
    } else if (isLed) {
      final minutes = wholeNumber(i);
      if (minutes == null || !const <int>{5, 10, 20, 25}.contains(minutes.value)) return null;
      if (at(minutes.end) == 'past') offset = minutes.value;
      if (at(minutes.end) == 'to') offset = -minutes.value;
      from = minutes.end + 1;
    }
    if (offset == null) return null;
    final hour = wholeNumber(from);
    if (hour == null || hour.value < 1 || hour.value > 12) return null;
    final mark = look(hourMarks, hour.end);
    return (time: _shifted(hour.value, offset, mark?.value), end: mark?.end ?? hour.end);
  }

  /// The clock hour [minutes] away from [hour] on a twelve-hour dial.
  ClockTime _shifted(int hour, int minutes, TimeMark? mark) {
    final total = hour * 60 + minutes;
    final shifted = total ~/ 60;
    return ClockTime(shifted == 0 ? 12 : shifted, total % 60, mark: mark, is24Hour: shifted > 12);
  }

  /// An hour with its minutes and mark at [i], before it is decided whether
  /// it is a time at all.
  _Clock? _clock(int i, _Lead lead) {
    final ordinal = look(ordinalHours, i);
    if (ordinal != null) return _wordClock(i, ordinal.value, ordinal.end, lead);
    if (!isNumber(i)) {
      final joined = lead == _Lead.none ? _joinedHour(at(i)) : null;
      if (joined != null) return _wordClock(i, joined, i + 1, _Lead.short);
      final word = look(smallNumbers, i);
      return word == null ? null : _wordClock(i, word.value, word.end, lead);
    }
    if (at(i).length > 2) return null;
    final hour = int.parse(at(i));
    if (hour > 23) return null;
    var end = i + 1;
    final separator = at(end);
    final hasMinutes =
        (separator == ':' || separator == '.') &&
        isGlued(end) &&
        isNumber(end + 1) &&
        isGlued(end + 1) &&
        at(end + 1).length == 2;
    if (!hasMinutes) {
      if (separator == ':' && isGlued(end) && isNumber(end + 1) && isGlued(end + 1)) return null;
      return _wordClock(i, hour, end, lead);
    }
    final minute = int.parse(at(end + 1));
    if (minute > 59) return null;
    end += 2;
    if (at(end) == ':' && isGlued(end)) return null;
    final mark = look(hourMarks, end);
    if (separator == '.' && mark == null && lead != _Lead.strong) return null;
    final time = _marked(hour, minute, mark?.value, isPadded: at(i).length == 2 && hour < 10);
    if (time == null) return null;
    return (time: time, end: mark?.end ?? end, isColon: true, hasFraction: false);
  }

  /// The hour in «عالتسعة», "at nine" in one word. «عالتلات» is Tuesday, so
  /// only the forms that count hours are taken.
  int? _joinedHour(String word) {
    if (!word.startsWith('عال')) return null;
    final name = word.substring(3);
    final isHour = name.endsWith('ه') || name.endsWith('عش') || name.endsWith('نتين');
    return isHour ? smallNumbers[name] : null;
  }

  _Clock? _wordClock(int i, int hour, int hourEnd, _Lead lead) {
    var end = hourEnd;
    var time = ClockTime(hour, 0);
    var hasFraction = false;
    final oclock = skip(const <String>{"o ' clock", 'oclock'}, end);
    if (oclock != null) {
      end = oclock;
    } else {
      final arabic = arabicMinutes(end);
      if (arabic.end != end && hour >= 1 && hour <= 12) {
        time = _shifted(hour, arabic.minutes, null);
        hasFraction = true;
        end = arabic.end;
      } else if (lead == _Lead.strong && !isNumber(end)) {
        final minutes = look(largerNumbers, end);
        if (minutes != null && minutes.value < 60) {
          time = ClockTime(hour, minutes.value);
          end = minutes.end;
        }
      }
    }
    final mark = look(hourMarks, end);
    if (mark == null) {
      final settled = _marked(time.hour, time.minute, null, isPadded: false);
      return settled == null
          ? null
          : (time: settled, end: end, isColon: false, hasFraction: hasFraction);
    }
    // «5 م» may be metres and "page 5 in the evening" a page.
    final isLetter = mark.end == end + 1 && at(end).length == 1 && at(end).codeUnitAt(0) > 0x7F;
    if (isLetter && lead != _Lead.strong && !_isBreak(mark.end)) return null;
    if (lead != _Lead.strong && !isGlued(end) && isLabelled(i)) return null;
    final marked = _marked(time.hour, time.minute, mark.value, isPadded: false);
    return marked == null
        ? null
        : (time: marked, end: mark.end, isColon: false, hasFraction: hasFraction);
  }

  ClockTime? _marked(int hour, int minute, TimeMark? mark, {required bool isPadded}) {
    if (mark != null && mark.apply(hour) == null) return null;
    return ClockTime(
      hour,
      minute,
      mark: mark,
      is24Hour: hour == 0 || hour > 12 || (isPadded && mark == null),
    );
  }

  /// "5 to 6pm", «من 5 لـ 7 المسا». One end must say that these are hours.
  TimeFinding? _range(int first, _Clock from, _Lead lead) {
    final word = at(first);
    final isBetween = word == 'between' || word == 'بين' || word == 'بين الساعه';
    final join =
        skip(_joins, from.end) ??
        (isBetween && const <String>{'and', 'و'}.contains(at(from.end)) ? from.end + 1 : null);
    // "at 3am until 5 January" ends with a date, not at five.
    if (join != null && calendarDateAt(join) != null) return null;
    _Clock? to;
    if (join != null) {
      to = _clock(join, _Lead.open);
    } else if (at(from.end).startsWith('ل')) {
      // «لسبعة».
      final hour = smallNumbers[at(from.end).substring(1)];
      if (hour != null) to = _wordClock(from.end, hour, from.end + 1, _Lead.open);
    }
    if (to == null) return null;
    final ends = <_Clock>[from, to];
    final saysHours =
        ends.any((c) => c.time.mark != null || c.isColon) ||
        // «من 3 لـ 4 ونص», if it does not count anything.
        (ends.any((c) => c.hasFraction) && _isBreak(to.end));
    if (!saysHours && lead != _Lead.strong) return null;
    final toIsBare = to.time.mark == null && !to.isColon;
    if (toIsBare && lead == _Lead.none && !_isBreak(to.end)) return null;
    if (toIsBare && _isCounting(to.end)) return null;
    return TimeFinding(first, to.end, start: from.time, until: to.time);
  }

  /// "in the evening", «بالليل», with no hour or date beside it.
  Finding? dayPartAt(int i) {
    final part = look(partsAlone, i);
    return part == null ? null : DayPartFinding(i, part.end, part.value);
  }
}
