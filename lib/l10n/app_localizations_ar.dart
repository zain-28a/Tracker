// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Disciline';

  @override
  String get tabToday => 'اليوم';

  @override
  String get tabTrackers => 'المتتبعات';

  @override
  String get tabAnalytics => 'التحليلات';

  @override
  String get tabSettings => 'الإعدادات';

  @override
  String get actionAdd => 'إضافة';

  @override
  String get actionSave => 'حفظ';

  @override
  String get actionCancel => 'إلغاء';

  @override
  String get actionDone => 'تم';

  @override
  String get actionDelete => 'حذف';

  @override
  String get actionUndo => 'تراجع';

  @override
  String get actionEdit => 'تعديل';

  @override
  String get actionClose => 'إغلاق';

  @override
  String get actionBack => 'رجوع';

  @override
  String get timeAm => 'ص';

  @override
  String get timePm => 'م';

  @override
  String get unitHourShort => 'س';

  @override
  String get unitMinuteShort => 'د';

  @override
  String get unitSecondShort => 'ث';

  @override
  String get accountSection => 'الحساب';

  @override
  String get accountTitle => 'الحساب والمزامنة';

  @override
  String get accountRowSignedOut => 'لم تسجّل الدخول';

  @override
  String get accountRowSignedOutHint => 'سجّل الدخول لتجد سجلاتك على كل أجهزتك';

  @override
  String get accountSignIn => 'تسجيل الدخول';

  @override
  String get accountSignUp => 'إنشاء حساب';

  @override
  String get accountEmail => 'البريد الإلكتروني';

  @override
  String get accountPassword => 'كلمة المرور';

  @override
  String get accountPasswordHint => '10 أحرف على الأقل';

  @override
  String get accountPasswordShow => 'إظهار كلمة المرور';

  @override
  String get accountPasswordHide => 'إخفاء كلمة المرور';

  @override
  String get accountWorking => 'لحظة من فضلك';

  @override
  String get accountIntro =>
      'تبقى سجلاتك على هذا الجهاز وتعمل دون اتصال. ومع الحساب تُحفظ أيضاً في السحابة وتكون نفسها على كل أجهزتك.';

  @override
  String get accountMergeNote => 'تُضاف السجلات الموجودة على هذا الجهاز إلى الحساب، ولا يضيع شيء.';

  @override
  String accountConfirm(String email) {
    return 'أرسلنا رابطاً إلى $email. افتحه، ثم سجّل الدخول هنا.';
  }

  @override
  String get accountSignedInAs => 'الحساب المستخدم';

  @override
  String get accountStatus => 'المزامنة';

  @override
  String get accountSyncing => 'تجري المزامنة';

  @override
  String accountSyncedAt(String time) {
    return 'آخر مزامنة: $time';
  }

  @override
  String get accountNeverSynced => 'لم تتم المزامنة بعد';

  @override
  String get accountSyncNow => 'مزامنة الآن';

  @override
  String get accountSyncNowHint => 'يزامن التطبيق أيضاً من تلقاء نفسه بعد كل تغيير';

  @override
  String get accountSignOut => 'تسجيل الخروج';

  @override
  String get accountSignOutHint => 'تبقى سجلاتك على هذا الجهاز';

  @override
  String get accountAddHere => 'إضافة إلى هذا الحساب';

  @override
  String get accountProblemOffline => 'لا يوجد اتصال. تغييراتك محفوظة هنا وستُرسل لاحقاً.';

  @override
  String get accountProblemOfflineForm => 'لا يوجد اتصال. تحقق من الإنترنت وحاول من جديد.';

  @override
  String get accountProblemService => 'لم تستجب الخدمة كما يجب. حاول لاحقاً.';

  @override
  String get accountProblemCredentials => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get accountProblemUnconfirmed => 'افتح أولاً الرابط الذي أرسلناه إلى بريدك.';

  @override
  String get accountProblemTaken => 'لهذا البريد حساب سابق. سجّل الدخول به.';

  @override
  String get accountProblemEmail => 'أدخل بريداً إلكترونياً صحيحاً.';

  @override
  String get accountProblemPassword => 'اختر كلمة مرور أطول أو أقل شيوعاً.';

  @override
  String get accountProblemAttempts => 'محاولات كثيرة. انتظر بضع دقائق ثم حاول من جديد.';

  @override
  String get accountProblemSession => 'انتهت جلستك. سجّل الدخول من جديد لتستمر المزامنة.';

  @override
  String get accountProblemOther =>
      'السجلات على هذا الجهاز تخص حساباً آخر. أضفها إلى هذا الحساب أيضاً، أو سجّل الخروج.';

  @override
  String get accountProblemUpdate =>
      'يستخدم جهاز آخر إصداراً أحدث. حدّث التطبيق هنا لتستمر المزامنة.';

  @override
  String get accountForgot => 'هل نسيت كلمة المرور؟';

  @override
  String get accountResetIntro =>
      'نرسل رمزاً إلى بريدك، وبه تختار كلمة مرور جديدة. ويُسجَّل خروجك من أجهزتك الأخرى.';

  @override
  String get accountResetSend => 'إرسال الرمز';

  @override
  String accountResetSent(String email) {
    return 'إن كان للبريد $email حساب فالرمز في طريقه إليك. أدخله هنا مع كلمة المرور الجديدة.';
  }

  @override
  String get accountResetCode => 'الرمز من البريد';

  @override
  String get accountNewPassword => 'كلمة المرور الجديدة';

  @override
  String get accountResetSave => 'حفظ وتسجيل الدخول';

  @override
  String get accountDelete => 'حذف الحساب';

  @override
  String get accountDeleteIntro =>
      'يحذف هذا حسابك وكل ما فيه من السحابة نهائياً. تبقى السجلات على هذا الجهاز وعلى أجهزتك الأخرى، لكنها لا تُزامَن بعد ذلك.';

  @override
  String get accountDeletePassword => 'كلمة المرور للتأكيد';

  @override
  String get accountDeleted => 'حُذف الحساب. سجلاتك ما زالت على هذا الجهاز.';

  @override
  String get accountProblemPasswordEmpty => 'أدخل كلمة المرور.';

  @override
  String get accountProblemPasswordWrong => 'كلمة المرور غير صحيحة.';

  @override
  String get accountProblemCode => 'الرمز غير صحيح أو انتهت مدته. تحقق منه أو اطلب رمزاً جديداً.';

  @override
  String get accountProblemClosed => 'لا يمكن إنشاء حسابات جديدة حالياً.';

  @override
  String get accountProblemFull => 'امتلأ الحساب. تبقى التغييرات الجديدة على هذا الجهاز.';

  @override
  String get agendaNew => 'موعد جديد';

  @override
  String get agendaEdit => 'تعديل الموعد';

  @override
  String get agendaDelete => 'حذف الموعد';

  @override
  String get agendaGone => 'لم يعد هذا الموعد موجودًا.';

  @override
  String get agendaSaveFailed => 'تعذّر حفظ الموعد. حاول مرة أخرى.';

  @override
  String get agendaTitle => 'العنوان';

  @override
  String get agendaTitleHint => 'ما الموعد؟';

  @override
  String get agendaTitleMissing => 'اكتب عنوانًا.';

  @override
  String get agendaEndsBeforeStart => 'ينتهي الموعد قبل أن يبدأ.';

  @override
  String get agendaNeverHappens => 'لا يقع الموعد أبدًا مع هذا التكرار.';

  @override
  String get agendaWhen => 'متى';

  @override
  String get agendaAllDay => 'طوال اليوم';

  @override
  String agendaAllDayUntil(String day) {
    return 'طوال اليوم، ينتهي $day';
  }

  @override
  String get agendaStarts => 'يبدأ';

  @override
  String get agendaEnds => 'ينتهي';

  @override
  String agendaFirstOn(String day) {
    return 'أول موعد يوم $day.';
  }

  @override
  String get agendaDetails => 'التفاصيل';

  @override
  String get agendaPlace => 'المكان';

  @override
  String get agendaNote => 'ملاحظة';

  @override
  String get agendaNow => 'الآن';

  @override
  String get agendaToday => 'المواعيد';

  @override
  String get agendaChangeRepeating => 'الموعد متكرر. ماذا تعدّل؟';

  @override
  String get agendaDeleteRepeating => 'الموعد متكرر. ماذا تحذف؟';

  @override
  String agendaAddedToast(String title) {
    return 'أُضيف: $title';
  }

  @override
  String agendaAddedOnToast(String day, String title) {
    return 'أُضيف ($day): $title';
  }

  @override
  String agendaSavedToast(String title) {
    return 'حُفظ: $title';
  }

  @override
  String agendaDeletedToast(String title) {
    return 'حُذف: $title';
  }

  @override
  String get analyticsPeriodDay => 'يوم';

  @override
  String get analyticsPeriodWeek => 'أسبوع';

  @override
  String get analyticsPeriodMonth => 'شهر';

  @override
  String get analyticsPeriodYear => 'سنة';

  @override
  String analyticsCurrentPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'اليوم',
      'week': 'هذا الأسبوع',
      'month': 'هذا الشهر',
      'other': 'هذه السنة',
    });
    return '$_temp0';
  }

  @override
  String analyticsBackToCurrent(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'العودة إلى اليوم',
      'week': 'العودة إلى هذا الأسبوع',
      'month': 'العودة إلى هذا الشهر',
      'other': 'العودة إلى هذه السنة',
    });
    return '$_temp0';
  }

  @override
  String analyticsPreviousPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'اليوم السابق',
      'week': 'الأسبوع السابق',
      'month': 'الشهر السابق',
      'other': 'السنة السابقة',
    });
    return '$_temp0';
  }

  @override
  String analyticsNextPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'اليوم التالي',
      'week': 'الأسبوع التالي',
      'month': 'الشهر التالي',
      'other': 'السنة التالية',
    });
    return '$_temp0';
  }

  @override
  String analyticsDateRange(String first, String last) {
    return '$first – $last';
  }

  @override
  String analyticsFieldValue(String field, String value) {
    return '$field: $value';
  }

  @override
  String get analyticsOverall => 'الالتزام العام';

  @override
  String analyticsPercentValue(String percent) {
    return '$percent%';
  }

  @override
  String get analyticsPercentSign => '%';

  @override
  String analyticsChange(String period, String change) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': '$change عن اليوم السابق',
      'week': '$change عن الأسبوع السابق',
      'month': '$change عن الشهر السابق',
      'other': '$change عن السنة السابقة',
    });
    return '$_temp0';
  }

  @override
  String analyticsNoChange(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'day': 'مثل اليوم السابق',
      'week': 'مثل الأسبوع السابق',
      'month': 'مثل الشهر السابق',
      'other': 'مثل السنة السابقة',
    });
    return '$_temp0';
  }

  @override
  String analyticsOverallChart(String range, String percent) {
    return 'الالتزام، $range: $percent% إجمالًا.';
  }

  @override
  String analyticsDayChart(String date, String first, String last) {
    return 'مسار الالتزام يوم $date، من $first% إلى $last%.';
  }

  @override
  String get analyticsNothingScheduled => 'لا أهداف مجدولة في هذه الفترة.';

  @override
  String get analyticsNoGoals => 'حدّد هدفًا لأحد المتتبعات ليظهر التزامك هنا.';

  @override
  String get analyticsEmpty => 'تبدأ التحليلات مع أول متتبع تنشئه.';

  @override
  String get analyticsCreateTracker => 'إنشاء متتبع';

  @override
  String get analyticsBreakdown => 'حسب التصنيف';

  @override
  String get analyticsBreakdownTrackers => 'حسب المتتبع';

  @override
  String get analyticsNoCategory => 'بلا تصنيف';

  @override
  String get analyticsListSeparator => '، ';

  @override
  String get analyticsArchived => 'مؤرشف';

  @override
  String analyticsTrackerDays(int met, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total يوم',
      many: '$total يومًا',
      few: '$total أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return 'تحقق في $met من أصل $_temp0';
  }

  @override
  String analyticsNoGoal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تسجيل',
      many: '$count تسجيلًا',
      few: '$count تسجيلات',
      two: 'تسجيلان',
      one: 'تسجيل واحد',
      zero: 'لا تسجيلات',
    );
    return 'بلا هدف، $_temp0';
  }

  @override
  String get analyticsNoScheduledDays => 'لا أيام مجدولة';

  @override
  String get analyticsExpandHint => 'عرض المتتبعات';

  @override
  String get analyticsCollapseHint => 'إخفاء المتتبعات';

  @override
  String analyticsSummaryAllMetInDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حققت الأهداف كلها، وعددها $count.',
      few: 'حققت الأهداف الـ$count كلها.',
      two: 'حققت الهدفين معًا.',
    );
    return '$_temp0';
  }

  @override
  String get analyticsSummaryAllMet => 'حققت كل أهدافك في كل يوم مجدول.';

  @override
  String analyticsSummaryMoreTime(String period, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'سجّلت في «$name» $amount أكثر من الأسبوع السابق.',
      'month': 'سجّلت في «$name» $amount أكثر من الشهر السابق.',
      'other': 'سجّلت في «$name» $amount أكثر من السنة السابقة.',
    });
    return '$_temp0';
  }

  @override
  String analyticsSummaryImproved(String period, String name, int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points نقطة',
      many: '$points نقطة',
      few: '$points نقاط',
    );
    String _temp1 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points نقطة',
      many: '$points نقطة',
      few: '$points نقاط',
    );
    String _temp2 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points نقطة',
      many: '$points نقطة',
      few: '$points نقاط',
    );
    String _temp3 = intl.Intl.selectLogic(period, {
      'week': 'ارتفع الالتزام في «$name» $_temp0 عن الأسبوع السابق.',
      'month': 'ارتفع الالتزام في «$name» $_temp1 عن الشهر السابق.',
      'other': 'ارتفع الالتزام في «$name» $_temp2 عن السنة السابقة.',
    });
    return '$_temp3';
  }

  @override
  String analyticsSummaryWithinLimit(String name, int met, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total يوم',
      many: '$total يومًا',
      few: '$total أيام',
    );
    return 'التزمت بحد «$name» في $met من أصل $_temp0.';
  }

  @override
  String analyticsSummaryBestDay(String day, int percent) {
    return 'كان أفضل أيامك يوم $day بنسبة $percent%.';
  }

  @override
  String analyticsSummaryStrongest(String name, int percent) {
    return 'أعلى نسبة التزام كانت في «$name»: $percent%.';
  }

  @override
  String get analyticsTotalTime => 'الوقت الكلي';

  @override
  String get analyticsTotal => 'المجموع';

  @override
  String get analyticsAverage => 'المتوسط';

  @override
  String get analyticsAverageTime => 'متوسط الوقت';

  @override
  String get analyticsDaysDone => 'الأيام المنجزة';

  @override
  String get analyticsEntryCount => 'التسجيلات';

  @override
  String get analyticsDailyAverage => 'متوسط اليوم المسجَّل';

  @override
  String get analyticsAverageStart => 'متوسط وقت البدء';

  @override
  String get analyticsAverageEnd => 'متوسط وقت الانتهاء';

  @override
  String get analyticsStartSpread => 'تفاوت وقت البدء';

  @override
  String get analyticsEndSpread => 'تفاوت وقت الانتهاء';

  @override
  String get analyticsTimeSpread => 'تفاوت الوقت';

  @override
  String get analyticsRateCaption => 'آخر 30 يومًا';

  @override
  String analyticsRateOf(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total يوم',
      many: '$total يومًا',
      few: '$total أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return 'من $_temp0';
  }

  @override
  String get analyticsCurrentStreak => 'السلسلة الحالية';

  @override
  String get analyticsLongestStreak => 'أطول سلسلة';

  @override
  String analyticsDayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يوم',
      many: 'يومًا',
      few: 'أيام',
      two: 'يومان',
      one: 'يوم',
      zero: 'يوم',
    );
    return '$_temp0';
  }

  @override
  String analyticsOutOf(int max) {
    return '/ $max';
  }

  @override
  String get analyticsNothingLogged => 'لا تسجيلات في هذه الفترة.';

  @override
  String get analyticsDone => 'تم';

  @override
  String get analyticsNotDone => 'لم يتم';

  @override
  String get analyticsSkipped => 'يوم متخطّى';

  @override
  String get analyticsOptions => 'الخيارات';

  @override
  String analyticsTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة',
      many: '$count مرة',
      few: '$count مرات',
      two: 'مرتان',
      one: 'مرة واحدة',
      zero: 'ولا مرة',
    );
    return '$_temp0';
  }

  @override
  String analyticsHeatmap(String year) {
    return 'سنة $year';
  }

  @override
  String analyticsHeatmapLabel(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم مسجل',
      many: '$count يومًا مسجلًا',
      few: '$count أيام مسجلة',
      two: 'يومان مسجلان',
      one: 'يوم واحد مسجل',
      zero: 'لا أيام مسجلة',
    );
    return 'تقويم سنة $year: $_temp0.';
  }

  @override
  String get analyticsLess => 'أقل';

  @override
  String get analyticsMore => 'أكثر';

  @override
  String analyticsEntriesOf(String date) {
    return 'تسجيلات $date';
  }

  @override
  String get analyticsNoEntriesHere => 'لا تسجيلات هنا.';

  @override
  String get analyticsShowAll => 'عرض الكل';

  @override
  String get analyticsShowMore => 'عرض المزيد';

  @override
  String analyticsTrackerChart(String name, String range, String value) {
    return '$name، $range: $value.';
  }

  @override
  String get analyticsTrackerGone => 'لم يعد هذا المتتبع موجودًا.';

  @override
  String get arrangeTitle => 'الترتيب';

  @override
  String get arrangeHint => 'اسحب لتغيير الترتيب، واضغط على العين للإخفاء أو الإظهار.';

  @override
  String get arrangeDone => 'تم';

  @override
  String get arrangeButton => 'رتّب الأقسام';

  @override
  String get arrangeHidden => 'المخفية';

  @override
  String get arrangeAllHidden => 'كل الأقسام مخفية.';

  @override
  String arrangeHide(String name) {
    return 'أخفِ $name';
  }

  @override
  String arrangeShow(String name) {
    return 'أظهر $name';
  }

  @override
  String get arrangeMoveUp => 'انقل إلى الأعلى';

  @override
  String get arrangeMoveDown => 'انقل إلى الأسفل';

  @override
  String get arrangeDayStrip => 'خط اليوم';

  @override
  String get arrangeAdherence => 'الالتزام';

  @override
  String get arrangeTimers => 'المؤقتات الجارية';

  @override
  String get arrangePlan => 'خطة اليوم';

  @override
  String get arrangeTrackers => 'المتتبعات';

  @override
  String get arrangeAppointments => 'المواعيد';

  @override
  String get arrangeQuickNote => 'ملاحظة سريعة';

  @override
  String get arrangeSummary => 'جملة الملخص';

  @override
  String get arrangeBreakdown => 'الأصناف والمتتبعات';

  @override
  String get arrangeInsights => 'التقارير والرؤى';

  @override
  String get arrangeTabSections => 'الأقسام';

  @override
  String get arrangeTrackersHint => 'اسحب لإعادة الترتيب. تتبع المكتبة الترتيب نفسه.';

  @override
  String get autoFillTitle => 'التعبئة التلقائية';

  @override
  String get autoFillScreenTime => 'من وقت الشاشة';

  @override
  String get autoFillScreenTimeHint => 'مدة استخدامك للتطبيقات على هذا الهاتف كل يوم';

  @override
  String get autoFillSleep => 'من نوم ساعتك';

  @override
  String get autoFillSleepHint => 'النوم الذي ترسله ساعتك إلى Health Connect';

  @override
  String get autoFillPrivacyScreenTime =>
      'يصبح مجموع اليوم تسجيلًا عاديًا في هذا المتتبع: يُحفظ ويُصدَّر ويُزامَن مع حسابك إن كان لديك حساب. أما أسماء التطبيقات فلا تُحفظ أبدًا. وما تسجّله بنفسك له الأولوية دائمًا.';

  @override
  String get autoFillPrivacySleep =>
      'يصبح نومك تسجيلًا عاديًا في هذا المتتبع: يُحفظ ويُصدَّر ويُزامَن مع حسابك إن كان لديك حساب. وما تسجّله بنفسك له الأولوية دائمًا.';

  @override
  String autoFillOfferScreenTime(String name) {
    return 'يمكن للمتتبع «$name» أن يحسب وقت هاتفك تلقائيًا';
  }

  @override
  String autoFillOfferSleep(String name) {
    return 'يمكن للمتتبع «$name» أن يأخذ نومك من ساعتك تلقائيًا';
  }

  @override
  String get autoFillTurnOn => 'تفعيل التعبئة التلقائية';

  @override
  String get autoFillNotNow => 'ليس الآن';

  @override
  String autoFillStopped(String name) {
    return 'التعبئة التلقائية للمتتبع «$name» لا تعمل';
  }

  @override
  String get autoFillOffScreenTime => 'قراءة وقت الشاشة متوقفة على هذا الجهاز.';

  @override
  String get autoFillOffSleep => 'القراءة من Health Connect متوقفة على هذا الجهاز.';

  @override
  String get autoFillTurnReadingOn => 'تفعيل';

  @override
  String get autoFillElsewhere => 'يعبّئ هاتفك الأندرويد هذا المتتبع، ولا يستطيع هذا الجهاز ذلك.';

  @override
  String get autoFillEmptyScreenTime =>
      'لم يسجّل أندرويد أي استخدام للتطبيقات بعد. استخدم الهاتف قليلًا ثم عُد إلى هنا.';

  @override
  String get autoFillEmptySleep =>
      'تم الربط مع Health Connect، لكن لا يوجد فيه نوم من آخر 4 أسابيع. في تطبيق Mi Fitness فعّل المزامنة مع Health Connect واسمح بالنوم، ثم افتح Health Connect وتأكد من ظهور نومك فيه.';

  @override
  String get autoFillReadyScreenTime => 'تُحدَّث القيمة كلما فتحت التطبيق.';

  @override
  String get autoFillReadySleep =>
      'تُحدَّث القيمة كلما فتحت التطبيق. ويُحسب النوم لليوم الذي بدأ فيه.';

  @override
  String get autoFillFailed => 'قُرئت القيم لكن تعذّر حفظها.';

  @override
  String get autoFillEntry => 'تعبئة تلقائية';

  @override
  String get entryPreviousDay => 'اليوم السابق';

  @override
  String get entryNextDay => 'اليوم التالي';

  @override
  String get entryPickDay => 'اختيار يوم';

  @override
  String get entryToday => 'اليوم';

  @override
  String get entryYesterday => 'أمس';

  @override
  String get entryPreviousMonth => 'الشهر السابق';

  @override
  String get entryNextMonth => 'الشهر التالي';

  @override
  String entryDayLogged(String day) {
    return '$day، فيه تسجيلات';
  }

  @override
  String entryDaySkipped(String day) {
    return '$day، يوم متخطّى';
  }

  @override
  String get entryTotal => 'المجموع';

  @override
  String get entryAverage => 'المتوسط';

  @override
  String get entryLatestTime => 'الوقت';

  @override
  String get entryCount => 'التسجيلات';

  @override
  String get entryStatus => 'الحالة';

  @override
  String get entryDone => 'تم';

  @override
  String get entryNotDone => 'لم يتم';

  @override
  String get entryNothingYet => 'لا شيء بعد';

  @override
  String entryGoalAtLeast(String value) {
    return 'الهدف: $value';
  }

  @override
  String entryGoalAtMost(String value) {
    return 'الحد: $value';
  }

  @override
  String entryGoalBetween(String lower, String upper) {
    return 'الهدف: من $lower إلى $upper';
  }

  @override
  String entryGoalAfter(String time) {
    return 'الهدف: $time أو بعدها';
  }

  @override
  String entryGoalBefore(String time) {
    return 'الهدف: $time أو قبلها';
  }

  @override
  String get entryListTitle => 'التسجيلات';

  @override
  String get entryEditing => 'تعديل تسجيل';

  @override
  String entryEditRow(String value) {
    return 'تعديل التسجيل: $value';
  }

  @override
  String get entrySaveChanges => 'حفظ التعديل';

  @override
  String get entryDeleted => 'حُذف التسجيل';

  @override
  String get entrySkipDay => 'تخطي هذا اليوم';

  @override
  String get entrySkippedNote => 'هذا اليوم متخطّى ولا يدخل في الحساب.';

  @override
  String get entryUndoSkip => 'إلغاء التخطي';

  @override
  String get entryAddValue => 'إضافة';

  @override
  String entryClearValue(String field) {
    return 'مسح $field';
  }

  @override
  String get entryYes => 'نعم';

  @override
  String get entryNo => 'لا';

  @override
  String get entryStart => 'البداية';

  @override
  String get entryEnd => 'النهاية';

  @override
  String get entryHours => 'الساعات';

  @override
  String get entryMinutes => 'الدقائق';

  @override
  String get entryPeriod => 'صباحًا أو مساءً';

  @override
  String get entryWheels => 'العجلات';

  @override
  String get entryKeypad => 'لوحة الأرقام';

  @override
  String get entryPadDelete => 'حذف رقم';

  @override
  String get entryPadPoint => 'الفاصلة العشرية';

  @override
  String entryIncrease(String field) {
    return 'زيادة $field';
  }

  @override
  String entryDecrease(String field) {
    return 'إنقاص $field';
  }

  @override
  String entryTypeNumber(String field) {
    return 'كتابة $field';
  }

  @override
  String get entryRangeAhead => 'لم يحن هذا الوقت بعد. اختر وقتًا أو يومًا أسبق.';

  @override
  String get entryRangeEmpty => 'البداية والنهاية متطابقتان.';

  @override
  String entryRatingOf(int value, int max) {
    return '$value من $max';
  }

  @override
  String get entryTextHint => 'اكتب هنا';

  @override
  String get entryTimerStart => 'بدء المؤقت';

  @override
  String get entryTimerRunning => 'المؤقت يعمل';

  @override
  String get entryTimerPaused => 'المؤقت متوقف مؤقتًا';

  @override
  String entryTimerStartedAt(String time) {
    return 'بدأ الساعة $time';
  }

  @override
  String entryTimerPausedAt(String time) {
    return 'توقف الساعة $time';
  }

  @override
  String get entryTimerPause => 'إيقاف مؤقت';

  @override
  String get entryTimerResume => 'استئناف';

  @override
  String get entryTimerFinish => 'اضغط مطولًا للإنهاء';

  @override
  String get entryTimerKeepHolding => 'استمر في الضغط للإنهاء';

  @override
  String get entryTimerFinishAction => 'إنهاء المؤقت';

  @override
  String get entryTimerDiscard => 'تجاهل';

  @override
  String get entryTimerDiscarded => 'تم تجاهل المؤقت';

  @override
  String entryTimerLogged(String duration, String tracker) {
    return 'سُجّلت مدة $duration في $tracker';
  }

  @override
  String get entryTimerReplaceTitle => 'لهذا اليوم تسجيل سابق';

  @override
  String entryTimerReplaceNote(String tracker, String value) {
    return 'يحفظ $tracker تسجيلًا واحدًا في اليوم، وهو الآن $value. عند إنهاء المؤقت تحل المدة الجديدة محله.';
  }

  @override
  String entryTimerWillReplace(String value) {
    return 'لهذا اليوم تسجيل مدته $value. إنهاء المؤقت يستبدله.';
  }

  @override
  String get entryTimerStartAnyway => 'بدء على أي حال';

  @override
  String get entryAddTitle => 'إضافة سريعة';

  @override
  String get entryAddCaption => 'سجّل في متتبع';

  @override
  String get entryAddSearch => 'البحث في المتتبعات';

  @override
  String get entryAddNoMatch => 'لا يوجد متتبع بهذا الاسم.';

  @override
  String get entryAddEmpty => 'أنشئ متتبعًا لتبدأ التسجيل.';

  @override
  String get entryAddNewTracker => 'متتبع جديد';

  @override
  String entryAddLogTo(String tracker) {
    return 'التسجيل في $tracker';
  }

  @override
  String entryAddLogToDone(String tracker) {
    return 'التسجيل في $tracker، تم اليوم';
  }

  @override
  String entryAddLogToTiming(String tracker) {
    return 'التسجيل في $tracker، المؤقت قائم';
  }

  @override
  String get healthTitle => 'النوم ونبض القلب';

  @override
  String get healthSleep => 'النوم';

  @override
  String get healthHeart => 'نبض القلب';

  @override
  String get healthSwitch => 'القراءة من Health Connect';

  @override
  String get healthSwitchHint => 'بيانات ساعتك';

  @override
  String get healthExplanation =>
      'يقرأ Disciline النوم ونبض القلب فقط من Health Connect، ليعرضهما لك في التحليلات. لا يكتب فيه شيئًا، وتبقى هذه البيانات على جهازك: لا تُحفظ ولا تُصدَّر ولا تُزامَن، إلا نوم متتبع اخترت أن يُعبَّأ من ساعتك. إن كانت ساعتك Redmi ففعّل المزامنة مع Health Connect في تطبيق Mi Fitness. ولسحب الإذن افتح Health Connect.';

  @override
  String get healthConnected => 'تم الربط.';

  @override
  String get healthUnavailable => 'لا يمكن استخدام Health Connect على هذا الجهاز.';

  @override
  String get healthNeedsInstall => 'يجب تثبيت Health Connect أو تحديثه أولًا.';

  @override
  String get healthNeedsPermission =>
      'القراءة غير مسموحة. إن لم تظهر شاشة الإذن فافتح Health Connect واسمح لتطبيق Disciline من هناك.';

  @override
  String get healthRefused =>
      'ما زالت القراءة غير مسموحة، وقد لا يسألك أندرويد مرة أخرى. افتح Health Connect، واختر Disciline من أذونات التطبيقات، واسمح بقراءة النوم ونبض القلب.';

  @override
  String get healthOpenSettings => 'فتح Health Connect';

  @override
  String get healthFailed => 'تعذّرت قراءة البيانات.';

  @override
  String get healthSleepDenied => 'قراءة النوم غير مسموحة.';

  @override
  String get healthHeartDenied => 'قراءة نبض القلب غير مسموحة.';

  @override
  String get healthAllow => 'السماح بالقراءة';

  @override
  String get healthInstall => 'تثبيت أو تحديث';

  @override
  String get healthRetry => 'إعادة المحاولة';

  @override
  String get healthNoSleep => 'لم يُسجَّل نوم في آخر 7 أيام.';

  @override
  String get healthNoHeart => 'لم يُسجَّل نبض في آخر 7 أيام.';

  @override
  String get healthNoData => 'لا توجد بيانات';

  @override
  String get healthSleepChart => 'مدة النوم في آخر 7 أيام';

  @override
  String get healthHeartChart => 'متوسط نبض القلب في آخر 7 أيام';

  @override
  String get healthDayNote =>
      'يُحسب النوم لليوم الذي بدأ فيه. ويبدأ اليوم في الساعة المحددة في الإعدادات.';

  @override
  String healthSleepOn(String day) {
    return 'النوم · $day';
  }

  @override
  String healthHeartOn(String day) {
    return 'متوسط النبض · $day';
  }

  @override
  String healthRange(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String get healthJoin => '، ';

  @override
  String healthBpm(String value) {
    return '$value نبضة/د';
  }

  @override
  String healthMinMax(String min, String max) {
    return 'الأدنى $min · الأعلى $max';
  }

  @override
  String get insightsTitle => 'أبعد من هذه الفترة';

  @override
  String get insightsTrend => 'الاتجاه';

  @override
  String get insightsRhythm => 'الإيقاع';

  @override
  String get insightsRecords => 'الأرقام القياسية';

  @override
  String get insightsRelations => 'العلاقات';

  @override
  String get insightsRelation => 'علاقة';

  @override
  String get insightsCompare => 'المقارنة';

  @override
  String get insightsCompareLine => 'أي فترتين جنبًا إلى جنب';

  @override
  String get insightsTasks => 'المهام';

  @override
  String get insightsLater => 'يحتاج إلى أسابيع أخرى';

  @override
  String get insightsRising => 'صاعد';

  @override
  String get insightsFalling => 'نازل';

  @override
  String get insightsSteady => 'مستقر';

  @override
  String get insightsEven => 'الأيام متقاربة';

  @override
  String insightsHardest(String day) {
    return 'الأصعب: $day';
  }

  @override
  String insightsStrongest(String day) {
    return 'الأقوى: $day';
  }

  @override
  String insightsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: 'لا أيام',
    );
    return '$_temp0';
  }

  @override
  String insightsShareOfDays(String percent) {
    return '$percent من الأيام';
  }

  @override
  String insightsLastWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'آخر $count أسبوع',
      many: 'آخر $count أسبوعًا',
      few: 'آخر $count أسابيع',
      two: 'آخر أسبوعين',
      one: 'آخر أسبوع',
    );
    return '$_temp0';
  }

  @override
  String get insightsSlight => 'طفيف';

  @override
  String get insightsClear => 'واضح';

  @override
  String get insightsStrong => 'قوي';

  @override
  String get insightsNoRecords =>
      'تظهر الأرقام القياسية حين يصبح هناك ما تُقارن به، أي بعد نحو أسبوع من التسجيل.';

  @override
  String get insightsRecordsNote =>
      'عند التساوي يبقى الرقم لليوم الأسبق. ولا تدخل المقادير المسجلة بوحدة سابقة.';

  @override
  String get insightsBestDay => 'أفضل يوم';

  @override
  String get insightsLowestDay => 'أقل يوم';

  @override
  String get insightsBestWeek => 'أفضل أسبوع';

  @override
  String get insightsLongestRun => 'أطول سلسلة';

  @override
  String get insightsLongestSession => 'أطول جلسة';

  @override
  String insightsTimesInARow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة متتالية',
      many: '$count مرة متتالية',
      few: '$count مرات متتالية',
      two: 'مرتان متتاليتان',
      one: 'مرة واحدة',
      zero: 'ولا مرة',
    );
    return '$_temp0';
  }

  @override
  String get insightsEverything => 'الكل';

  @override
  String get insightsWeekdays => 'أيام الأسبوع';

  @override
  String get insightsWeekdaysLater => 'بعد ثلاثة أسابيع يمكن مقارنة أيام الأسبوع هنا.';

  @override
  String get insightsNoWeekday => 'لا يوم في الأسبوع يختلف عن غيره اختلافًا حقيقيًا.';

  @override
  String insightsWeekdayWeak(String day, String value, String rest) {
    return 'أقل الأيام بوضوح يوم $day: $value، ومتوسط غيره $rest.';
  }

  @override
  String insightsWeekdayStrong(String day, String value, String rest) {
    return 'أعلى الأيام بوضوح يوم $day: $value، ومتوسط غيره $rest.';
  }

  @override
  String get insightsHoursOf => 'ساعات اليوم';

  @override
  String get insightsHoursLogged => 'أوقات التسجيل';

  @override
  String get insightsHoursLater => 'تكفي عشرة تسجيلات خلال أسبوع لتظهر الساعات هنا.';

  @override
  String get insightsNoHour => 'موزع على اليوم، ولا ساعات تبرز فيه.';

  @override
  String insightsPeak(String percent, String hours) {
    return 'يقع $percent منه في $hours.';
  }

  @override
  String get insightsLoggedNote => 'هذه أوقات التسجيل، وليست دائمًا أوقات الفعل نفسه.';

  @override
  String insightsNoRelations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لا شيء مؤكد بعد. يُقارن متتبعان حين يجتمعان في $count يوم، ولا يظهر إلا ما يُستبعد أن يكون مصادفة.',
      many:
          'لا شيء مؤكد بعد. يُقارن متتبعان حين يجتمعان في $count يومًا، ولا يظهر إلا ما يُستبعد أن يكون مصادفة.',
      few:
          'لا شيء مؤكد بعد. يُقارن متتبعان حين يجتمعان في $count أيام، ولا يظهر إلا ما يُستبعد أن يكون مصادفة.',
    );
    return '$_temp0';
  }

  @override
  String get insightsNotACause =>
      'تحرّك أمرين معًا لا يثبت أن أحدهما سبب للآخر، فقد يكون وراءهما أمر ثالث.';

  @override
  String insightsPair(String first, String second) {
    return '$first و$second';
  }

  @override
  String insightsPairNext(String first, String second) {
    return '$first، ثم $second في اليوم التالي';
  }

  @override
  String insightsLink(int count, String strength) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ارتباط $strength خلال $count يوم',
      many: 'ارتباط $strength خلال $count يومًا',
      few: 'ارتباط $strength خلال $count أيام',
    );
    return '$_temp0';
  }

  @override
  String get insightsOtherDays => 'في بقية الأيام';

  @override
  String insightsWithMore(String name) {
    return 'في الأيام التي زاد فيها مقدار «$name»';
  }

  @override
  String insightsWithDone(String name) {
    return 'في الأيام التي أُنجز فيها هدف «$name»';
  }

  @override
  String insightsWithLater(String name) {
    return 'في الأيام التي تأخر فيها وقت «$name»';
  }

  @override
  String insightsAfterMore(String name) {
    return 'بعد الأيام التي زاد فيها مقدار «$name»';
  }

  @override
  String insightsAfterDone(String name) {
    return 'بعد الأيام التي أُنجز فيها هدف «$name»';
  }

  @override
  String insightsAfterLater(String name) {
    return 'بعد الأيام التي تأخر فيها وقت «$name»';
  }

  @override
  String get insightsDaysBehind => 'الأيام وراء ذلك';

  @override
  String get insightsRelationGone => 'لم تعد التسجيلات الأخيرة تدعم هذه العلاقة.';

  @override
  String insightsRelationHow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'من آخر $count يوم. تُستبعد الأيام التي لم يُسجَّل فيها شيء، وكذلك أثر الصعود أو النزول العام عبر الأشهر.',
      many:
          'من آخر $count يومًا. تُستبعد الأيام التي لم يُسجَّل فيها شيء، وكذلك أثر الصعود أو النزول العام عبر الأشهر.',
      few:
          'من آخر $count أيام. تُستبعد الأيام التي لم يُسجَّل فيها شيء، وكذلك أثر الصعود أو النزول العام عبر الأشهر.',
    );
    return '$_temp0';
  }

  @override
  String get insightsWeekByWeek => 'الالتزام أسبوعًا بأسبوع';

  @override
  String insightsTrendLater(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُحدَّد الاتجاه بعد $count أسبوع.',
      many: 'يُحدَّد الاتجاه بعد $count أسبوعًا.',
      few: 'يُحدَّد الاتجاه بعد $count أسابيع.',
    );
    return '$_temp0';
  }

  @override
  String insightsTrendUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في صعود بنحو $count نقطة خلال هذه الأسابيع.',
      many: 'في صعود بنحو $count نقطة خلال هذه الأسابيع.',
      few: 'في صعود بنحو $count نقاط خلال هذه الأسابيع.',
      two: 'في صعود بنحو نقطتين خلال هذه الأسابيع.',
      one: 'في صعود بنحو نقطة واحدة خلال هذه الأسابيع.',
    );
    return '$_temp0';
  }

  @override
  String insightsTrendDown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في نزول بنحو $count نقطة خلال هذه الأسابيع.',
      many: 'في نزول بنحو $count نقطة خلال هذه الأسابيع.',
      few: 'في نزول بنحو $count نقاط خلال هذه الأسابيع.',
      two: 'في نزول بنحو نقطتين خلال هذه الأسابيع.',
      one: 'في نزول بنحو نقطة واحدة خلال هذه الأسابيع.',
    );
    return '$_temp0';
  }

  @override
  String get insightsTrendSteady => 'ترتفع الأسابيع وتنخفض، ولا اتجاه واضحًا.';

  @override
  String get insightsRunning => 'مستمر الآن';

  @override
  String insightsSince(String day) {
    return 'منذ $day';
  }

  @override
  String get insightsReturning => 'العودة بعد يوم فائت';

  @override
  String get insightsReturningNote => 'كم مرة تحقق الهدف من جديد في أول فرصة.';

  @override
  String insightsReturned(int part, int whole) {
    return '$part من $whole في أول فرصة';
  }

  @override
  String get insightsReturnDays => 'الأيام التي عدت فيها';

  @override
  String get insightsFirstPeriod => 'الفترة الأولى';

  @override
  String get insightsSecondPeriod => 'الفترة الثانية';

  @override
  String get insightsAnyDays => 'أيام محددة';

  @override
  String get insightsPickStart => 'اختر اليوم الأول';

  @override
  String get insightsPickEnd => 'اختر اليوم الأخير';

  @override
  String get insightsOtherLength => 'الفترتان غير متساويتين في الطول، فالمتوسطات أصدق من المجاميع.';

  @override
  String get insightsGoalChanged => '* تغيّر الهدف أو أيامه بين الفترتين.';

  @override
  String insightsPoints(int count, String change) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$change نقطة',
      many: '$change نقطة',
      few: '$change نقاط',
      two: '$change نقطة',
      one: '$change نقطة',
    );
    return '$_temp0';
  }

  @override
  String get insightsNoChange => 'لا تغيّر';

  @override
  String get insightsGoalsMet => 'أهداف تحققت';

  @override
  String get insightsTasksOnDay => 'مهام في يومها';

  @override
  String get insightsPerDay => 'في اليوم المسجَّل';

  @override
  String get insightsTasksApart => 'تُحسب المهام وحدها ولا تدخل في الالتزام العام.';

  @override
  String get insightsOnTheDay => 'ما أُنجز في يومه المخطط';

  @override
  String insightsOfPlanned(int part, int whole) {
    return '$part من $whole';
  }

  @override
  String insightsOfCount(int whole) {
    return 'من $whole';
  }

  @override
  String get insightsNoPlan => 'لا مهام مخططة في هذه الفترة.';

  @override
  String get insightsDeadlinesKept => 'مواعيد نهائية في وقتها';

  @override
  String get insightsDeadlinesMissed => 'مواعيد نهائية فائتة';

  @override
  String get insightsTimesEstimate => 'الفعلي مقابل التقدير';

  @override
  String get insightsEstimatesFit => 'تأخذ المهمة المعتادة نحو ما تتوقعه من وقت.';

  @override
  String insightsEstimatesShort(String percent) {
    return 'تأخذ المهمة المعتادة وقتًا أطول من توقعك بنسبة $percent%.';
  }

  @override
  String insightsEstimatesLong(String percent) {
    return 'تأخذ المهمة المعتادة وقتًا أقل من توقعك بنسبة $percent%.';
  }

  @override
  String get insightsEstimated => 'الوقت الفعلي والتقدير';

  @override
  String insightsActualOf(String actual, String estimate) {
    return '$actual / $estimate';
  }

  @override
  String get insightsSlipped => 'لم تُنجز في يومها';

  @override
  String get insightsFinished => 'كل المهام المنجزة';

  @override
  String insightsTaskDone(String day) {
    return 'أُنجزت $day';
  }

  @override
  String insightsTaskDue(String day) {
    return 'موعدها النهائي $day';
  }

  @override
  String get introDayTitle => 'يومك على خط واحد';

  @override
  String get introDayBody => 'ما أنجزته وما خططت له، جنبًا إلى جنب، من الصباح إلى الليل.';

  @override
  String get introTrackTitle => 'تابع ما تختاره';

  @override
  String get introTrackBody => 'لا شيء مُعدّ مسبقًا. أنشئ متتبعاتك بحقولها وأهدافها.';

  @override
  String get introOwnTitle => 'بياناتك تبقى معك';

  @override
  String get introOwnBody => 'كل شيء محفوظ على هذا الجهاز، ويمكنك تصدير نسخة منه في أي وقت.';

  @override
  String get introExampleStudy => 'الدراسة';

  @override
  String get introExampleWater => 'الماء';

  @override
  String get introExampleSport => 'الرياضة';

  @override
  String get introSkip => 'تخطّي';

  @override
  String get introNext => 'التالي';

  @override
  String get introStart => 'ابدأ';

  @override
  String introPage(int page, int count) {
    return 'الصفحة $page من $count';
  }

  @override
  String get libraryTasks => 'المهام';

  @override
  String get libraryNotes => 'الملاحظات';

  @override
  String get notesNew => 'ملاحظة جديدة';

  @override
  String get notesNewDrawing => 'رسم جديد';

  @override
  String get notesUntitled => 'ملاحظة بلا عنوان';

  @override
  String get notesUntitledDrawing => 'رسم';

  @override
  String get notesGone => 'هذه الملاحظة لم تعد موجودة.';

  @override
  String get notesTitle => 'العنوان';

  @override
  String get notesText => 'النص';

  @override
  String get notesTextHint => 'اكتب ملاحظة';

  @override
  String get notesMore => 'المزيد';

  @override
  String get notesRedo => 'إعادة';

  @override
  String notesTick(String text) {
    return 'إنجاز: $text';
  }

  @override
  String get notesChecklist => 'قائمة تحقق';

  @override
  String get notesHeading => 'عنوان فرعي';

  @override
  String get notesBold => 'عريض';

  @override
  String get notesItalic => 'مائل';

  @override
  String get notesUnderline => 'تحته خط';

  @override
  String get notesHighlight => 'تظليل';

  @override
  String get notesBullets => 'قائمة نقطية';

  @override
  String get notesNumbers => 'قائمة مرقمة';

  @override
  String get notesMakeTask => 'تحويل السطر إلى مهمة';

  @override
  String notesTaskMade(String title) {
    return 'أُضيفت إلى المهام: $title';
  }

  @override
  String get notesDraw => 'الرسم بالقلم';

  @override
  String get notesType => 'الكتابة بلوحة المفاتيح';

  @override
  String get notesPen => 'قلم';

  @override
  String get notesHighlighter => 'قلم تظليل';

  @override
  String get notesEraser => 'ممحاة';

  @override
  String get notesLasso => 'تحديد الرسم';

  @override
  String get notesLassoHint => 'أحِط الرسم بحلقة لتحديده';

  @override
  String get notesCopy => 'نسخ';

  @override
  String get notesCut => 'قص';

  @override
  String get notesPaste => 'لصق';

  @override
  String get notesSelectAllText => 'تحديد الكل';

  @override
  String get notesThin => 'رفيع';

  @override
  String get notesMedium => 'متوسط';

  @override
  String get notesThick => 'سميك';

  @override
  String notesInkColor(String number) {
    return 'اللون $number';
  }

  @override
  String get notesEraseParts => 'جزء';

  @override
  String get notesEraseStrokes => 'خط كامل';

  @override
  String get notesFingerDraws => 'الرسم بالإصبع';

  @override
  String get notesDrawing => 'مساحة الرسم';

  @override
  String get notesDrawingUnreadable => 'أُنشئ هذا الرسم بإصدار أحدث من التطبيق، وهو محفوظ كما هو.';

  @override
  String get notesPicture => 'صورة';

  @override
  String get notesPictureMissing => 'هذه الصورة ليست على هذا الجهاز';

  @override
  String get notesPictureInsert => 'إضافة صور';

  @override
  String get notesPictureRetry => 'اختيار صور أخرى';

  @override
  String get notesPictureUp => 'نقل إلى أعلى';

  @override
  String get notesPictureDown => 'نقل إلى أسفل';

  @override
  String notesPictureFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّرت إضافة $count صورة',
      many: 'تعذّرت إضافة $count صورة',
      few: 'تعذّرت إضافة $count صور',
      two: 'تعذّرت إضافة صورتين',
      one: 'تعذّرت إضافة صورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get notesWholePage => 'الصفحة كاملة';

  @override
  String get notesClearDrawing => 'مسح الرسم';

  @override
  String get notesPaper => 'الورق';

  @override
  String get notesPaperDark => 'أسود';

  @override
  String get notesPaperLight => 'أبيض';

  @override
  String get notesPaperBlank => 'فارغ';

  @override
  String get notesPaperRuled => 'أسطر';

  @override
  String get notesPaperGrid => 'مربعات';

  @override
  String get notesPaperDotted => 'نقاط';

  @override
  String get notesSearch => 'بحث';

  @override
  String get notesSearchClear => 'مسح البحث';

  @override
  String get notesView => 'العرض';

  @override
  String get notesViewSheets => 'أوراق';

  @override
  String get notesViewRows => 'قائمة';

  @override
  String get notesSort => 'الترتيب حسب';

  @override
  String get notesSortEdited => 'التعديل';

  @override
  String get notesSortCreated => 'الإنشاء';

  @override
  String get notesSortTitle => 'العنوان';

  @override
  String get notesShelfArchive => 'الأرشيف';

  @override
  String get notesShelfDeleted => 'المحذوفة مؤخرًا';

  @override
  String get notesEmpty => 'لا ملاحظات بعد. اكتب أو ارسم أولاها.';

  @override
  String get notesEmptyFolder => 'هذا المجلد فارغ.';

  @override
  String get notesEmptySearch => 'لا ملاحظة تطابق البحث.';

  @override
  String get notesEmptyArchive => 'الأرشيف فارغ.';

  @override
  String get notesEmptyDeleted => 'لم يُحذف شيء خلال آخر 30 يومًا.';

  @override
  String get notesFolders => 'المجلدات';

  @override
  String get notesFoldersEmpty => 'لا مجلدات بعد.';

  @override
  String get notesFolderAll => 'الكل';

  @override
  String get notesFolderNone => 'بلا مجلد';

  @override
  String get notesFolderNew => 'مجلد جديد';

  @override
  String get notesFolderName => 'اسم المجلد';

  @override
  String get notesFolderNameMissing => 'اكتب اسمًا.';

  @override
  String get notesFolderRename => 'تسمية المجلد';

  @override
  String notesFolderEditNamed(String name) {
    return 'تعديل المجلد $name';
  }

  @override
  String get notesFolderDelete => 'حذف المجلد مع إبقاء ملاحظاته';

  @override
  String notesFolderDeletedToast(String name) {
    return 'حُذف المجلد $name';
  }

  @override
  String notesFolderCount(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة',
      many: '$count ملاحظة',
      few: '$count ملاحظات',
      two: 'ملاحظتان',
      one: 'ملاحظة واحدة',
      zero: 'لا ملاحظات',
    );
    return '$name، $_temp0';
  }

  @override
  String get notesMoveToFolder => 'النقل إلى مجلد';

  @override
  String get notesActions => 'إجراءات';

  @override
  String get notesSelect => 'تحديد';

  @override
  String get notesSelectSeveral => 'تحديد عدة ملاحظات';

  @override
  String get notesSelectAll => 'الكل';

  @override
  String notesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة محددة',
      many: '$count ملاحظة محددة',
      few: '$count ملاحظات محددة',
      two: 'ملاحظتان محددتان',
      one: 'ملاحظة واحدة محددة',
      zero: 'لا ملاحظة محددة',
    );
    return '$_temp0';
  }

  @override
  String get notesSelectionClose => 'إنهاء التحديد';

  @override
  String get notesPin => 'تثبيت في الأعلى';

  @override
  String get notesUnpin => 'إلغاء التثبيت';

  @override
  String notesTilePinned(String title, String when) {
    return '$title، مثبتة، $when';
  }

  @override
  String get notesArchive => 'أرشفة';

  @override
  String get notesUnarchive => 'إخراج من الأرشيف';

  @override
  String get notesColor => 'اللون';

  @override
  String get notesColorNone => 'بلا لون';

  @override
  String get notesTags => 'الوسوم';

  @override
  String get notesSavePicture => 'حفظ على شكل صورة';

  @override
  String get notesSavePdf => 'حفظ بصيغة PDF';

  @override
  String get notesSaveFailed => 'تعذّر حفظ الملف';

  @override
  String get notesTryAgain => 'إعادة المحاولة';

  @override
  String get notesLinkedHere => 'الملاحظات المرتبطة';

  @override
  String get notesLink => 'الربط بـ';

  @override
  String get notesLinkDay => 'يوم';

  @override
  String get notesUnlinkDay => 'إزالة الربط باليوم';

  @override
  String get notesLinkSearch => 'ابحث في المهام والمتتبعات';

  @override
  String get notesLinkNothing => 'لا شيء يطابق البحث.';

  @override
  String notesPinnedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ثُبّتت $count ملاحظة',
      many: 'ثُبّتت $count ملاحظة',
      few: 'ثُبّتت $count ملاحظات',
      two: 'ثُبّتت ملاحظتان',
      one: 'ثُبّتت: $title',
    );
    return '$_temp0';
  }

  @override
  String notesUnpinnedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُلغي تثبيت $count ملاحظة',
      many: 'أُلغي تثبيت $count ملاحظة',
      few: 'أُلغي تثبيت $count ملاحظات',
      two: 'أُلغي تثبيت ملاحظتين',
      one: 'أُلغي تثبيت $title',
    );
    return '$_temp0';
  }

  @override
  String notesArchivedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُرشفت $count ملاحظة',
      many: 'أُرشفت $count ملاحظة',
      few: 'أُرشفت $count ملاحظات',
      two: 'أُرشفت ملاحظتان',
      one: 'أُرشفت: $title',
    );
    return '$_temp0';
  }

  @override
  String notesUnarchivedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُخرجت $count ملاحظة من الأرشيف',
      many: 'أُخرجت $count ملاحظة من الأرشيف',
      few: 'أُخرجت $count ملاحظات من الأرشيف',
      two: 'أُخرجت ملاحظتان من الأرشيف',
      one: 'أُخرجت من الأرشيف: $title',
    );
    return '$_temp0';
  }

  @override
  String notesMovedToast(int count, String title, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count ملاحظة إلى $folder',
      many: 'نُقلت $count ملاحظة إلى $folder',
      few: 'نُقلت $count ملاحظات إلى $folder',
      two: 'نُقلت ملاحظتان إلى $folder',
      one: 'نُقلت $title إلى $folder',
    );
    return '$_temp0';
  }

  @override
  String notesMovedOutToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُخرجت $count ملاحظة من المجلدات',
      many: 'أُخرجت $count ملاحظة من المجلدات',
      few: 'أُخرجت $count ملاحظات من المجلدات',
      two: 'أُخرجت ملاحظتان من المجلدات',
      one: 'أُخرجت $title من مجلدها',
    );
    return '$_temp0';
  }

  @override
  String notesColoredToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغيّر لون $count ملاحظة',
      many: 'تغيّر لون $count ملاحظة',
      few: 'تغيّر لون $count ملاحظات',
      two: 'تغيّر لون ملاحظتين',
      one: 'تغيّر لون $title',
    );
    return '$_temp0';
  }

  @override
  String notesTaggedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُدّلت وسوم $count ملاحظة',
      many: 'عُدّلت وسوم $count ملاحظة',
      few: 'عُدّلت وسوم $count ملاحظات',
      two: 'عُدّلت وسوم ملاحظتين',
      one: 'عُدّلت وسوم $title',
    );
    return '$_temp0';
  }

  @override
  String notesDeletedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذفت $count ملاحظة',
      many: 'حُذفت $count ملاحظة',
      few: 'حُذفت $count ملاحظات',
      two: 'حُذفت ملاحظتان',
      one: 'حُذفت: $title',
    );
    return '$_temp0';
  }

  @override
  String notesLinkedToast(String title) {
    return 'رُبطت: $title';
  }

  @override
  String notesUnlinkedToast(String title) {
    return 'أُزيل الربط: $title';
  }

  @override
  String notesRestoredToast(String title) {
    return 'استُعيدت: $title';
  }

  @override
  String get notesQuick => 'ملاحظة سريعة';

  @override
  String notesQuickSaved(String title) {
    return 'حُفظت: $title';
  }

  @override
  String notesLastEdited(String when) {
    return 'آخر ملاحظة، $when';
  }

  @override
  String get planningToday => 'اليوم';

  @override
  String get planningTomorrow => 'غدًا';

  @override
  String get planningYesterday => 'أمس';

  @override
  String get planningTodayIn => 'اليوم';

  @override
  String get planningTomorrowIn => 'غدًا';

  @override
  String get planningYesterdayIn => 'أمس';

  @override
  String get planningNextWeek => 'الأسبوع القادم';

  @override
  String get planningNoDate => 'بلا تاريخ';

  @override
  String planningDayAndTime(String day, String time) {
    return '$day، $time';
  }

  @override
  String get planningTime => 'الوقت';

  @override
  String get planningAddTime => 'تحديد وقت';

  @override
  String get planningRemoveTime => 'إزالة الوقت';

  @override
  String planningNightNote(String day, String next) {
    return 'هذا الوقت من ليلة $day، أي في الساعات الأولى من $next.';
  }

  @override
  String planningEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count يوم',
      many: 'كل $count يومًا',
      few: 'كل $count أيام',
      two: 'كل يومين',
      one: 'كل يوم',
    );
    return '$_temp0';
  }

  @override
  String planningEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count أسبوع',
      many: 'كل $count أسبوعًا',
      few: 'كل $count أسابيع',
      two: 'كل أسبوعين',
      one: 'كل أسبوع',
    );
    return '$_temp0';
  }

  @override
  String planningEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count شهر',
      many: 'كل $count شهرًا',
      few: 'كل $count أشهر',
      two: 'كل شهرين',
      one: 'كل شهر',
    );
    return '$_temp0';
  }

  @override
  String planningEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count سنة',
      many: 'كل $count سنة',
      few: 'كل $count سنوات',
      two: 'كل سنتين',
      one: 'كل سنة',
    );
    return '$_temp0';
  }

  @override
  String planningOnDays(String rule, String days) {
    return '$rule: $days';
  }

  @override
  String planningUntil(String rule, String day) {
    return '$rule، حتى $day';
  }

  @override
  String planningTimes(int count, String rule) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$rule، $count مرة في المجموع',
      many: '$rule، $count مرة في المجموع',
      few: '$rule، $count مرات في المجموع',
      two: '$rule، مرتان في المجموع',
      one: '$rule، مرة واحدة فقط',
    );
    return '$_temp0';
  }

  @override
  String get planningRepeat => 'التكرار';

  @override
  String get planningRepeatNever => 'بلا تكرار';

  @override
  String get planningUnitNone => 'بلا';

  @override
  String get planningUnitDay => 'يوم';

  @override
  String get planningUnitWeek => 'أسبوع';

  @override
  String get planningUnitMonth => 'شهر';

  @override
  String get planningUnitYear => 'سنة';

  @override
  String get planningInterval => 'الفاصل';

  @override
  String get planningIntervalMore => 'زيادة الفاصل';

  @override
  String get planningIntervalLess => 'تقليل الفاصل';

  @override
  String get planningEnds => 'ينتهي';

  @override
  String get planningEndsNever => 'لا ينتهي';

  @override
  String get planningEndsOn => 'بتاريخ';

  @override
  String get planningEndsAfter => 'بعد عدد';

  @override
  String get planningCount => 'عدد المرات';

  @override
  String get planningCountMore => 'زيادة عدد المرات';

  @override
  String get planningCountLess => 'تقليل عدد المرات';

  @override
  String get planningScopeTitle => 'على أيّ منها؟';

  @override
  String get planningScopeOne => 'هذا فقط';

  @override
  String get planningScopeFollowing => 'هذا وما بعده';

  @override
  String get planningScopeAll => 'الكل';

  @override
  String get quickAddField => 'اكتب مهمة أو موعدًا';

  @override
  String get quickAddHint => 'مراجعة فيزياء غدًا 5 مساءً #جامعة';

  @override
  String get quickAddTask => 'مهمة جديدة';

  @override
  String get quickAddAppointment => 'موعد جديد';

  @override
  String get quickAddNote => 'ملاحظة جديدة';

  @override
  String get quickAddDrawing => 'رسم جديد';

  @override
  String get quickAddKindTask => 'مهمة';

  @override
  String get quickAddKindAppointment => 'موعد';

  @override
  String get quickAddNoTitle => 'اكتب عنوانًا';

  @override
  String quickAddPlanned(String when) {
    return 'الخطة: $when';
  }

  @override
  String get quickAddUnplanned => 'بلا يوم بعد. تنتقل إلى المهام غير المخطَّطة.';

  @override
  String get quickAddNeedsDay => 'أضف يومًا أو وقتًا، مثل «الخميس 10 صباحًا».';

  @override
  String get quickAddWhichHalf => 'صباحًا أم مساءً؟';

  @override
  String get quickAddWhichHalfDeadline => 'الموعد النهائي صباحًا أم مساءً؟';

  @override
  String quickAddUntil(String day) {
    return 'ينتهي $day';
  }

  @override
  String get quickAddPriorityLow => 'أولوية منخفضة';

  @override
  String get quickAddPriorityMedium => 'أولوية متوسطة';

  @override
  String get quickAddPriorityHigh => 'أولوية عالية';

  @override
  String get quickAddDismissHint => 'اضغط على أيٍّ منها لتبقى كلماته في العنوان.';

  @override
  String quickAddDismiss(String meaning, String words) {
    return '$meaning. إبقاء «$words» في العنوان';
  }

  @override
  String get quickAddDetails => 'تفاصيل أكثر';

  @override
  String get remindersTitle => 'التذكير';

  @override
  String get remindersNone => 'بلا تذكير';

  @override
  String get remindersAtTheTime => 'في الوقت نفسه';

  @override
  String remindersMinutesBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count دقيقة',
      many: 'قبل $count دقيقة',
      few: 'قبل $count دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
    );
    return '$_temp0';
  }

  @override
  String remindersHoursBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count ساعة',
      many: 'قبل $count ساعة',
      few: 'قبل $count ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
    );
    return '$_temp0';
  }

  @override
  String remindersDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String remindersBefore(String duration) {
    return 'قبل $duration';
  }

  @override
  String remindersOnTheDay(String time) {
    return 'في اليوم نفسه، $time';
  }

  @override
  String remindersDaysBeforeAt(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم، $time',
      many: 'قبل $count يومًا، $time',
      few: 'قبل $count أيام، $time',
      two: 'قبل يومين، $time',
      one: 'في اليوم السابق، $time',
    );
    return '$_temp0';
  }

  @override
  String get remindersOff => 'الإشعارات متوقفة في إعدادات الجهاز.';

  @override
  String remindersDeadline(String when) {
    return 'الموعد النهائي: $when';
  }

  @override
  String get remindersChannel => 'التذكيرات';

  @override
  String get remindersChannelDescription => 'المهام والمواعيد التي طلبت التذكير بها.';

  @override
  String get reportsTitle => 'التقارير';

  @override
  String get reportsWeekly => 'أسبوعية';

  @override
  String get reportsMonthly => 'شهرية';

  @override
  String get reportsWeekTitle => 'الأسبوع';

  @override
  String get reportsMonthTitle => 'الشهر';

  @override
  String get reportsFirstComes => 'يُكتب أول تقرير بعد أن ينتهي أسبوع فيه تسجيلات.';

  @override
  String get reportsNoWeeks => 'يُكتب تقرير لكل أسبوع انتهى وفيه تسجيلات.';

  @override
  String get reportsNoMonths => 'يُكتب تقرير لكل شهر انتهى وفيه تسجيلات.';

  @override
  String get reportsNothing => 'لا شيء يُذكر عن هذه الأيام.';

  @override
  String reportsNoneFor(String dates) {
    return 'لا تقرير عن $dates.';
  }

  @override
  String get reportsFind => 'الذهاب إلى تاريخ';

  @override
  String get reportsFindTitle => 'البحث عن تقرير يوم';

  @override
  String get reportsHasReflection => 'مع تأملك';

  @override
  String get reportsTapHint => 'اضغط على جملة لترى السجلات وراءها.';

  @override
  String get reportsBehind => 'وراء هذه الجملة';

  @override
  String get reportsActiveDays => 'أيام فيها تسجيلات';

  @override
  String get reportsCopy => 'نسخ النص';

  @override
  String get reportsCopied => 'نُسخ النص';

  @override
  String get reportsSaveImage => 'حفظ صورة';

  @override
  String get reportsImageSaved => 'حُفظت الصورة';

  @override
  String get reportsReflection => 'تأملك';

  @override
  String get reportsNoReflection => 'لم تكتب شيئًا عن هذا الأسبوع بعد.';

  @override
  String get reportsWrite => 'كتابة';

  @override
  String get reportsReflectionDeleted => 'حُذف التأمل';

  @override
  String get reviewTitle => 'مراجعة الأسبوع';

  @override
  String reviewStepOf(int part, int whole) {
    return 'الخطوة $part من $whole';
  }

  @override
  String get reviewNext => 'التالي';

  @override
  String get reviewFinish => 'إنهاء المراجعة';

  @override
  String get reviewReport => 'كيف كان الأسبوع';

  @override
  String get reviewWins => 'ما سار جيدًا';

  @override
  String get reviewWinsNote => 'من سجلات الأسبوع.';

  @override
  String get reviewNoWins =>
      'لا شيء بارزًا في السجلات هذه المرة. ما سار جيدًا خارجها مكانه في تأملك.';

  @override
  String get reviewTasks => 'ما بقي';

  @override
  String get reviewTasksNote => 'مهام مخططة مضى يومها، وكل منها يحتاج إلى قرار.';

  @override
  String get reviewNoTasks => 'لا مهمة تنتظر قرارًا.';

  @override
  String reviewDecide(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اتخاذ قرار في $count مهمة',
      many: 'اتخاذ قرار في $count مهمة',
      few: 'اتخاذ قرار في $count مهام',
      two: 'اتخاذ قرار في المهمتين',
      one: 'اتخاذ قرار في هذه المهمة',
    );
    return '$_temp0';
  }

  @override
  String get reviewGoals => 'الأهداف';

  @override
  String get reviewGoalsNote => 'يسري التغيير من الغد، وتحتفظ الأيام الماضية بهدفها.';

  @override
  String get reviewNoGoals => 'لا متتبع له هدف يمكن تعديله هنا.';

  @override
  String reviewFromTomorrow(String goal) {
    return '$goal، من الغد';
  }

  @override
  String reviewGoalChanged(String name) {
    return 'هدف جديد لمتتبع «$name» من الغد';
  }

  @override
  String reviewFrom(String name) {
    return '$name: من';
  }

  @override
  String reviewTo(String name) {
    return '$name: إلى';
  }

  @override
  String get reviewReflection => 'بكلماتك';

  @override
  String get reviewReflectionNote => 'يُحفظ مع تقرير هذا الأسبوع.';

  @override
  String get reviewReflectionHint => 'اكتب ما تشاء، قليلًا كان أو كثيرًا';

  @override
  String get reviewPromptA => 'ما الذي تريد أن تتذكره من هذا الأسبوع؟';

  @override
  String get reviewPromptB => 'ما الذي عطّلك، وما الذي ساعدك؟';

  @override
  String get reviewPromptC => 'ما الذي كنت ستغيّره لو بدأ الأسبوع من جديد؟';

  @override
  String get reviewSaved => 'يُحفظ أثناء الكتابة.';

  @override
  String get reviewPlan => 'الأسبوع المقبل';

  @override
  String get reviewPlanNote => 'أضف مهمة إلى يوم، أو اترك الأيام كما هي.';

  @override
  String get reviewNoDayYet => 'بلا يوم بعد';

  @override
  String get reviewPickDay => 'اختيار يوم';

  @override
  String reviewAddTask(String day) {
    return 'إضافة مهمة يوم $day';
  }

  @override
  String reviewOffer(String dates) {
    return 'مراجعة الأسبوع، $dates';
  }

  @override
  String get reviewStart => 'بدء المراجعة';

  @override
  String get reviewDismiss => 'تجاهل المراجعة';

  @override
  String get reviewDismissed => 'جرى تجاهل المراجعة';

  @override
  String get screenTimeTitle => 'وقت الشاشة';

  @override
  String get screenTimeSwitch => 'عرض وقت الشاشة';

  @override
  String get screenTimeExplanation =>
      'يقرأ Disciline من أندرويد مدة ظهور كل تطبيق على الشاشة ليعرضها لك. أسماء التطبيقات لا تُحفظ ولا تُصدَّر ولا تُرسل. يُحفظ مجموع كل يوم فقط، على هذا الجهاز، إلا إن اخترت متتبعًا يُعبَّأ منه. فعّل العرض ثم اسمح لتطبيق Disciline بالوصول إلى بيانات الاستخدام.';

  @override
  String get screenTimeLimit => 'الحد اليومي';

  @override
  String get screenTimeLimitHint =>
      'تجاوزه يُنقص التزام ذلك اليوم، مثل أهداف الحد الأعلى. وتغييره لا يمسّ الأيام السابقة.';

  @override
  String get screenTimeLimitLess => 'تقليل الحد';

  @override
  String get screenTimeLimitMore => 'زيادة الحد';

  @override
  String get screenTimeNeedsPermission => 'لم يُسمح بعد بالوصول إلى بيانات الاستخدام.';

  @override
  String get screenTimeFailed => 'تعذّرت قراءة وقت الشاشة.';

  @override
  String get screenTimeAllow => 'فتح إذن الاستخدام';

  @override
  String get screenTimeRetry => 'إعادة المحاولة';

  @override
  String get screenTimeRestricted =>
      'إن أظهر أندرويد أن الإعداد محظور: افتح معلومات التطبيق، ثم اضغط القائمة (⋮)، واختر «السماح بالإعدادات المحظورة»، ثم أعد المحاولة.';

  @override
  String get screenTimeAppInfo => 'معلومات التطبيق';

  @override
  String get screenTimeToday => 'اليوم';

  @override
  String get screenTimeWeek => 'آخر 7 أيام';

  @override
  String get screenTimeMostUsed => 'الأكثر استخدامًا اليوم';

  @override
  String get screenTimeOtherApps => 'تطبيقات أخرى';

  @override
  String get screenTimeNoData => 'لا توجد بيانات';

  @override
  String get screenTimeNoApps => 'لم يُسجَّل استخدام للتطبيقات اليوم.';

  @override
  String get screenTimeChart => 'وقت الشاشة في آخر 7 أيام';

  @override
  String get screenTimeDayNote =>
      'يبدأ اليوم في الساعة المحددة في الإعدادات. ولا يحتفظ أندرويد بسجل الاستخدام إلا أيامًا قليلة.';

  @override
  String screenTimeWithin(String limit) {
    return 'ضمن الحد ($limit)';
  }

  @override
  String screenTimeOver(String over, String limit) {
    return 'تجاوزت الحد ($limit) بمقدار $over';
  }

  @override
  String get backupTasks => 'المهام';

  @override
  String get backupTaskLists => 'قوائم المهام';

  @override
  String get backupTaskSessions => 'الوقت المسجَّل على المهام';

  @override
  String get backupAppointments => 'المواعيد';

  @override
  String get backupAppointmentChanges => 'تواريخ معدّلة من مواعيد متكررة';

  @override
  String get backupNotes => 'الملاحظات';

  @override
  String get backupNoteFolders => 'مجلدات الملاحظات';

  @override
  String get settingsDeletedTask => 'مهمة';

  @override
  String get settingsDeletedTaskList => 'قائمة مهام';

  @override
  String get settingsDeletedAppointment => 'موعد';

  @override
  String get settingsDeletedNote => 'ملاحظة';

  @override
  String get settingsDeletedNoteFolder => 'مجلد ملاحظات';

  @override
  String get settingsDeletedUntitled => 'بلا عنوان';

  @override
  String get backupWeekReviews => 'مراجعات الأسابيع';

  @override
  String get settingsDeletedWeekReview => 'مراجعة أسبوع';

  @override
  String get settingsSectionGeneral => 'عام';

  @override
  String get settingsSectionFeel => 'المظهر والإحساس';

  @override
  String get settingsSectionData => 'بياناتك';

  @override
  String get settingsSectionAbout => 'حول التطبيق';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsFollowDevice => 'حسب الجهاز';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsDayStart => 'بداية اليوم';

  @override
  String get settingsDayStartHint => 'ما تسجّله قبلها يُحسب لليوم السابق';

  @override
  String settingsDayStartExample(String time) {
    return 'ما تسجّله الساعة $time يُحسب لليوم السابق.';
  }

  @override
  String get settingsDayStartKept => 'التسجيلات السابقة تبقى في أيامها.';

  @override
  String get settingsDayStartWheel => 'ساعة بداية اليوم';

  @override
  String get settingsHaptics => 'الاهتزاز';

  @override
  String get settingsHapticsOff => 'مطفأ';

  @override
  String get settingsHapticsLight => 'خفيف';

  @override
  String get settingsHapticsFull => 'كامل';

  @override
  String get settingsHapticsLightHint => 'يُبقي الخفيف على اللحظات المهمة: الحفظ والمؤقت والأخطاء.';

  @override
  String get settingsHapticsRich => 'محرّك الاهتزاز في هذا الجهاز دقيق، فلكل إجراء إحساسه الخاص.';

  @override
  String get settingsHapticsClear => 'يستخدم هذا الجهاز تأثيرات اللمس القياسية في Android.';

  @override
  String get settingsHapticsReduced =>
      'محرّك الاهتزاز في هذا الجهاز بسيط، فلا تشعر إلا بالحفظ والأخطاء والضغط المطوّل.';

  @override
  String get settingsHapticsSystem => 'يستخدم هذا الجهاز تأثيرات اللمس القياسية في iOS.';

  @override
  String get settingsHapticsBlocked => 'اهتزاز اللمس مطفأ في إعدادات جهازك، فلن تشعر بشيء.';

  @override
  String get settingsHapticsNone => 'غير متاح على هذا الجهاز';

  @override
  String get settingsGlass => 'الزجاج';

  @override
  String get settingsGlassRefractive => 'كاسر للضوء';

  @override
  String get settingsGlassFrosted => 'مصقول';

  @override
  String get settingsGlassSolid => 'صلب';

  @override
  String get settingsGlassAutomatic => 'تلقائي';

  @override
  String get settingsGlassAutomaticHint => 'أفضل مظهر يستطيع هذا الجهاز مواكبته';

  @override
  String get settingsGlassRefractiveHint => 'يحني صورة ما خلفه، وهو الأكثر استهلاكًا للبطارية';

  @override
  String get settingsGlassFrostedHint => 'يموّه ما خلفه';

  @override
  String get settingsGlassSolidHint => 'سطح داكن معتم، وهو الأقل استهلاكًا للبطارية';

  @override
  String get settingsGlassNow => 'المعروض الآن';

  @override
  String get settingsGlassSlow => 'خفّض التطبيق المستوى لأن هذا الجهاز كان يرسم الزجاج ببطء شديد.';

  @override
  String get settingsGlassUnsupported => 'لا يستطيع هذا الجهاز رسم الزجاج الكاسر للضوء.';

  @override
  String get settingsGlassContrast =>
      'التباين العالي مفعّل في إعدادات جهازك، لذلك يظهر الزجاج صلبًا.';

  @override
  String get settingsGlassReturn => 'العودة إلى الكاسر للضوء';

  @override
  String get settingsBarIndicator => 'مؤشر الشريط السفلي';

  @override
  String get settingsBarIndicatorBubble => 'فقاعة';

  @override
  String get settingsBarIndicatorPill => 'كبسولة';

  @override
  String get settingsBarIndicatorBubbleHint =>
      'قطرة زجاج سائل تنزلق فوق التبويبات. اضغط عليها مطولًا لسحبها.';

  @override
  String get settingsBarIndicatorPillHint => 'كبسولة مضيئة خلف التبويب المفتوح';

  @override
  String get settingsBarIndicatorUnavailable =>
      'مع الزجاج الصلب أو تقليل الحركة تظهر الكبسولة بدل الفقاعة.';

  @override
  String get settingsMotion => 'الحركة';

  @override
  String get settingsMotionReduced => 'مخفّفة';

  @override
  String get settingsMotionSystemHint => 'تتبع إعداد الحركة في جهازك.';

  @override
  String get settingsMotionSystemReducedHint => 'جهازك يطلب حركة أقل، والتطبيق يلتزم بذلك.';

  @override
  String get settingsMotionReducedHint => 'تحلّ تلاشيات قصيرة محلّ الحركة.';

  @override
  String get settingsExportJson => 'نسخة احتياطية كاملة';

  @override
  String get settingsExportJsonHint => 'ملف JSON يمكن استيراده لاحقًا';

  @override
  String get settingsExportCsv => 'تصدير التسجيلات';

  @override
  String get settingsExportCsvHint => 'ملف CSV لبرامج الجداول';

  @override
  String get settingsImport => 'استيراد نسخة احتياطية';

  @override
  String get settingsImportHint => 'ترى ما سيتغيّر قبل دمج أي شيء';

  @override
  String get settingsWorking => 'جارٍ التنفيذ';

  @override
  String settingsExportSaved(String name) {
    return 'حُفظ الملف: $name';
  }

  @override
  String settingsExportDownloaded(String name) {
    return 'بدأ التنزيل: $name';
  }

  @override
  String get settingsExportFailed => 'تعذّر حفظ الملف. حاول مرة أخرى.';

  @override
  String get settingsExportEmpty => 'لا توجد تسجيلات لتصديرها بعد.';

  @override
  String get settingsImportDone => 'دُمجت النسخة الاحتياطية.';

  @override
  String get settingsImportUnreadable => 'تعذّر فتح الملف. حاول مرة أخرى.';

  @override
  String get settingsImportNotExport => 'هذا الملف ليس نسخة احتياطية من Disciline.';

  @override
  String get settingsImportNewer => 'هذه النسخة من إصدار أحدث. حدّث التطبيق ثم حاول مرة أخرى.';

  @override
  String get settingsImportDamaged => 'هذه النسخة تالفة. لم يتغيّر شيء.';

  @override
  String get settingsImportFailed => 'لم يكتمل الدمج. استورد الملف مرة أخرى لإكماله.';

  @override
  String get settingsImportTitle => 'هل تريد دمج هذه النسخة؟';

  @override
  String settingsImportDate(String date) {
    return 'صُدّرت في $date';
  }

  @override
  String get settingsImportTrackers => 'المتتبعات';

  @override
  String get settingsImportCategories => 'التصنيفات';

  @override
  String get settingsImportEntries => 'التسجيلات';

  @override
  String settingsImportNew(int count) {
    return 'الجديد: $count';
  }

  @override
  String settingsImportUpdated(int count) {
    return 'المحدّث: $count';
  }

  @override
  String settingsImportDeleted(int count) {
    return 'يُحذف هنا: $count';
  }

  @override
  String get settingsImportDeletedHint => 'ما يُحذف هنا ينتقل إلى المحذوفة مؤخرًا.';

  @override
  String get settingsImportArchive => 'المحذوفة مؤخرًا';

  @override
  String settingsImportArchiveCount(int count) {
    return 'يُضاف إلى القائمة: $count';
  }

  @override
  String settingsImportTimer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مؤقت جارٍ',
      many: '$count مؤقتًا جاريًا',
      few: '$count مؤقتات جارية',
      two: 'مؤقتان جاريان',
      one: 'مؤقت جارٍ واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsImportTimerHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تستمر على هذا الجهاز',
      many: 'تستمر على هذا الجهاز',
      few: 'تستمر على هذا الجهاز',
      two: 'يستمران على هذا الجهاز',
      one: 'يستمر على هذا الجهاز',
    );
    return '$_temp0';
  }

  @override
  String settingsImportKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل محدّث هنا وتبقى كما هي.',
      many: '$count سجلًا محدّثًا هنا وتبقى كما هي.',
      few: '$count سجلات محدّثة هنا وتبقى كما هي.',
      two: 'سجلان محدّثان هنا ويبقيان كما هما.',
      one: 'سجل واحد محدّث هنا ويبقى كما هو.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportOrphans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُستبعد $count تسجيل لأن متتبعها غير موجود.',
      many: 'يُستبعد $count تسجيلًا لأن متتبعها غير موجود.',
      few: 'تُستبعد $count تسجيلات لأن متتبعها غير موجود.',
      two: 'يُستبعد تسجيلان لأن متتبعهما غير موجود.',
      one: 'يُستبعد تسجيل واحد لأن متتبعه غير موجود.',
    );
    return '$_temp0';
  }

  @override
  String get settingsImportNothing => 'كل ما في هذه النسخة موجود على هذا الجهاز.';

  @override
  String get settingsImportSettings => 'استخدام إعداداتها أيضًا';

  @override
  String get settingsImportSettingsHint => 'اللغة وبداية اليوم والاهتزاز والزجاج والحركة';

  @override
  String get settingsImportAction => 'دمج';

  @override
  String get settingsDeleted => 'المحذوفة مؤخرًا';

  @override
  String get settingsDeletedHint => 'تبقى 30 يومًا';

  @override
  String get settingsDeletedEmpty => 'لم يُحذف شيء خلال آخر 30 يومًا.';

  @override
  String get settingsDeletedTracker => 'متتبع';

  @override
  String get settingsDeletedCategory => 'تصنيف';

  @override
  String settingsDeletedDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الحذف النهائي خلال $count يوم',
      many: 'الحذف النهائي خلال $count يومًا',
      few: 'الحذف النهائي خلال $count أيام',
      two: 'الحذف النهائي خلال يومين',
      one: 'الحذف النهائي خلال يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsDeletedHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يظهر هنا $count تسجيل محذوف بعد استعادة متتبعها.',
      many: 'يظهر هنا $count تسجيلًا محذوفًا بعد استعادة متتبعها.',
      few: 'تظهر هنا $count تسجيلات محذوفة بعد استعادة متتبعها.',
      two: 'يظهر هنا تسجيلان محذوفان بعد استعادة متتبعهما.',
      one: 'يظهر هنا تسجيل محذوف واحد بعد استعادة متتبعه.',
    );
    return '$_temp0';
  }

  @override
  String get settingsDeletedRestore => 'استعادة';

  @override
  String settingsDeletedRestored(String name) {
    return 'تمت استعادة: $name';
  }

  @override
  String get settingsDeletedMore => 'عرض المزيد';

  @override
  String get settingsValueYes => 'نعم';

  @override
  String get settingsValueNo => 'لا';

  @override
  String get settingsVersion => 'الإصدار';

  @override
  String get shellOpenSettings => 'فتح الإعدادات';

  @override
  String get shellTabTimeline => 'الخط الزمني';

  @override
  String get shellTabLibrary => 'المكتبة';

  @override
  String shellOpenTimer(String name) {
    return 'فتح المؤقت: $name';
  }

  @override
  String streakUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يوم متتالٍ',
      many: 'يومًا متتاليًا',
      few: 'أيام متتالية',
      two: 'يومان متتاليان',
      one: 'يوم متتالٍ',
    );
    return '$_temp0';
  }

  @override
  String streakAnnounce(String name, int count) {
    return '$name: عدد الأيام المتتالية $count';
  }

  @override
  String get tasksNew => 'مهمة جديدة';

  @override
  String get tasksEdit => 'تعديل المهمة';

  @override
  String get tasksDelete => 'حذف المهمة';

  @override
  String get tasksGone => 'لم تعد هذه المهمة موجودة.';

  @override
  String get tasksSaveFailed => 'تعذّر حفظ المهمة. حاول مرة أخرى.';

  @override
  String get tasksTitle => 'العنوان';

  @override
  String get tasksTitleHint => 'ما الذي تريد إنجازه؟';

  @override
  String get tasksTitleMissing => 'اكتب عنوانًا.';

  @override
  String get tasksNote => 'ملاحظة';

  @override
  String get tasksWhen => 'متى';

  @override
  String get tasksWorkDate => 'يوم العمل';

  @override
  String get tasksWorkDateHint => 'يضعها في خطة ذلك اليوم';

  @override
  String get tasksDeadline => 'الموعد النهائي';

  @override
  String get tasksDeadlineHint => 'متى يجب أن تُنجز';

  @override
  String get tasksRepeatNeedsDate => 'تحتاج المهمة المتكررة إلى يوم تبدأ منه.';

  @override
  String get tasksWorkPastDeadline => 'العمل مخطَّط بعد الموعد النهائي.';

  @override
  String get tasksEstimate => 'الوقت المقدّر';

  @override
  String get tasksEstimateNone => 'بلا تقدير';

  @override
  String tasksEstimateIs(String duration) {
    return 'المقدّر $duration';
  }

  @override
  String get tasksTimeSpent => 'الوقت الفعلي';

  @override
  String get tasksTimeNone => 'لا شيء بعد';

  @override
  String get tasksNoSessions => 'لم يُسجَّل وقت على هذه المهمة بعد.';

  @override
  String tasksSessionDeleted(String duration) {
    return 'حُذفت مدة $duration';
  }

  @override
  String tasksSpentBefore(String duration) {
    return 'سُجّل قبلها $duration';
  }

  @override
  String get tasksSteps => 'الخطوات';

  @override
  String get tasksStepAdd => 'إضافة خطوة';

  @override
  String get tasksStepHint => 'خطوة';

  @override
  String tasksStepNumber(String number) {
    return 'الخطوة $number';
  }

  @override
  String tasksStepRemove(String title) {
    return 'حذف الخطوة $title';
  }

  @override
  String tasksStepRemoved(String title) {
    return 'حُذفت: $title';
  }

  @override
  String tasksStepsDone(String ratio) {
    return 'الخطوات $ratio';
  }

  @override
  String get tasksDetails => 'التفاصيل';

  @override
  String get tasksPriority => 'الأولوية';

  @override
  String get tasksPriorityNone => 'بلا';

  @override
  String get tasksPriorityLow => 'منخفضة';

  @override
  String get tasksPriorityMedium => 'متوسطة';

  @override
  String get tasksPriorityHigh => 'عالية';

  @override
  String get tasksTags => 'الوسوم';

  @override
  String get tasksTagNew => 'وسم جديد';

  @override
  String get tasksEditTags => 'الوسوم';

  @override
  String get tasksTracker => 'تسجيل الوقت في';

  @override
  String get tasksTrackerNone => 'بلا متتبع';

  @override
  String get tasksTrackerNote => 'يُسجَّل وقت العمل على المهمة في هذا المتتبع أيضًا.';

  @override
  String get tasksList => 'القائمة';

  @override
  String get tasksLists => 'القوائم';

  @override
  String get tasksListAll => 'الكل';

  @override
  String get tasksListNone => 'بلا قائمة';

  @override
  String get tasksListNew => 'قائمة جديدة';

  @override
  String get tasksListEdit => 'تعديل القائمة';

  @override
  String get tasksListsEdit => 'تعديل القوائم';

  @override
  String tasksListEditNamed(String name) {
    return 'تعديل القائمة $name';
  }

  @override
  String get tasksListName => 'اسم القائمة';

  @override
  String get tasksListNameMissing => 'اكتب اسمًا.';

  @override
  String get tasksListDelete => 'حذف القائمة وإبقاء مهامها';

  @override
  String tasksListDeletedToast(String name) {
    return 'حُذفت القائمة $name';
  }

  @override
  String get tasksListsEmpty => 'تجمع القوائم المهام المتقاربة، ولكل قائمة لونها.';

  @override
  String get tasksListChoose => 'النقل إلى قائمة';

  @override
  String tasksListCount(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name، $count مهمة مفتوحة',
      many: '$name، $count مهمة مفتوحة',
      few: '$name، $count مهام مفتوحة',
      two: '$name، مهمتان مفتوحتان',
      one: '$name، مهمة مفتوحة واحدة',
      zero: '$name، بلا مهام مفتوحة',
    );
    return '$_temp0';
  }

  @override
  String get tasksViewOpen => 'المفتوحة';

  @override
  String get tasksViewDone => 'المنجزة';

  @override
  String get tasksViewDeleted => 'المحذوفة';

  @override
  String get tasksEmptyOpen => 'لا مهام لديك. دوّن المهمة التالية.';

  @override
  String get tasksEmptyFilter => 'لا توجد مهمة تطابق التصفية.';

  @override
  String get tasksEmptyDone => 'تظهر المهام المنجزة هنا.';

  @override
  String get tasksEmptyDeleted => 'لم يُحذف شيء خلال آخر 30 يومًا.';

  @override
  String get tasksBucketLeftOver => 'من أيام سابقة';

  @override
  String get tasksBucketSoon => 'خلال 7 أيام';

  @override
  String get tasksBucketLater => 'لاحقًا';

  @override
  String get tasksBucketUnplanned => 'غير مخطَّطة';

  @override
  String get tasksFilter => 'تصفية';

  @override
  String tasksFilterOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تصفية، $count شرط',
      many: 'تصفية، $count شرطًا',
      few: 'تصفية، $count شروط',
      two: 'تصفية، شرطان',
      one: 'تصفية، شرط واحد',
    );
    return '$_temp0';
  }

  @override
  String get tasksFilterClear => 'مسح التصفية';

  @override
  String get tasksSearch => 'البحث في المهام';

  @override
  String tasksSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة محددة',
      many: '$count مهمة محددة',
      few: '$count مهام محددة',
      two: 'مهمتان محددتان',
      one: 'مهمة واحدة محددة',
    );
    return '$_temp0';
  }

  @override
  String get tasksSelect => 'تحديد';

  @override
  String get tasksSelectionClose => 'إنهاء التحديد';

  @override
  String get tasksActions => 'الإجراءات';

  @override
  String tasksMore(String title) {
    return 'المزيد: $title';
  }

  @override
  String tasksMarkDone(String title) {
    return 'إنجاز: $title';
  }

  @override
  String get tasksComplete => 'إنجاز';

  @override
  String get tasksReopen => 'إعادة فتح';

  @override
  String get tasksRate => 'تقييم';

  @override
  String get tasksRateTitle => 'ما مدى جودة الإنجاز؟';

  @override
  String tasksQualityIs(String rating) {
    return 'الجودة $rating';
  }

  @override
  String tasksDoneAt(String time) {
    return 'أُنجزت الساعة $time';
  }

  @override
  String get tasksPlanToday => 'إلى اليوم';

  @override
  String get tasksPlanTomorrow => 'إلى الغد';

  @override
  String get tasksPlanOther => 'إلى يوم آخر';

  @override
  String get tasksUnplan => 'إزالة من الخطة';

  @override
  String get tasksMoveToList => 'النقل إلى قائمة';

  @override
  String get tasksDeleteRepeating => 'المهمة متكررة. ماذا تحذف؟';

  @override
  String get tasksMoveRepeating => 'المهمة متكررة. ماذا تنقل؟';

  @override
  String tasksStartTimer(String title) {
    return 'بدء المؤقت: $title';
  }

  @override
  String tasksTimerKept(String duration, String title) {
    return 'سُجّلت مدة $duration على $title';
  }

  @override
  String get tasksTimerCompleteTask => 'إنجاز المهمة';

  @override
  String tasksPlannedFor(String day) {
    return 'خُطّط لها $day';
  }

  @override
  String tasksDeadlineOn(String day) {
    return 'موعدها $day';
  }

  @override
  String tasksDeadlinePassed(String day) {
    return 'فات موعدها $day';
  }

  @override
  String tasksPostponed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تأجلت $count مرة',
      many: 'تأجلت $count مرة',
      few: 'تأجلت $count مرات',
      two: 'تأجلت مرتين',
      one: 'تأجلت مرة',
    );
    return '$_temp0';
  }

  @override
  String tasksCompletedNext(String title, String day) {
    return 'أُنجزت: $title. التالية: $day';
  }

  @override
  String tasksCompletedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُنجزت $count مهمة',
      many: 'أُنجزت $count مهمة',
      few: 'أُنجزت $count مهام',
      two: 'أُنجزت مهمتان',
      one: 'أُنجزت: $title',
    );
    return '$_temp0';
  }

  @override
  String tasksReopenedToast(String title) {
    return 'أُعيد فتحها: $title';
  }

  @override
  String tasksRatedToast(String title, String rating) {
    return '$title: $rating';
  }

  @override
  String tasksRatingCleared(String title) {
    return 'أُزيل التقييم: $title';
  }

  @override
  String tasksPlannedToast(int count, String title, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة: $day',
      many: 'نُقلت $count مهمة: $day',
      few: 'نُقلت $count مهام: $day',
      two: 'نُقلت مهمتان: $day',
      one: '$title: $day',
    );
    return '$_temp0';
  }

  @override
  String tasksPlannedPastDeadline(String title, String day) {
    return '$title: $day، بعد موعدها النهائي';
  }

  @override
  String tasksUnplannedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُزيلت $count مهمة من الخطة',
      many: 'أُزيلت $count مهمة من الخطة',
      few: 'أُزيلت $count مهام من الخطة',
      two: 'أُزيلت مهمتان من الخطة',
      one: 'أُزيلت من الخطة: $title',
    );
    return '$_temp0';
  }

  @override
  String tasksMovedToast(int count, String title, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة إلى $list',
      many: 'نُقلت $count مهمة إلى $list',
      few: 'نُقلت $count مهام إلى $list',
      two: 'نُقلت مهمتان إلى $list',
      one: 'نُقلت $title إلى $list',
    );
    return '$_temp0';
  }

  @override
  String tasksMovedOutToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُخرجت $count مهمة من القوائم',
      many: 'أُخرجت $count مهمة من القوائم',
      few: 'أُخرجت $count مهام من القوائم',
      two: 'أُخرجت مهمتان من القوائم',
      one: 'أُخرجت $title من قائمتها',
    );
    return '$_temp0';
  }

  @override
  String tasksTaggedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُدّلت وسوم $count مهمة',
      many: 'عُدّلت وسوم $count مهمة',
      few: 'عُدّلت وسوم $count مهام',
      two: 'عُدّلت وسوم مهمتين',
      one: 'عُدّلت وسوم $title',
    );
    return '$_temp0';
  }

  @override
  String tasksDeletedToast(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذفت $count مهمة',
      many: 'حُذفت $count مهمة',
      few: 'حُذفت $count مهام',
      two: 'حُذفت مهمتان',
      one: 'حُذفت: $title',
    );
    return '$_temp0';
  }

  @override
  String tasksRestoredToast(String title) {
    return 'استُعيدت: $title';
  }

  @override
  String tasksAddedToast(String title) {
    return 'أُضيفت: $title';
  }

  @override
  String tasksAddedOnToast(String day, String title) {
    return 'أُضيفت ($day): $title';
  }

  @override
  String tasksSavedToast(String title) {
    return 'حُفظت: $title';
  }

  @override
  String get tasksTriageTitle => 'من أيام سابقة';

  @override
  String get tasksTriageNote => 'لم تُنجز هذه المهام في يومها. ماذا تفعل بها؟';

  @override
  String get tasksTriageAllToday => 'الكل إلى اليوم';

  @override
  String get tasksTriageOther => 'لاحقًا';

  @override
  String get tasksTriageOpen => 'اتخاذ قرار';

  @override
  String tasksTriagedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُسمت $count مهمة',
      many: 'حُسمت $count مهمة',
      few: 'حُسمت $count مهام',
      two: 'حُسمت مهمتان',
      one: 'حُسمت مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get timelineView => 'الخط الزمني';

  @override
  String get timelineDay => 'يوم';

  @override
  String get timelineWeek => 'أسبوع';

  @override
  String get timelineMonth => 'شهر';

  @override
  String get timelineYear => 'سنة';

  @override
  String get timelineGoTo => 'الانتقال إلى تاريخ';

  @override
  String get timelineEmpty => 'لا شيء هنا بعد. اضغط على الخط لتضيف شيئًا في تلك اللحظة.';

  @override
  String get timelineAnyTime => 'في أي وقت';

  @override
  String get timelineRunning => 'المؤقت يعمل';

  @override
  String get timelinePaused => 'المؤقت متوقف';

  @override
  String timelineSince(String time) {
    return 'منذ $time';
  }

  @override
  String timelineOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة متأخرة',
      many: '$count مهمة متأخرة',
      few: '$count مهام متأخرة',
      two: 'مهمتان متأخرتان',
      one: 'مهمة متأخرة',
    );
    return '$_temp0';
  }

  @override
  String timelineDue(String title) {
    return 'موعد نهائي: $title';
  }

  @override
  String get timelineDueRow => 'موعد نهائي';

  @override
  String timelineDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count يوم',
      many: 'بقي $count يومًا',
      few: 'بقيت $count أيام',
      two: 'بقي يومان',
      one: 'بقي يوم',
    );
    return '$_temp0';
  }

  @override
  String timelineDaysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخرة $count يوم',
      many: 'متأخرة $count يومًا',
      few: 'متأخرة $count أيام',
      two: 'متأخرة يومين',
      one: 'متأخرة يومًا',
    );
    return '$_temp0';
  }

  @override
  String timelineLeft(String duration) {
    return 'بقي $duration';
  }

  @override
  String timelineLate(String duration) {
    return 'متأخرة بمقدار $duration';
  }

  @override
  String timelineSummary(String kind, String title, String when) {
    return '$kind: $title، $when';
  }

  @override
  String get timelineKindLogged => 'تسجيل';

  @override
  String get timelineKindTimer => 'مؤقت';

  @override
  String get timelineKindTask => 'مهمة';

  @override
  String get timelineKindDone => 'مهمة منجزة';

  @override
  String get timelineKindOverdue => 'مهمة متأخرة';

  @override
  String get timelineKindAppointment => 'موعد';

  @override
  String get timelineAddAt => 'أضف هنا';

  @override
  String get timelineAddTask => 'مهمة';

  @override
  String get timelineAddAppointment => 'موعد';

  @override
  String get timelineStartTimer => 'بدء المؤقت';

  @override
  String get timelineOpenTimer => 'فتح المؤقت';

  @override
  String get timelineBringBack => 'إعادة إلى اليوم';

  @override
  String get timelinePostpone => 'تأجيل';

  @override
  String get timelineMore => 'المزيد';

  @override
  String get timelineOpenTask => 'فتح المهمة';

  @override
  String timelineGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر في هذه اللحظة',
      many: '$count عنصرًا في هذه اللحظة',
      few: '$count عناصر في هذه اللحظة',
      two: 'عنصران في هذه اللحظة',
      one: 'عنصر واحد',
    );
    return '$_temp0';
  }

  @override
  String timelineEstimateToast(String title, String duration) {
    return '$title: التقدير $duration';
  }

  @override
  String timelineLoggedToast(String title, String hours) {
    return '$title: $hours';
  }

  @override
  String get timelineChangeFailed => 'تعذّر حفظ التغيير.';

  @override
  String get timerNoticeChannel => 'المؤقتات الجارية';

  @override
  String get timerNoticeChannelDescription => 'إشعار صامت لكل مؤقت يعمل.';

  @override
  String get timerNoticeFinish => 'إنهاء';

  @override
  String get planTitle => 'خطة اليوم';

  @override
  String planProgress(String done, String count) {
    return 'أُنجز $done من $count';
  }

  @override
  String planRate(String title) {
    return 'تقييم $title';
  }

  @override
  String planLeftOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة من أيام سابقة',
      many: '$count مهمة من أيام سابقة',
      few: '$count مهام من أيام سابقة',
      two: 'مهمتان من أيام سابقة',
      one: 'مهمة واحدة من يوم سابق',
    );
    return '$_temp0';
  }

  @override
  String get planLeftOverHint => 'اليوم أم لاحقًا أم الحذف؟';

  @override
  String get todayAdherence => 'التزام اليوم';

  @override
  String todayDelta(String delta) {
    return '$delta عن أمس';
  }

  @override
  String get todaySameAsYesterday => 'مثل أمس';

  @override
  String todayDayLabel(String weekday, String day, String month) {
    return '$weekday $day $month';
  }

  @override
  String get todayChart => 'الالتزام في آخر 7 أيام';

  @override
  String todayNow(String time) {
    return 'الآن $time';
  }

  @override
  String todayStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خط اليوم، وعليه $count جلسة',
      many: 'خط اليوم، وعليه $count جلسة',
      few: 'خط اليوم، وعليه $count جلسات',
      two: 'خط اليوم، وعليه جلستان',
      one: 'خط اليوم، وعليه جلسة واحدة',
      zero: 'خط اليوم، بلا جلسات بعد',
    );
    return '$_temp0';
  }

  @override
  String get todayEmptyMessage => 'تتبّع ما يهمك، بالحقول التي تختارها.';

  @override
  String get todayWelcomeTitle => 'يومك على خط واحد';

  @override
  String get todayCreateFirst => 'أنشئ متتبعك الأول';

  @override
  String get todayNothingScheduled => 'لا شيء مجدول لهذا اليوم.';

  @override
  String get todayLogEntry => 'إضافة تسجيل';

  @override
  String todayLimit(String value) {
    return 'الحد $value';
  }

  @override
  String todayAtLeast(String value) {
    return '$value على الأقل';
  }

  @override
  String todayBetween(String from, String to) {
    return 'بين $from و$to';
  }

  @override
  String todayUntil(String time) {
    return 'حتى $time';
  }

  @override
  String todayFrom(String time) {
    return 'من $time';
  }

  @override
  String todayWeekProgress(String done, String target) {
    return '$done من $target هذا الأسبوع';
  }

  @override
  String get todaySkipped => 'متخطّى اليوم';

  @override
  String get todayLogged => 'مسجَّل';

  @override
  String get todayTimerRunning => 'المؤقت يعمل';

  @override
  String get todayTimerPaused => 'متوقف مؤقتًا';

  @override
  String get todayPause => 'إيقاف مؤقت';

  @override
  String get todayResume => 'استئناف';

  @override
  String get todayFinish => 'إنهاء';

  @override
  String todayStartTimer(String name) {
    return 'بدء المؤقت: $name';
  }

  @override
  String todayAddOne(String name) {
    return 'إضافة واحد إلى $name';
  }

  @override
  String todayMarkDone(String name) {
    return 'وضع علامة الإنجاز على $name';
  }

  @override
  String todayOneAdded(String name) {
    return 'أُضيف واحد إلى $name';
  }

  @override
  String todayTimerPlace(int place, int count) {
    return '$place من $count';
  }

  @override
  String get todayReorder => 'ترتيب';

  @override
  String get editorTitleNew => 'متتبع جديد';

  @override
  String get editorTitleEdit => 'تعديل المتتبع';

  @override
  String get editorMissing => 'لم يعد هذا المتتبع موجودًا.';

  @override
  String get editorSaveFailed => 'لم يُحفظ المتتبع. حاول مرة أخرى.';

  @override
  String get editorDiscarded => 'أُهملت التعديلات';

  @override
  String get editorTemplatesTitle => 'ابدأ من مثال، أو املأ الحقول بنفسك';

  @override
  String get editorExamples => 'أو ابدأ من مثال وعدّله كما تريد';

  @override
  String editorTemplateApplied(String name) {
    return 'حلّ مثال «$name» محل ما أدخلته';
  }

  @override
  String get editorTemplateSleep => 'النوم';

  @override
  String get editorTemplateStudy => 'وقت الدراسة';

  @override
  String get editorTemplateWater => 'الماء';

  @override
  String get editorTemplateProtein => 'البروتين';

  @override
  String get editorTemplatePhone => 'وقت الهاتف';

  @override
  String get editorTemplateFieldAsleep => 'فترة النوم';

  @override
  String get editorTemplateFieldQuality => 'الجودة';

  @override
  String get editorTemplateFieldTime => 'الوقت المستغرق';

  @override
  String get editorTemplateFieldTopic => 'الموضوع';

  @override
  String get editorTemplateFieldAmount => 'الكمية';

  @override
  String get editorTemplateUnitCups => 'أكواب';

  @override
  String get editorTemplateUnitGrams => 'غ';

  @override
  String get editorNameLabel => 'اسم المتتبع';

  @override
  String get editorNameMissing => 'اكتب اسمًا للمتتبع.';

  @override
  String get editorColorLabel => 'اللون';

  @override
  String editorColorName(String color) {
    String _temp0 = intl.Intl.selectLogic(color, {
      'blue': 'أزرق',
      'green': 'أخضر',
      'pink': 'وردي',
      'cyan': 'سماوي',
      'amber': 'كهرماني',
      'violet': 'بنفسجي',
      'orange': 'برتقالي',
      'lime': 'ليموني',
      'red': 'أحمر',
      'orchid': 'أرجواني',
      'silver': 'فضي',
      'other': 'لون',
    });
    return '$_temp0';
  }

  @override
  String get editorColorCustom => 'لون مخصص';

  @override
  String get editorColorHue => 'درجة اللون';

  @override
  String get editorColorStrength => 'قوة اللون';

  @override
  String get editorColorBrightness => 'السطوع';

  @override
  String get editorIconTitle => 'الأيقونة';

  @override
  String get editorIconChange => 'تغيير الأيقونة';

  @override
  String get editorIconTabIcons => 'أيقونات';

  @override
  String get editorIconTabEmoji => 'إيموجي';

  @override
  String get editorIconTabLetters => 'أحرف';

  @override
  String get editorIconSearch => 'ابحث عن أيقونة';

  @override
  String get editorIconOutline => 'مفرّغة';

  @override
  String get editorIconNoResults => 'لا توجد أيقونة تطابق هذا البحث';

  @override
  String get editorIconNoResultsHint => 'جرّب كلمة أخرى، أو استخدم إيموجي أو أحرفًا.';

  @override
  String get editorIconSuggested => 'مقترحة';

  @override
  String editorIconSuggestion(String name) {
    return 'أيقونة مقترحة: $name';
  }

  @override
  String get editorIconRecent => 'المستخدمة مؤخرًا';

  @override
  String get editorIconEmojiHint => 'اكتب إيموجي';

  @override
  String get editorIconLettersHint => 'حرف أو حرفان';

  @override
  String editorIconGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'study': 'الدراسة',
      'work': 'العمل',
      'health': 'الصحة',
      'sleep': 'النوم',
      'fitness': 'الرياضة',
      'food': 'الطعام',
      'drink': 'المشروبات',
      'faith': 'العبادة',
      'money': 'المال',
      'home': 'المنزل',
      'family': 'العائلة',
      'hobbies': 'الهوايات',
      'travel': 'السفر',
      'technology': 'التقنية',
      'quit': 'الإقلاع',
      'mood': 'المزاج',
      'nature': 'الطبيعة',
      'animals': 'الحيوانات',
      'vehicles': 'المركبات',
      'other': 'الرموز',
    });
    return '$_temp0';
  }

  @override
  String get editorFieldsTitle => 'ما تسجّله';

  @override
  String get editorFieldsEmpty => 'اختر أول ما تريد تسجيله.';

  @override
  String get editorFieldsMissing => 'أضف حقلًا واحدًا على الأقل.';

  @override
  String get editorFieldAdd => 'إضافة حقل';

  @override
  String get editorFieldPickType => 'ما نوع الحقل؟';

  @override
  String get editorFieldTitle => 'الحقل';

  @override
  String editorFieldType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'timeRange': 'فترة زمنية',
      'timeOfDay': 'وقت من اليوم',
      'duration': 'مدة',
      'number': 'رقم',
      'yesNo': 'تم أو لم يتم',
      'rating': 'تقييم',
      'singleSelect': 'خيار واحد',
      'multiSelect': 'عدة خيارات',
      'text': 'نص',
      'other': 'حقل',
    });
    return '$_temp0';
  }

  @override
  String editorFieldTypeHint(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'timeRange': 'بداية ونهاية، ويمكن للمؤقت تعبئتها.',
      'timeOfDay': 'لحظة من اليوم، مثل وقت الاستيقاظ.',
      'duration': 'المدة المستغرقة، ويمكن للمؤقت تعبئتها.',
      'number': 'كمية، مع وحدة إن أردت.',
      'yesNo': 'لمسة واحدة عند الإنجاز.',
      'rating': 'درجة على مقياس تحدده.',
      'singleSelect': 'عنصر واحد من قائمتك.',
      'multiSelect': 'أي عدد من عناصر قائمتك.',
      'text': 'ملاحظة قصيرة.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get editorFieldChangeType => 'تغيير النوع';

  @override
  String get editorFieldTypeFixed => 'يبقى النوع كما هو لأن التسجيلات السابقة تعتمد عليه.';

  @override
  String get editorFieldName => 'اسم الحقل';

  @override
  String get editorFieldNameMissing => 'اكتب اسمًا للحقل.';

  @override
  String get editorFieldNameTaken => 'يوجد حقل آخر بهذا الاسم.';

  @override
  String get editorFieldRemove => 'إزالة الحقل';

  @override
  String editorFieldRemoved(String name) {
    return 'أُزيل حقل «$name»';
  }

  @override
  String get editorFieldMain => 'رئيسي';

  @override
  String get editorUnitLabel => 'الوحدة';

  @override
  String get editorUnitHint => 'اختيارية، مثل: صفحات أو كم';

  @override
  String get editorRatingMax => 'أعلى تقييم';

  @override
  String editorRatingRange(int max) {
    return 'من 1 إلى $max';
  }

  @override
  String get editorOptionsLabel => 'الخيارات';

  @override
  String editorOptionHint(int number) {
    return 'الخيار $number';
  }

  @override
  String get editorOptionAdd => 'إضافة خيار';

  @override
  String get editorOptionRemove => 'إزالة الخيار';

  @override
  String get editorOptionsMissing => 'أضف خيارًا واحدًا على الأقل.';

  @override
  String get editorOptionBlank => 'اكتب اسم كل خيار أو أزله.';

  @override
  String get editorGoalTitle => 'الهدف';

  @override
  String get editorGoalMainField => 'الحقل الرئيسي الذي يُقاس به الهدف';

  @override
  String get editorGoalNone => 'بلا هدف';

  @override
  String get editorGoalAtLeast => 'على الأقل';

  @override
  String get editorGoalAtMost => 'على الأكثر';

  @override
  String get editorGoalBetween => 'بين حدين';

  @override
  String get editorGoalAfter => 'بعد';

  @override
  String get editorGoalBefore => 'قبل';

  @override
  String get editorGoalTarget => 'المستهدف';

  @override
  String get editorGoalLimit => 'الحد';

  @override
  String get editorGoalLowest => 'الحد الأدنى';

  @override
  String get editorGoalHighest => 'الحد الأعلى';

  @override
  String get editorGoalEarliest => 'أبكر وقت';

  @override
  String get editorGoalLatest => 'آخر وقت';

  @override
  String get editorGoalSet => 'أدخل';

  @override
  String get editorGoalValueMissing => 'أدخل قيمة للهدف.';

  @override
  String get editorGoalValueZero => 'يجب أن تكون القيمة أكبر من صفر.';

  @override
  String get editorGoalOrder => 'الحد الأدنى أكبر من الحد الأعلى.';

  @override
  String get editorGoalPreviewNone => 'تُحفظ التسجيلات دون احتساب نتيجة.';

  @override
  String get editorGoalPreviewDone => 'يُحتسب اليوم عند تسجيل الإنجاز.';

  @override
  String get editorGoalPreviewUnmeasured =>
      'لا يمكن تحديد هدف لهذا النوع من الحقول. لتحديد هدف، أضف رقمًا أو مدة أو تقييمًا أو وقتًا.';

  @override
  String editorGoalPreviewAtLeast(String value) {
    return 'الهدف بلوغ $value على الأقل في اليوم.';
  }

  @override
  String editorGoalPreviewAtLeastPart(String value, String percent) {
    return 'وما دون ذلك يُحتسب بنسبته، فعند تسجيل $value تكون النتيجة $percent.';
  }

  @override
  String editorGoalPreviewAtMost(String value) {
    return 'الهدف ألا تتجاوز $value في اليوم.';
  }

  @override
  String editorGoalPreviewAtMostPart(String value, String percent) {
    return 'ضمن الحد يُحتسب اليوم كاملًا، وفوقه تنخفض النتيجة، فعند تسجيل $value تصبح $percent.';
  }

  @override
  String editorGoalPreviewZero(String percent) {
    return 'الهدف أن يبقى اليوم عند الصفر، وأي مقدار فوقه نتيجته $percent.';
  }

  @override
  String get editorGoalPreviewLogZero =>
      'اليوم الذي لا تسجيل فيه لا يُحتسب، فسجّل 0 إن لم يكن هناك شيء.';

  @override
  String editorGoalPreviewBetween(String lower, String upper) {
    return 'الهدف أن يكون مجموع اليوم بين $lower و$upper. وكلما ابتعدت عن هذا النطاق انخفضت النتيجة.';
  }

  @override
  String editorGoalPreviewRatingAtLeast(String value, String max) {
    return 'الهدف أن يكون متوسط تقييم اليوم $value من $max أو أعلى.';
  }

  @override
  String editorGoalPreviewRatingAtMost(String value, String max) {
    return 'الهدف أن يكون متوسط تقييم اليوم $value من $max أو أقل.';
  }

  @override
  String editorGoalPreviewRatingBetween(String lower, String upper, String max) {
    return 'الهدف أن يكون متوسط تقييم اليوم بين $lower و$upper من $max.';
  }

  @override
  String editorGoalPreviewTimeAfter(String time) {
    return 'الهدف أن يكون الوقت $time أو بعده.';
  }

  @override
  String editorGoalPreviewTimeBefore(String time) {
    return 'الهدف أن يكون الوقت $time أو قبله.';
  }

  @override
  String editorGoalPreviewTimeBetween(String lower, String upper) {
    return 'الهدف أن يقع الوقت بين $lower و$upper.';
  }

  @override
  String get editorGoalHistory => 'تحتفظ الأيام السابقة بالهدف الذي سُجّلت به.';

  @override
  String editorHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ساعة',
      many: '$count ساعة',
      few: '$count ساعات',
      two: 'ساعتين',
      one: 'ساعة واحدة',
      zero: '0 ساعة',
    );
    return '$_temp0';
  }

  @override
  String editorMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتين',
      one: 'دقيقة واحدة',
      zero: '0 دقيقة',
    );
    return '$_temp0';
  }

  @override
  String editorPairJoin(String first, String second) {
    return '$first و$second';
  }

  @override
  String editorListSeparator(String first, String second) {
    return '$first، $second';
  }

  @override
  String editorListMiddle(String first, String second) {
    return '$first و$second';
  }

  @override
  String get editorScheduleTitle => 'الجدول';

  @override
  String get editorScheduleDaily => 'كل يوم';

  @override
  String get editorScheduleWeekdays => 'أيام محددة';

  @override
  String get editorScheduleWeekly => 'مرات في الأسبوع';

  @override
  String get editorScheduleInterval => 'كل عدة أيام';

  @override
  String get editorScheduleNeedsGoal => 'حدّد هدفًا أولًا، ثم اختر أيامه.';

  @override
  String get editorScheduleTimesLabel => 'عدد المرات';

  @override
  String editorScheduleTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة',
      many: '$count مرة',
      few: '$count مرات',
      two: 'مرتين',
      one: 'مرة',
      zero: '0 مرة',
    );
    return '$_temp0';
  }

  @override
  String get editorScheduleGap => 'التكرار كل';

  @override
  String editorScheduleDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوم',
      zero: '0 يوم',
    );
    return '$_temp0';
  }

  @override
  String get editorScheduleStart => 'أول يوم';

  @override
  String editorScheduleToday(String date) {
    return 'اليوم، $date';
  }

  @override
  String get editorSchedulePreviewDaily => 'الهدف مطلوب كل يوم.';

  @override
  String editorSchedulePreviewWeekdays(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الهدف مطلوب أيام $days.',
      two: 'الهدف مطلوب يومي $days.',
      one: 'الهدف مطلوب يوم $days.',
    );
    return '$_temp0';
  }

  @override
  String editorSchedulePreviewWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الهدف مطلوب $count مرة في الأسبوع، في أي أيام.',
      many: 'الهدف مطلوب $count مرة في الأسبوع، في أي أيام.',
      few: 'الهدف مطلوب $count مرات في الأسبوع، في أي أيام.',
      two: 'الهدف مطلوب مرتين في الأسبوع، في أي يومين.',
      one: 'الهدف مطلوب مرة في الأسبوع، في أي يوم.',
      zero: 'الهدف غير مطلوب.',
    );
    return '$_temp0';
  }

  @override
  String editorSchedulePreviewInterval(String dates) {
    return 'الأيام التالية: $dates.';
  }

  @override
  String get editorScheduleNoDays => 'اختر يومًا واحدًا على الأقل.';

  @override
  String get editorDetailsTitle => 'المزيد';

  @override
  String get editorCategory => 'التصنيف';

  @override
  String get editorCategoryNone => 'بلا تصنيف';

  @override
  String get editorCategoryNew => 'تصنيف جديد';

  @override
  String get editorEntryMode => 'التسجيل في اليوم';

  @override
  String get editorEntryOnce => 'مرة واحدة';

  @override
  String get editorEntryMany => 'عدة مرات';

  @override
  String get editorEntryOnceHint => 'التسجيل مجددًا في اليوم نفسه يحل محل السابق.';

  @override
  String get editorEntryManyHint => 'يُحفظ كل تسجيل في اليوم.';

  @override
  String get editorTimeline => 'الإظهار على الخط الزمني';

  @override
  String get editorTimelineHint => 'تظهر فتراته وجلسات المؤقت على خط اليوم.';

  @override
  String get editorIncrease => 'زيادة';

  @override
  String get editorDecrease => 'إنقاص';

  @override
  String get editorPadDelete => 'حذف رقم';

  @override
  String get editorPadPoint => 'الفاصلة العشرية';

  @override
  String get trackersNew => 'متتبع جديد';

  @override
  String get trackersFilterActive => 'النشطة';

  @override
  String get trackersFilterArchived => 'المؤرشفة';

  @override
  String get trackersFilterDeleted => 'المحذوفة';

  @override
  String get trackersEmptyActive => 'لا توجد متتبعات بعد. أنشئ متتبعًا لأي شيء تريد متابعته.';

  @override
  String get trackersEmptyArchived =>
      'لا توجد متتبعات مؤرشفة. أرشف متتبعًا لتضعه جانبًا مع الاحتفاظ بسجله.';

  @override
  String get trackersEmptyDeleted => 'لم يُحذف شيء خلال آخر 30 يومًا.';

  @override
  String get trackersDeletedFooter => 'تبقى العناصر المحذوفة هنا 30 يومًا، ثم تُزال نهائيًا.';

  @override
  String trackersDeletedDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يُزال نهائيًا بعد $days يوم',
      many: 'يُزال نهائيًا بعد $days يومًا',
      few: 'يُزال نهائيًا بعد $days أيام',
      two: 'يُزال نهائيًا بعد يومين',
      one: 'يُزال نهائيًا غدًا',
      zero: 'يُزال نهائيًا اليوم',
    );
    return '$_temp0';
  }

  @override
  String get trackersNoCategory => 'بلا تصنيف';

  @override
  String get trackersCategoryEmpty => 'لا توجد متتبعات هنا بعد';

  @override
  String trackersMore(String name) {
    return 'خيارات $name';
  }

  @override
  String get trackersStatistics => 'الإحصاءات';

  @override
  String get trackersDuplicate => 'إنشاء نسخة';

  @override
  String trackersCopyName(String name) {
    return '$name (نسخة)';
  }

  @override
  String trackersCopyNameNumbered(String name, int number) {
    return '$name (نسخة $number)';
  }

  @override
  String get trackersCategory => 'التصنيف';

  @override
  String get trackersArchive => 'أرشفة';

  @override
  String get trackersUnarchive => 'إعادة إلى النشطة';

  @override
  String get trackersRestore => 'استعادة';

  @override
  String get trackersMoveUp => 'نقل إلى أعلى';

  @override
  String get trackersMoveDown => 'نقل إلى أسفل';

  @override
  String trackersArchivedToast(String name) {
    return 'أُرشف «$name»';
  }

  @override
  String trackersUnarchivedToast(String name) {
    return 'عاد «$name» إلى النشطة';
  }

  @override
  String trackersDeletedToast(String name) {
    return 'حُذف «$name»';
  }

  @override
  String get trackersCategories => 'التصنيفات';

  @override
  String get trackersCategoriesHint => 'اضغط مطولًا على التصنيف واسحبه لتغيير الترتيب.';

  @override
  String get trackersCategoriesEmpty => 'تجمع التصنيفات متتبعاتك، مثل الدراسة أو الصحة.';

  @override
  String get trackersCategoryNew => 'تصنيف جديد';

  @override
  String get trackersCategoryRename => 'تعديل التصنيف';

  @override
  String get trackersCategoryName => 'الاسم';

  @override
  String get trackersCategoryNameTaken => 'يوجد تصنيف بهذا الاسم.';

  @override
  String get trackersCategoryNameEmpty => 'اكتب اسمًا أولًا.';

  @override
  String get trackersCategoryDelete => 'حذف التصنيف';

  @override
  String trackersCategoryDeletedToast(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أصبحت متتبعاته بلا تصنيف.',
      two: 'أصبح متتبعاه بلا تصنيف.',
      one: 'أصبح متتبعه بلا تصنيف.',
      zero: 'لم يكن يضم أي متتبع.',
    );
    return 'حُذف «$name». $_temp0';
  }

  @override
  String trackersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count متتبع',
      many: '$count متتبعًا',
      few: '$count متتبعات',
      two: 'متتبعان',
      one: 'متتبع واحد',
      zero: 'لا متتبعات',
    );
    return '$_temp0';
  }

  @override
  String get trackersMeasureTimeRange => 'فترة زمنية';

  @override
  String get trackersMeasureTimeOfDay => 'وقت من اليوم';

  @override
  String get trackersMeasureDuration => 'مدة';

  @override
  String get trackersMeasureNumber => 'رقم';

  @override
  String trackersMeasureNumberUnit(String unit) {
    return 'رقم ($unit)';
  }

  @override
  String get trackersMeasureYesNo => 'تم أو لم يتم';

  @override
  String trackersMeasureRating(int max) {
    return 'تقييم من $max';
  }

  @override
  String get trackersMeasureSingle => 'خيار واحد';

  @override
  String get trackersMeasureMulti => 'عدة خيارات';

  @override
  String get trackersMeasureText => 'نص';

  @override
  String trackersGoalAtLeast(String value) {
    return '$value على الأقل';
  }

  @override
  String trackersGoalAtMost(String value) {
    return '$value على الأكثر';
  }

  @override
  String trackersGoalBetween(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String trackersGoalFromTime(String time) {
    return 'في $time أو بعدها';
  }

  @override
  String trackersGoalByTime(String time) {
    return 'بحلول $time';
  }

  @override
  String get trackersScheduleDaily => 'كل يوم';

  @override
  String trackersScheduleWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة في الأسبوع',
      many: '$count مرة في الأسبوع',
      few: '$count مرات في الأسبوع',
      two: 'مرتان في الأسبوع',
      one: 'مرة في الأسبوع',
    );
    return '$_temp0';
  }

  @override
  String trackersScheduleEvery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count يوم',
      many: 'كل $count يومًا',
      few: 'كل $count أيام',
      two: 'كل يومين',
      one: 'كل يوم',
    );
    return '$_temp0';
  }

  @override
  String trackersWeekdayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'd1': 'الاثنين',
      'd2': 'الثلاثاء',
      'd3': 'الأربعاء',
      'd4': 'الخميس',
      'd5': 'الجمعة',
      'd6': 'السبت',
      'other': 'الأحد',
    });
    return '$_temp0';
  }

  @override
  String trackersWeekdayRange(String from, String to) {
    return '$from إلى $to';
  }

  @override
  String get trackersListComma => '، ';

  @override
  String get trackersDragHint => 'اضغط مطوّلًا على المتتبع لسحبه.';
}
