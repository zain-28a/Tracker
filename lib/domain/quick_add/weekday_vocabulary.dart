// Weekday names in folded spelling (see `foldCharacter`) and the phrases in
// which a weekday name is not a date. Numbers follow `DateTime`: Monday is 1.

/// English weekday names that are safe on their own.
const Map<String, int> englishWeekdays = <String, int>{
  'monday': 1, 'mon': 1, 'tuesday': 2, 'tue': 2, 'tues': 2, 'wednesday': 3, //
  'thursday': 4, 'thu': 4, 'thur': 4, 'thurs': 4, 'friday': 5, 'fri': 5,
  'saturday': 6, 'sunday': 7,
};

/// Short forms that are also ordinary words; they need "on", "next" or the
/// like before them.
const Map<String, int> ambiguousEnglishWeekdays = <String, int>{'wed': 3, 'sat': 6, 'sun': 7};

/// English plurals: "Mondays" repeats.
const Map<String, int> pluralWeekdays = <String, int>{
  'mondays': 1, 'tuesdays': 2, 'wednesdays': 3, 'thursdays': 4, 'fridays': 5, //
  'saturdays': 6, 'sundays': 7,
};

/// Arabic weekday names without «ال».
const Map<String, int> arabicWeekdays = <String, int>{
  'احد': 7, 'حد': 7, 'اثنين': 1, 'اتنين': 1, 'تنين': 1, 'ثنين': 1, //
  'ثلاثاء': 2, 'ثلاثا': 2, 'تلاتاء': 2, 'تلاتا': 2, 'تلات': 2, 'ثلوث': 2,
  'اربعاء': 3, 'اربعا': 3, 'ربوع': 3, 'خميس': 4, 'جمعه': 5, 'سبت': 6,
};

/// Spoken names that also mean something else with «ال»: «الحد» the limit,
/// «التنين» the dragon, «التلات» the three. They need a clearer setting.
const Set<String> ambiguousArabicWeekdays = <String>{'حد', 'تنين', 'تلات'};

/// Words before a weekday that make it part of a name.
const Set<String> notBeforeWeekday = <String>{
  'the', 'a', 'my', 'our', 'your', 'his', 'her', 'their', 'black', 'good', 'cyber', 'ash', //
  'palm', 'easter', 'super', 'giving', 'casual', 'girl', 'man', 'freaky', 'ruby', 'maundy',
  'shrove', 'fat', 'blue', 'bloody', 'last', 'first', 'second', 'third', 'fourth', 'movie',
  'except',
  'but',
  'عدا',
  'ماعدا',
  'الا',
  'ليله',
  'سوره',
  'صلاه',
  'خطبه',
  'خطبت',
  'سوق',
  'مطعم',
  'فيلم',
  'كتاب',
  'مسلسل',
  'روايه',
  'لعبه',
  'جريده', 'مجله', 'قناه', 'شارع', 'حي', 'مسجد', 'جامع', 'مستشفي', 'اغنيه', 'قصه', 'بيت',
  'سنن',
  'ابو',
  'اول',
  'ثاني',
  'تاني',
  'ثالث',
  'رابع',
  'اخر',
  'عين',
  'راس',
  'نار',
  'سنه',
  'عام',
  'برج',
};

/// Words after a weekday that make it part of a name.
const Set<String> notAfterWeekday = <String>{
  'prayer', 'prayers', 'times', 'school', 'blues', 'motivation', 'roast', 'addams', 'sermon', //
  'mosque', 'market', 'mass', 'night live', 'night football', 'night lights', 'brunch club',
  'العظيمه', 'البيضاء', 'البيضا', 'السوداء', 'السودا', 'الحزينه', 'الاسود', 'الدامي',
  'الادني', 'الاقصي', 'الاعلي', 'الفاصل', 'المسموح',
};

/// Words after «اليوم» that make it "the ... day" rather than "today".
const Set<String> notAfterToday = <String>{
  'الوطني', 'العالمي', 'الدولي', 'الاول', 'الثاني', 'التاني', 'الثالث', 'التالت', 'الرابع', //
  'الخامس', 'السادس', 'السابع', 'الاخير', 'التالي', 'الدراسي', 'المفتوح', 'الكامل', 'الموعود',
  'السابق', 'المنشود', 'الاخر', 'show', 'is',
};

/// After a weekday: the one that is coming.
const Set<String> comingWords = <String>{
  'الجاي', 'الجايه', 'الجاييه', 'القادم', 'القادمه', 'المقبل', 'المقبله', 'الياي', 'اللي جاي', //
  'اللي جايه', 'يلي جاي', 'يلي جايه', 'الي جاي', 'الي جايه',
};

/// After a weekday: a week later than the coming one.
const Set<String> afterComingWords = <String>{
  'بعد الجاي', 'بعد القادم', 'اللي بعد الجاي', 'اللي بعده', 'اللي بعدو', 'يلي بعده', 'يلي بعدو', //
};

/// After a weekday: one that has gone.
const Set<String> pastWords = <String>{
  'الماضي', 'الماضيه', 'الفايت', 'الفايته', 'اللي فات', 'يلي فات', 'الي فات', 'السابق', //
  'اللي راح', 'يلي راح', 'last week', 'ago',
};

/// Next week, as a phrase of its own or after a weekday.
const Set<String> nextWeekWords = <String>{
  'next week', 'the next week', 'of next week', 'الاسبوع الجاي', 'الاسبوع القادم', //
  'الاسبوع المقبل', 'الاسبوع الياي', 'الاسبوع اللي جاي', 'الاسبوع يلي جاي', 'اسبوع الجاي',
  'الاسبوع الي جاي', 'من الاسبوع الجاي', 'من الاسبوع القادم',
};

/// This week, after a weekday.
const Set<String> thisWeekWords = <String>{'this week', 'هالاسبوع', 'هذا الاسبوع', 'هاد الاسبوع'};

/// Next month.
const Set<String> nextMonthWords = <String>{
  'next month', 'الشهر الجاي', 'الشهر القادم', 'الشهر المقبل', 'الشهر الياي', 'الشهر اللي جاي', //
  'الشهر يلي جاي',
};
