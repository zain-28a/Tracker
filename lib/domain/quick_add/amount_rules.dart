import 'findings.dart';
import 'quick_add_text.dart';
import 'quick_add_vocabulary.dart';

/// Numbers and lengths of time.
mixin AmountRules on LexemeReader {
  /// A whole number at [i], in digits or words. Large numbers written in
  /// digits are refused.
  ({int value, int end})? wholeNumber(int i) {
    if (isNumber(i)) {
      final text = at(i);
      return text.length > 4 ? null : (value: int.parse(text), end: i + 1);
    }
    final found = look(largerNumbers, i) ?? look(smallNumbers, i);
    if (found == null) return null;
    final tens = arabicTens[at(found.end)];
    if (found.value < 10 && tens != null) return (value: found.value + tens, end: found.end + 1);
    // «خمس و أربعين», with the conjunction apart.
    final apart = at(found.end) == 'و' ? arabicTens['و${at(found.end + 1)}'] : null;
    if (found.value < 10 && apart != null) return (value: found.value + apart, end: found.end + 2);
    return found;
  }

  /// Whether the number at [i] is the label of the noun before it: "page 5".
  bool isLabelled(int i) =>
      numberedThings.contains(at(i - 1)) ||
      (at(i - 1) == '.' && numberedThings.contains(at(i - 2)));

  /// Minutes added to or taken from an hour in Arabic: «ونص», «إلا ربع»,
  /// «وعشر دقايق», one after another. [end] is [i] when there are none.
  ({int minutes, int end}) arabicMinutes(int i) {
    var minutes = 0;
    var end = i;
    while (true) {
      final step = _arabicMinuteStep(end);
      if (step == null) return (minutes: minutes, end: end);
      minutes += step.minutes;
      end = step.end;
    }
  }

  ({int minutes, int end})? _arabicMinuteStep(int i) {
    final word = at(i);
    if (word == 'الا') {
      final fraction = hourFractions[at(i + 1)];
      if (fraction != null && fraction < 30) return (minutes: -fraction, end: i + 2);
      final number = wholeNumber(i + 1);
      if (number == null || number.value > 29) return null;
      return (minutes: -number.value, end: skip(minuteUnits, number.end) ?? number.end);
    }
    if (!word.startsWith('و')) return null;
    final apart = word == 'و';
    var rest = apart ? at(i + 1) : word.substring(1);
    final end = apart ? i + 2 : i + 1;
    if (rest.startsWith('ال')) rest = rest.substring(2);
    final fraction = hourFractions[rest];
    if (fraction != null) return (minutes: fraction, end: end);
    if (apart && isNumber(i + 1)) {
      final value = wholeNumber(i + 1)!.value;
      final unit = skip(minuteUnits, i + 2);
      return value < 1 || value > 59 || unit == null ? null : (minutes: value, end: unit);
    }
    final value = smallNumbers[rest] ?? largerNumbers[rest];
    if (value == null || value > 59) return null;
    final unit = skip(minuteUnits, end);
    // Without «دقيقة» only the round steps people say: «وخمسة», «وعشرة».
    if (unit == null && value % 5 != 0) return null;
    return (minutes: value, end: unit ?? end);
  }

  /// A length of time at [i].
  ///
  /// [isLed] says that a word such as "for" or «لمدة» came before, which
  /// allows forms that are too vague alone: «ساعة» (also a watch) and "30m"
  /// (also metres).
  ({int minutes, int end})? amount(int i, {required bool isLed}) {
    final found = _englishPhrase(i) ?? _arabicPhrase(i, isLed: isLed) ?? _counted(i, isLed: isLed);
    if (found == null || found.minutes < 1 || found.minutes > 24 * 60) return null;
    return found;
  }

  ({int minutes, int end})? _englishPhrase(int i) {
    const halves = <String>{
      'half an hour', 'half hour', 'a half hour', 'half - hour', 'half a hour', //
    };
    const quarters = <String>{'quarter of an hour', 'a quarter of an hour', 'quarter hour'};
    final half = skip(halves, i);
    if (half != null) return (minutes: 30, end: half);
    final quarter = skip(quarters, i);
    if (quarter != null) return (minutes: 15, end: quarter);
    final whole = skip(const <String>{'an hour', 'a hour', 'one hour'}, i);
    if (whole == null) return null;
    final more = skip(const <String>{'and a half'}, whole);
    if (more != null) return (minutes: 90, end: more);
    final tail = _minutesTail(whole, needsUnit: true);
    return (minutes: 60 + (tail?.minutes ?? 0), end: tail?.end ?? whole);
  }

  ({int minutes, int end})? _arabicPhrase(int i, {required bool isLed}) {
    final fraction = const <String, int>{
      'نص': 30,
      'نصف': 30,
      'ربع': 15,
      'ثلث': 20,
      'تلت': 20,
    }[at(i)];
    if (fraction != null && at(i + 1) == 'ساعه') return (minutes: fraction, end: i + 2);
    final base = const <String, int>{'ساعه': 60, 'ساعتين': 120, 'ساعتان': 120}[at(i)];
    if (base != null) {
      final more = arabicMinutes(i + 1);
      if (at(i) == 'ساعه' && more.end == i + 1 && !isLed) return null;
      return (minutes: base + more.minutes, end: more.end);
    }
    if (at(i) == 'دقيقتين') return (minutes: 2, end: i + 1);
    if (at(i) == 'دقيقه' && isLed) return (minutes: 1, end: i + 1);
    return null;
  }

  ({int minutes, int end})? _counted(int i, {required bool isLed}) {
    if (isLabelled(i)) return null;
    final number = _decimal(i);
    if (number == null) return null;
    var unit = at(number.end) == '-' ? number.end + 1 : number.end;
    var value = number.value;
    final andHalf = skip(const <String>{'and a half'}, unit);
    if (andHalf != null) {
      unit = andHalf;
      value += 0.5;
    }
    // "1:30h".
    if (at(unit) == ':' && isNumber(unit + 1) && isGlued(unit + 1) && at(unit + 1).length == 2) {
      if (!const <String>{'h', 'hr', 'hrs'}.contains(at(unit + 2))) return null;
      return (minutes: (value * 60).round() + int.parse(at(unit + 1)), end: unit + 3);
    }
    final word = at(unit);
    if (hourUnits.contains(word) || (isLed && word == 'س')) {
      final minutes = (value * 60).round();
      final half = skip(const <String>{'and a half'}, unit + 1);
      if (half != null) return (minutes: minutes + 30, end: half);
      final tail = _minutesTail(unit + 1, needsUnit: word != 'h');
      if (tail != null) return (minutes: minutes + tail.minutes, end: tail.end);
      final arabic = arabicMinutes(unit + 1);
      return (minutes: minutes + arabic.minutes, end: arabic.end);
    }
    if (minuteUnits.contains(word) || (isLed && (word == 'm' || word == 'د'))) {
      return (minutes: value.round(), end: unit + 1);
    }
    return null;
  }

  /// "30m", "30 minutes" or, right after "1h", a glued "30".
  ({int minutes, int end})? _minutesTail(int i, {required bool needsUnit}) {
    final start = at(i) == 'and' ? i + 1 : i;
    if (!isNumber(start) || at(start).length > 2) return null;
    final value = int.parse(at(start));
    if (value > 59) return null;
    final unit = at(start + 1);
    if (minuteUnits.contains(unit) || unit == 'm') return (minutes: value, end: start + 2);
    if (!needsUnit && isGlued(start) && at(start).length == 2) {
      return (minutes: value, end: start + 1);
    }
    return null;
  }

  ({double value, int end})? _decimal(int i) {
    final whole = wholeNumber(i);
    if (whole == null) return null;
    final point = whole.end;
    final hasFraction =
        isNumber(i) &&
        const <String>{'.', ','}.contains(at(point)) &&
        isGlued(point) &&
        isNumber(point + 1) &&
        isGlued(point + 1) &&
        at(point + 1).length <= 2;
    if (!hasFraction) return (value: whole.value.toDouble(), end: whole.end);
    return (value: double.parse('${whole.value}.${at(point + 1)}'), end: point + 2);
  }

  static const Set<String> _durationLeads = <String>{
    'for', 'for about', 'for around', 'duration', 'duration :', 'takes', 'lasting', //
    'لمده', 'مده', 'المده', 'المده :', 'بمده', 'لمده حوالي', 'لحوالي',
  };

  static const Set<String> _offsets = <String>{
    'ago', 'before', 'after', 'later', 'early', 'late', 'earlier', 'behind', //
    'قبل', 'بعد', 'تاخير', 'من قبل',
  };

  /// "for 1h", «لمدة ساعتين», "45 min".
  Finding? durationAt(int i) {
    final lead = skip(_durationLeads, i);
    final from = lead ?? i;
    final found = amount(from, isLed: lead != null);
    if (found == null) return null;
    // "2 hours ago", "30 minutes before": a distance, not a length.
    final offset = skip(_offsets, found.end);
    if (offset != null && lead == null) return PlainFinding(i, offset);
    return DurationFinding(i, found.end, found.minutes);
  }

  static const Set<String> _relativeLeads = <String>{'in', 'بعد', 'عقب'};
  static const Set<String> _fromNow = <String>{'from now', 'من هلق', 'من الان', 'من هلا'};

  /// "in 2 hours", «بعد نص ساعة», "30 minutes from now".
  Finding? instantAt(int i) {
    final lead = skip(_relativeLeads, i);
    if (lead == null) {
      final found = amount(i, isLed: false);
      final end = found == null ? null : skip(_fromNow, found.end);
      return end == null ? null : InstantFinding(i, end, found!.minutes);
    }
    final found = amount(lead, isLed: true);
    if (found == null || at(found.end - 1) == 'm') return null;
    final next = at(found.end);
    if (next == 'من' || next == 'of' || next == 'after') return PlainFinding(i, found.end);
    return InstantFinding(i, skip(_fromNow, found.end) ?? found.end, found.minutes);
  }
}
