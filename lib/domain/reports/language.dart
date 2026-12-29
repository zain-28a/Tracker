import 'dart:math' as math;

import '../insights/insights.dart';
import 'fact.dart';
import 'phrases_ar.dart';
import 'phrases_en.dart';

/// How long a report's period is.
enum ReportKind {
  /// Sunday to Saturday.
  week,

  /// A calendar month.
  month,
}

/// Puts facts into the words of one language: its phrases, its numbers with
/// their nouns, its dates and lengths of time.
abstract class ReportLanguage {
  const ReportLanguage();

  /// English.
  static const ReportLanguage en = EnglishReport();

  /// Arabic.
  static const ReportLanguage ar = ArabicReport();

  /// Both, in the order they are stored.
  static const List<ReportLanguage> all = <ReportLanguage>[en, ar];

  /// The language of [code], English for any other.
  static ReportLanguage of(String code) => code == 'ar' ? ar : en;

  /// `en` or `ar`.
  String get code;

  /// The sentences of each kind.
  Map<FactKind, List<String>> get phrases;

  /// The headlines of each kind that can lead a report.
  Map<FactKind, List<String>> get headlines;

  /// The words that link two sentences, by the way they do.
  Map<String, List<String>> get links;

  /// The word for a value: [noun] and [form] are what the slot asks for.
  String value(FactValue value, {required ReportKind kind, String? noun, String? form});

  /// The words for the period itself: `period`, and `aperiod` in Arabic.
  String? periodWord(String slot, ReportKind kind, String? form);

  /// How a sentence may start that already leans on something: a linking word
  /// before it would be one lead-in too many.
  RegExp get leadIns;

  /// Whether linking words may come before [phrase].
  bool takesLink(String phrase) =>
      !marksOf(phrase).contains('d|') && !leadIns.hasMatch(templateOf(phrase));

  /// Puts [link] before [sentence].
  String join(String link, String template, String sentence);

  static final RegExp _slot = RegExp(r'\{(\w+)(?:\.(\w+))?(?::(\w+))?\}');
  static final RegExp _marks = RegExp(r'^((?:[cdup]\|)*)');

  /// The marks before a phrase.
  static String marksOf(String phrase) => _marks.firstMatch(phrase)![1]!;

  /// A phrase without its marks.
  static String templateOf(String phrase) => phrase.substring(marksOf(phrase).length);

  /// The slots a phrase asks for, those of the period left out.
  static Set<String> slotsOf(String phrase) => <String>{
    for (final match in _slot.allMatches(phrase))
      if (match[1] != 'period' && match[1] != 'aperiod') match[1]!,
  };

  /// Fills [phrase] with the values of [fact].
  String fill(String phrase, Fact fact, ReportKind kind) {
    final text = templateOf(phrase).replaceAllMapped(_slot, (match) {
      final word = periodWord(match[1]!, kind, match[3]);
      if (word != null) return word;
      final value = fact.values[match[1]];
      if (value == null) throw StateError('${fact.kind} has no ${match[1]}: $phrase');
      return this.value(value, kind: kind, noun: match[2], form: match[3]);
    });
    return text;
  }

  /// Keeps a name of either direction together inside the sentence.
  static String isolate(String text) => '\u2068$text\u2069';

  /// A number with thousands separated and at most [decimals] decimals.
  static String number(num value, {int decimals = 1}) {
    final fixed = value.abs().toStringAsFixed(value.abs() >= 100 ? 0 : decimals);
    final parts = fixed.split('.');
    final digits = parts[0];
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
      grouped.write(digits[i]);
    }
    final rest = parts.length > 1 ? parts[1].replaceFirst(RegExp(r'0+$'), '') : '';
    final text = rest.isEmpty ? '$grouped' : '$grouped.$rest';
    return value < 0 && text != '0' ? '\u2212$text' : text;
  }

  /// Hours and minutes of [seconds], to the minute.
  static (int, int) hoursAndMinutes(double seconds) {
    final minutes = math.max(seconds > 0 ? 1 : 0, (seconds / 60).round());
    return (minutes ~/ 60, minutes % 60);
  }

  /// `7:20` and whether it is before noon, from [minutes] after midnight.
  static (String, bool) clock(double minutes, {bool wholeHour = false}) {
    final total = minutes.round() % 1440;
    final hour = total ~/ 60 % 12 == 0 ? 12 : total ~/ 60 % 12;
    final text = wholeHour ? '$hour' : '$hour:${'${total % 60}'.padLeft(2, '0')}';
    return (text, total < 720);
  }
}

/// English.
class EnglishReport extends ReportLanguage {
  /// Creates it.
  const EnglishReport();

  static const List<String> _weekdays = <String>[
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday', //
  ];
  static const List<String> _months = <String>[
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', //
    'September', 'October', 'November', 'December',
  ];
  static const Map<String, (String, String)> _nouns = <String, (String, String)>{
    'days': ('day', 'days'),
    'weeks': ('week', 'weeks'),
    'points': ('point', 'points'),
    'tasks': ('task', 'tasks'),
    'times': ('time', 'times'),
    'entries': ('entry', 'entries'),
    'deadlines': ('deadline', 'deadlines'),
  };

  @override
  String get code => 'en';

  @override
  Map<FactKind, List<String>> get phrases => phrasesEn;

  @override
  Map<FactKind, List<String>> get headlines => headlinesEn;

  @override
  Map<String, List<String>> get links => linksEn;

  @override
  String? periodWord(String slot, ReportKind kind, String? form) =>
      slot == 'period' ? kind.name : null;

  /// [count] with its [noun].
  static String counted(int count, String noun) {
    final (one, many) = _nouns[noun]!;
    return '${ReportLanguage.number(count)} ${count == 1 ? one : many}';
  }

  @override
  String value(FactValue value, {required ReportKind kind, String? noun, String? form}) =>
      switch (value) {
        CountValue(:final count) =>
          noun == null ? ReportLanguage.number(count) : counted(count, noun),
        NameValue(:final name) => ReportLanguage.isolate(name),
        AmountValue() => _amount(value),
        DateValue(:final date) =>
          kind == ReportKind.week
              ? _weekdays[date.weekday - 1]
              : '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}',
        WeekdayValue(:final weekday) => _weekdays[weekday - 1],
        DaysWithValue(:final name, :final measure) => switch (measure) {
          MeasureKind.done => 'with ${ReportLanguage.isolate(name)} done',
          MeasureKind.clock => 'with a later ${ReportLanguage.isolate(name)}',
          MeasureKind.rating => 'with a higher ${ReportLanguage.isolate(name)}',
          _ => 'with more ${ReportLanguage.isolate(name)}',
        },
        StrengthValue(:final strength) => strength.name,
      };

  static String _amount(AmountValue value) {
    switch (value.kind) {
      case AmountKind.time:
        final (hours, minutes) = ReportLanguage.hoursAndMinutes(value.amount);
        return <String>[
          if (hours > 0) '$hours ${hours == 1 ? 'hour' : 'hours'}',
          if (minutes > 0 || hours == 0) '$minutes ${minutes == 1 ? 'minute' : 'minutes'}',
        ].join(' ');
      case AmountKind.number:
        final number = ReportLanguage.number(value.amount);
        final unit = value.unit ?? '';
        return unit.isEmpty ? number : '$number ${ReportLanguage.isolate(unit)}';
      case AmountKind.days:
        return counted(value.amount.round(), 'days');
      case AmountKind.rating:
        return ReportLanguage.number(value.amount);
      case AmountKind.clock || AmountKind.hour:
        final (text, morning) = ReportLanguage.clock(
          value.amount,
          wholeHour: value.kind == AmountKind.hour,
        );
        return '$text ${morning ? 'AM' : 'PM'}';
      case AmountKind.share:
        return '${(value.amount * 100).round()}% of days';
    }
  }

  @override
  RegExp get leadIns => _leadIns;

  static final RegExp _leadIns = RegExp(
    r'^(On|With|After|Over|Across|Of|If|Compared|From|By|At|What|Look)\b',
  );

  @override
  String join(String link, String template, String sentence) =>
      // What starts with a slot is a name, a date or a figure and stays as it is.
      template.startsWith('{')
      ? '$link$sentence'
      : '$link${sentence[0].toLowerCase()}${sentence.substring(1)}';
}

/// The forms an Arabic noun takes after a number.
class ArabicNoun {
  /// Creates the forms.
  const ArabicNoun({
    required this.one,
    String? oneAccusative,
    required this.two,
    required this.twoOblique,
    required this.few,
    required this.many,
    required this.hundred,
  }) : oneAccusative = oneAccusative ?? one;

  /// One, with its number word.
  final String one;

  /// One as an object.
  final String oneAccusative;

  /// The dual.
  final String two;

  /// The dual after a preposition, in a construct, or as an object.
  final String twoOblique;

  /// The plural, after 3 to 10.
  final String few;

  /// The singular after 11 to 99.
  final String many;

  /// The singular after a round hundred.
  final String hundred;

  /// [count] with the right form. [form] is `g`, `a`, or `null` for the
  /// nominative.
  String after(int count, {String? form}) {
    if (count == 1) return form == 'a' ? oneAccusative : one;
    if (count == 2) return form == null ? two : twoOblique;
    final tail = count % 100;
    final noun = switch (tail) {
      >= 3 && <= 10 => few,
      >= 11 && <= 99 => many,
      _ => hundred,
    };
    return '${ReportLanguage.number(count)} $noun';
  }
}

/// Arabic.
class ArabicReport extends ReportLanguage {
  /// Creates it.
  const ArabicReport();

  static const List<String> _weekdays = <String>[
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد', //
  ];
  static const List<String> _months = <String>[
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', //
    'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  /// The nouns the sentences count.
  static const Map<String, ArabicNoun> nouns = <String, ArabicNoun>{
    'days': ArabicNoun(
      one: 'يوم واحد',
      oneAccusative: 'يومًا واحدًا',
      two: 'يومان',
      twoOblique: 'يومين',
      few: 'أيام',
      many: 'يومًا',
      hundred: 'يوم',
    ),
    'weeks': ArabicNoun(
      one: 'أسبوع واحد',
      oneAccusative: 'أسبوعًا واحدًا',
      two: 'أسبوعان',
      twoOblique: 'أسبوعين',
      few: 'أسابيع',
      many: 'أسبوعًا',
      hundred: 'أسبوع',
    ),
    'goals': ArabicNoun(
      one: 'هدف واحد',
      oneAccusative: 'هدفًا واحدًا',
      two: 'هدفان',
      twoOblique: 'هدفين',
      few: 'أهداف',
      many: 'هدفًا',
      hundred: 'هدف',
    ),
    'points': ArabicNoun(
      one: 'نقطة واحدة',
      two: 'نقطتان',
      twoOblique: 'نقطتين',
      few: 'نقاط',
      many: 'نقطة',
      hundred: 'نقطة',
    ),
    'tasks': ArabicNoun(
      one: 'مهمة واحدة',
      two: 'مهمتان',
      twoOblique: 'مهمتين',
      few: 'مهام',
      many: 'مهمة',
      hundred: 'مهمة',
    ),
    'times': ArabicNoun(
      one: 'مرة واحدة',
      two: 'مرتان',
      twoOblique: 'مرتين',
      few: 'مرات',
      many: 'مرة',
      hundred: 'مرة',
    ),
    'entries': ArabicNoun(
      one: 'تسجيل واحد',
      oneAccusative: 'تسجيلًا واحدًا',
      two: 'تسجيلان',
      twoOblique: 'تسجيلين',
      few: 'تسجيلات',
      many: 'تسجيلًا',
      hundred: 'تسجيل',
    ),
    'deadlines': ArabicNoun(
      one: 'موعد نهائي واحد',
      oneAccusative: 'موعدًا نهائيًا واحدًا',
      two: 'موعدان نهائيان',
      twoOblique: 'موعدين نهائيين',
      few: 'مواعيد نهائية',
      many: 'موعدًا نهائيًا',
      hundred: 'موعد نهائي',
    ),
  };

  static const ArabicNoun _hours = ArabicNoun(
    one: 'ساعة',
    two: 'ساعتان',
    twoOblique: 'ساعتين',
    few: 'ساعات',
    many: 'ساعة',
    hundred: 'ساعة',
  );
  static const ArabicNoun _minutes = ArabicNoun(
    one: 'دقيقة',
    two: 'دقيقتان',
    twoOblique: 'دقيقتين',
    few: 'دقائق',
    many: 'دقيقة',
    hundred: 'دقيقة',
  );

  @override
  String get code => 'ar';

  @override
  Map<FactKind, List<String>> get phrases => phrasesAr;

  @override
  Map<FactKind, List<String>> get headlines => headlinesAr;

  @override
  Map<String, List<String>> get links => linksAr;

  @override
  String? periodWord(String slot, ReportKind kind, String? form) => switch ((slot, kind)) {
    ('period', ReportKind.week) => 'الأسبوع',
    ('period', ReportKind.month) => 'الشهر',
    ('aperiod', ReportKind.week) => form == 'a' ? 'أسبوعًا' : 'أسبوع',
    ('aperiod', ReportKind.month) => form == 'a' ? 'شهرًا' : 'شهر',
    _ => null,
  };

  static String _name(String name) => '«${ReportLanguage.isolate(name)}»';

  @override
  String value(FactValue value, {required ReportKind kind, String? noun, String? form}) =>
      switch (value) {
        CountValue(:final count) =>
          noun == null ? ReportLanguage.number(count) : nouns[noun]!.after(count, form: form),
        NameValue(:final name) => _name(name),
        AmountValue() => _amount(value, form),
        DateValue(:final date) =>
          kind == ReportKind.week
              ? _weekdays[date.weekday - 1]
              : '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}',
        WeekdayValue(:final weekday) => _weekdays[weekday - 1],
        DaysWithValue(:final name, :final measure) => _daysWith(name, measure, form == 'one'),
        StrengthValue(:final strength) => switch (strength) {
          RelationStrength.slight => 'طفيف',
          RelationStrength.clear => 'واضح',
          RelationStrength.strong => 'قوي',
        },
      };

  static String _daysWith(String name, MeasureKind measure, bool one) {
    final inThem = one ? 'فيه' : 'فيها';
    final verb = switch (measure) {
      MeasureKind.done => 'أنجزت $inThem ${_name(name)}',
      MeasureKind.clock => 'تأخر $inThem وقت ${_name(name)}',
      MeasureKind.rating => 'ارتفع $inThem تقييم ${_name(name)}',
      _ => 'أكثرت $inThem من ${_name(name)}',
    };
    return one ? verb : 'التي $verb';
  }

  static String _amount(AmountValue value, String? form) {
    switch (value.kind) {
      case AmountKind.time:
        final (hours, minutes) = ReportLanguage.hoursAndMinutes(value.amount);
        return <String>[
          if (hours > 0) _hours.after(hours, form: form),
          if (hours == 0 && minutes == 0) '0 دقيقة',
          if (minutes > 0) _minutes.after(minutes, form: form),
        ].join(' و');
      case AmountKind.number:
        final number = ReportLanguage.number(value.amount);
        final unit = value.unit ?? '';
        return unit.isEmpty ? number : '$number ${ReportLanguage.isolate(unit)}';
      case AmountKind.days:
        return nouns['days']!.after(value.amount.round(), form: form);
      case AmountKind.rating:
        return ReportLanguage.number(value.amount);
      case AmountKind.clock || AmountKind.hour:
        final (text, morning) = ReportLanguage.clock(
          value.amount,
          wholeHour: value.kind == AmountKind.hour,
        );
        return '$text ${morning ? 'ص' : 'م'}';
      case AmountKind.share:
        return '${(value.amount * 100).round()}% من الأيام';
    }
  }

  @override
  RegExp get leadIns => _leadIns;

  static final RegExp _leadIns = RegExp(
    '^(على|من|بعد|في|مع|إذا|إن|خلال|مقارنة|حين|ما|مضى|يوم|انظر|{value}) ',
  );

  @override
  String join(String link, String template, String sentence) => '$link$sentence';
}
