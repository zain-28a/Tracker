import 'quick_add_token.dart';

// The words the parser knows, in the folded spelling of `foldCharacter`:
// lower case, no hamza seats, ه for ة, ي for ى. The words of a phrase are
// separated by single spaces and punctuation counts as a word.

/// A word that settles which half of the day an hour is in.
enum TimeMark {
  /// am, ص.
  am(DayPart.morning),

  /// pm, م.
  pm(DayPart.evening),

  /// «الفجر».
  dawn(DayPart.dawn),

  /// "in the morning", «الصبح».
  morning(DayPart.morning),

  /// «الظهر».
  noon(DayPart.noon),

  /// "in the afternoon", «العصر».
  afternoon(DayPart.afternoon),

  /// "in the evening", «المسا».
  evening(DayPart.evening),

  /// "at night", «بالليل».
  night(DayPart.night);

  const TimeMark(this.part);

  /// The part of the day it stands for.
  final DayPart part;

  /// The hour of the day (0 to 23) for [hour] as typed, or `null` when the
  /// two do not go together, as in "9 in the afternoon".
  int? apply(int hour) {
    if (hour > 23) return null;
    if (hour == 0 || hour > 12) return hour;
    return switch (this) {
      am || dawn || morning => hour % 12,
      pm => hour % 12 + 12,
      noon =>
        hour >= 10
            ? hour
            : hour <= 4
            ? hour + 12
            : null,
      afternoon =>
        hour == 12
            ? 12
            : hour <= 7
            ? hour + 12
            : null,
      evening => hour == 12 ? 0 : hour + 12,
      night =>
        hour == 12
            ? 0
            : hour <= 4
            ? hour
            : hour + 12,
    };
  }

  /// The mark a part of the day implies for an hour typed elsewhere.
  static TimeMark of(DayPart part) => switch (part) {
    DayPart.dawn => dawn,
    DayPart.morning => morning,
    DayPart.noon => noon,
    DayPart.afternoon => afternoon,
    DayPart.evening => evening,
    DayPart.night => night,
  };
}

/// Marks that may follow an hour.
const Map<String, TimeMark> hourMarks = <String, TimeMark>{
  'am': TimeMark.am, 'a . m .': TimeMark.am, 'a . m': TimeMark.am, //
  'pm': TimeMark.pm, 'p . m .': TimeMark.pm, 'p . m': TimeMark.pm,
  'in the morning': TimeMark.morning, 'this morning': TimeMark.morning,
  'in the afternoon': TimeMark.afternoon, 'this afternoon': TimeMark.afternoon,
  'in the evening': TimeMark.evening, 'this evening': TimeMark.evening,
  'at night': TimeMark.night,
  'ص': TimeMark.am, 'م': TimeMark.pm,
  'صباحا': TimeMark.morning, 'مساءا': TimeMark.evening,
  'مساء': TimeMark.evening, 'مسا': TimeMark.evening, 'مسائا': TimeMark.evening,
  'ليلا': TimeMark.night, 'ظهرا': TimeMark.noon, 'عصرا': TimeMark.afternoon,
  'فجرا': TimeMark.dawn, 'العشيه': TimeMark.evening,
  ...arabicDayParts,
};

/// The definite Arabic parts of the day: after an hour, a date or «كل يوم».
const Map<String, TimeMark> arabicDayParts = <String, TimeMark>{
  'الفجر': TimeMark.dawn, 'عالفجر': TimeMark.dawn, 'بالفجر': TimeMark.dawn, //
  'الصبح': TimeMark.morning, 'عالصبح': TimeMark.morning, 'بالصبح': TimeMark.morning,
  'الصباح': TimeMark.morning, 'في الصباح': TimeMark.morning, 'بكير الصبح': TimeMark.morning,
  'الضحي': TimeMark.morning, 'قبل الظهر': TimeMark.morning, 'قبل الضهر': TimeMark.morning,
  'الظهر': TimeMark.noon, 'الضهر': TimeMark.noon, 'عالظهر': TimeMark.noon,
  'بالظهر': TimeMark.noon, 'عالضهر': TimeMark.noon, 'الظهيره': TimeMark.noon,
  'بعد الظهر': TimeMark.afternoon, 'بعد الضهر': TimeMark.afternoon,
  'العصر': TimeMark.afternoon, 'عالعصر': TimeMark.afternoon, 'بالعصر': TimeMark.afternoon,
  'المسا': TimeMark.evening, 'المساء': TimeMark.evening, 'عالمسا': TimeMark.evening,
  'بالمسا': TimeMark.evening, 'في المساء': TimeMark.evening, 'المغرب': TimeMark.evening,
  'عالمغرب': TimeMark.evening, 'بالليل': TimeMark.night, 'باليل': TimeMark.night,
  'عالليل': TimeMark.night, 'الليل': TimeMark.night, 'في الليل': TimeMark.night,
};

/// Parts of the day that may follow a date.
const Map<String, TimeMark> partsAfterDate = <String, TimeMark>{
  'morning': TimeMark.morning, 'afternoon': TimeMark.afternoon, //
  'evening': TimeMark.evening, 'night': TimeMark.night,
  'in the morning': TimeMark.morning, 'in the afternoon': TimeMark.afternoon,
  'in the evening': TimeMark.evening, 'at night': TimeMark.night,
  'صباحا': TimeMark.morning, 'مساء': TimeMark.evening, 'مساءا': TimeMark.evening,
  'ليلا': TimeMark.night, 'ظهرا': TimeMark.noon, 'عصرا': TimeMark.afternoon,
  'فجرا': TimeMark.dawn,
  ...arabicDayParts,
};

/// Parts of the day that open a date: «مساء الخميس», «صباح الغد».
const Map<String, TimeMark> partsBeforeDate = <String, TimeMark>{
  'فجر': TimeMark.dawn, 'صباح': TimeMark.morning, 'صبح': TimeMark.morning, //
  'ظهر': TimeMark.noon, 'ضهر': TimeMark.noon, 'عصر': TimeMark.afternoon,
  'مساء': TimeMark.evening, 'مسا': TimeMark.evening,
};

/// Parts of the day clear enough to stand alone, with no date or hour. Bare
/// «الصبح» is not here: «أذكار الصباح» and «قهوة الصبح» are titles.
const Map<String, TimeMark> partsAlone = <String, TimeMark>{
  'in the morning': TimeMark.morning, 'in the afternoon': TimeMark.afternoon, //
  'in the evening': TimeMark.evening, 'at night': TimeMark.night,
  'صباحا': TimeMark.morning, 'مساءا': TimeMark.evening, 'ليلا': TimeMark.night,
  'عالصبح': TimeMark.morning, 'بالليل': TimeMark.night, 'باليل': TimeMark.night,
  'بالمسا': TimeMark.evening, 'عالمسا': TimeMark.evening,
};

/// Today with a part of the day in one phrase.
const Map<String, TimeMark> partsOfToday = <String, TimeMark>{
  'tonight': TimeMark.night, 'this morning': TimeMark.morning, //
  'this afternoon': TimeMark.afternoon, 'this evening': TimeMark.evening,
  'الليله': TimeMark.night, 'هالليله': TimeMark.night, 'هالمسا': TimeMark.evening,
  'هالصبح': TimeMark.morning, 'هالعصر': TimeMark.afternoon, 'هذا المساء': TimeMark.evening,
};

/// Cardinal numbers up to twelve, and English ones a little further.
const Map<String, int> smallNumbers = <String, int>{
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, //
  'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11, 'twelve': 12,
  'واحد': 1, 'واحده': 1, 'وحده': 1,
  'اثنين': 2, 'اتنين': 2, 'تنين': 2, 'ثنتين': 2, 'تنتين': 2, 'اثنتين': 2,
  'ثلاث': 3, 'ثلاثه': 3, 'تلات': 3, 'تلاته': 3, 'تلت': 3,
  'اربع': 4, 'اربعه': 4, 'خمس': 5, 'خمسه': 5, 'ست': 6, 'سته': 6,
  'سبع': 7, 'سبعه': 7, 'ثمان': 8, 'ثماني': 8, 'ثمانيه': 8, 'ثمنيه': 8,
  'تمن': 8, 'تمان': 8, 'تماني': 8, 'تمانيه': 8, 'تمنه': 8,
  'تسع': 9, 'تسعه': 9, 'عشر': 10, 'عشره': 10,
  'احدعش': 11, 'حدعش': 11, 'حداعش': 11, 'احداعش': 11, 'احد عشر': 11, 'احدي عشره': 11,
  'اتنعش': 12, 'اثنعش': 12, 'تنعش': 12, 'طنعش': 12, 'ثنعش': 12, 'اطنعش': 12,
  'اثنا عشر': 12, 'اثني عشر': 12, 'اثنتا عشره': 12,
};

/// Larger numbers, for minutes and counts.
const Map<String, int> largerNumbers = <String, int>{
  'fifteen': 15, 'twenty': 20, 'twenty five': 25, 'thirty': 30, 'forty': 40, //
  'forty five': 45, 'forty - five': 45, 'fifty': 50, 'sixty': 60, 'ninety': 90,
  'خمسه عشر': 15, 'خمس عشره': 15, 'خمسطعش': 15, 'خمستعش': 15,
  'عشرين': 20, 'عشرون': 20, 'ثلاثين': 30, 'تلاتين': 30, 'ثلاثون': 30,
  'اربعين': 40, 'اربعون': 40, 'خمسين': 50, 'خمسون': 50, 'ستين': 60, 'ستون': 60,
  'تسعين': 90, 'تسعون': 90,
};

/// Tens after «و»: «خمس وأربعين».
const Map<String, int> arabicTens = <String, int>{
  'وعشرين': 20, 'وعشرون': 20, 'وثلاثين': 30, 'وتلاتين': 30, 'وثلاثون': 30, //
  'واربعين': 40, 'واربعون': 40, 'وخمسين': 50, 'وخمسون': 50,
};

/// The hours as Standard Arabic says them after «الساعة».
const Map<String, int> ordinalHours = <String, int>{
  'الواحده': 1, 'الثانيه': 2, 'الثالثه': 3, 'الرابعه': 4, 'الخامسه': 5, //
  'السادسه': 6, 'السابعه': 7, 'الثامنه': 8, 'التاسعه': 9, 'العاشره': 10,
  'الحاديه عشره': 11, 'الحاديه عشر': 11, 'الثانيه عشره': 12, 'الثانيه عشر': 12,
};

/// Fractions of an hour, in minutes, without «و» or «ال».
const Map<String, int> hourFractions = <String, int>{
  'نص': 30, 'نصف': 30, 'ربع': 15, 'ثلث': 20, 'تلت': 20, 'half': 30, 'quarter': 15, //
};

/// Words for hours after a number.
const Set<String> hourUnits = <String>{'h', 'hr', 'hrs', 'hour', 'hours', 'ساعه', 'ساعات'};

/// Words for minutes after a number.
const Set<String> minuteUnits = <String>{
  'min', 'mins', 'minute', 'minutes', 'دقيقه', 'دقايق', 'دقيقا', 'دقايء', //
};

/// Conjunctions between list items.
const Set<String> andWords = <String>{'and', '&', 'و', ',', ', and', ', و'};

/// Words between two alternatives, or the two ends of a range.
const Set<String> alternativeWords = <String>{
  'or', 'and', 'to', 'till', 'until', '-', 'او', 'ولا', 'و', 'الي', 'ل', 'لحد', '&', //
};

/// Months. The Levantine and the Gulf names; آب is checked for its madda.
const Map<String, int> months = <String, int>{
  'january': 1, 'jan': 1, 'february': 2, 'feb': 2, 'march': 3, 'mar': 3, //
  'april': 4, 'apr': 4, 'may': 5, 'june': 6, 'jun': 6, 'july': 7, 'jul': 7,
  'august': 8, 'aug': 8, 'september': 9, 'sep': 9, 'sept': 9, 'october': 10, 'oct': 10,
  'november': 11, 'nov': 11, 'december': 12, 'dec': 12,
  'كانون الثاني': 1, 'كانون التاني': 1, 'شباط': 2, 'اذار': 3, 'نيسان': 4, 'ايار': 5,
  'حزيران': 6, 'تموز': 7, 'اب': 8, 'ايلول': 9, 'تشرين الاول': 10, 'تشرين اول': 10,
  'تشرين الثاني': 11, 'تشرين التاني': 11, 'تشرين تاني': 11, 'كانون الاول': 12,
  'كانون اول': 12, 'كانون تاني': 1,
  'يناير': 1, 'فبراير': 2, 'مارس': 3, 'ابريل': 4, 'مايو': 5, 'يونيو': 6, 'يوليو': 7,
  'اغسطس': 8, 'سبتمبر': 9, 'اكتوبر': 10, 'نوفمبر': 11, 'ديسمبر': 12,
};

/// The present day.
const Set<String> todayWords = <String>{'today', 'اليوم', 'هاليوم', 'النهارده'};

/// The next day.
const Set<String> tomorrowWords = <String>{
  'tomorrow', 'tomorow', 'tmrw', 'tmr', 'بكرا', 'بكره', 'باجر', 'باكر', 'الغد', 'غدا', 'يوم غد', //
};

/// The day after the next.
const Set<String> dayAfterTomorrowWords = <String>{
  'day after tomorrow', 'the day after tomorrow', 'بعد بكرا', 'بعد بكره', 'بعد باكر', //
  'بعد باجر', 'عقب بكرا', 'عقب بكره', 'عقب باكر', 'عقب باجر', 'بعد غد', 'بعد الغد', 'بعد غدا',
};

/// Priorities after an exclamation mark.
const Map<String, QuickAddPriority> priorityWords = <String, QuickAddPriority>{
  'high': QuickAddPriority.high, 'h': QuickAddPriority.high, '1': QuickAddPriority.high, //
  'urgent': QuickAddPriority.high, 'medium': QuickAddPriority.medium,
  'med': QuickAddPriority.medium, 'm': QuickAddPriority.medium, '2': QuickAddPriority.medium,
  'low': QuickAddPriority.low, 'l': QuickAddPriority.low, '3': QuickAddPriority.low,
  ...arabicPriorityWords,
  'مهم': QuickAddPriority.high, 'مهمه': QuickAddPriority.high, 'ضروري': QuickAddPriority.high,
  'عاجل': QuickAddPriority.high,
};

/// Arabic adjectives of «أولوية».
const Map<String, QuickAddPriority> arabicPriorityWords = <String, QuickAddPriority>{
  'عالي': QuickAddPriority.high, 'عاليه': QuickAddPriority.high, 'قصوي': QuickAddPriority.high, //
  'متوسط': QuickAddPriority.medium, 'متوسطه': QuickAddPriority.medium,
  'وسط': QuickAddPriority.medium, 'منخفض': QuickAddPriority.low,
  'منخفضه': QuickAddPriority.low, 'واطي': QuickAddPriority.low, 'واطيه': QuickAddPriority.low,
  'قليل': QuickAddPriority.low, 'قليله': QuickAddPriority.low,
};

/// Nouns that number things: after one, a number is a label, never an hour
/// or a date ("page 5", «فصل 3»). Things that take place at an hour (class,
/// «درس», «تمرين») are left out on purpose.
const Set<String> numberedThings = <String>{
  'page', 'pages', 'p', 'pp', 'chapter', 'ch', 'section', 'part', 'volume', 'vol', 'room', //
  'gate', 'level', 'season', 'episode', 'ep', 'version', 'v', 'step', 'unit', 'question',
  'problem', 'floor', 'number', 'no', 'phase', 'stage', 'sprint', 'top', 'apartment', 'issue',
  'صفحه', 'صفحات', 'فصل', 'الفصل', 'باب', 'الباب', 'جزء', 'الجزء', 'غرفه', 'الغرفه', 'قاعه',
  'القاعه', 'حلقه', 'الحلقه', 'موسم', 'الموسم', 'مستوي', 'المستوي', 'سؤال', 'سوال', 'السوال',
  'مساله', 'المساله', 'طابق', 'الطابق', 'بند', 'رقم', 'نسخه', 'فقره', 'مرحله', 'المرحله',
  'خطوه', 'بوابه', 'ايه', 'الايه', 'سوره', 'الصفحه', 'verse', 'psalm', 'psalms', 'john',
};
