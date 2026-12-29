import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/quick_add/quick_add_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import 'quick_add_support.dart';

void main() {
  runTable('everyday English', <Case>[
    ('Pick up the kids at 3:15pm', 'Pick up the kids', '*12-28 15:15'),
    ('haircut sat 11am', 'haircut', '01-02 11:00'),
    ("doctor's appointment next Tue at 2:45 pm", "doctor's appointment", '01-05 14:45'),
    ('pay electricity bill by end of month', 'pay electricity bill', 'due 12-31'),
    ('submit assignment due tomorrow at 11:59pm', 'submit assignment', 'due 12-29 23:59'),
    ('team call every weekday at 9am', 'team call every weekday', '*12-29 09:00'),
    ('lunch with Omar tmrw 1pm', 'lunch with Omar', '12-29 13:00'),
    (
      'take out the trash every Tuesday night',
      'take out the trash',
      '*12-29 21:00~, every 1 week tu',
    ),
    ('flight to Dubai on 14 Feb at 6:20 am', 'flight to Dubai', '02-14 06:20'),
    ('renew insurance in 10 days', 'renew insurance', '01-07'),
    ('book club first Thursday of the month', 'book club first Thursday of the month', ''),
    ('read for 20 mins before bed', 'read before bed', '20m'),
    ('Meeting w/ Sara Jan 7 10:30-11:15', 'Meeting w/ Sara', '01-07 10:30?, 45m'),
    ('yoga Mon/Wed/Fri at 7am', 'yoga Mon/Wed/Fri', '*12-29 07:00'),
    ('watch the match tonight 10:45pm', 'watch the match', '12-28 22:45'),
    ('walk the dog twice a day', 'walk the dog twice a day', ''),
    (
      'gym every Sunday, Tuesday and Thursday at 6:30pm for 90 min',
      'gym',
      '*12-29 18:30, 90m, every 1 week tu+th+su',
    ),
    ('call grandma this weekend', 'call grandma this weekend', ''),
    ('finish chapter 4 by Sunday evening', 'finish chapter 4', 'due 01-03 18:00~'),
    ('dinner at 7 with Ahmad on Thursday', 'dinner with Ahmad', '12-31 07:00?'),
    ('rent on the 1st of every month', 'rent', '01-01, every 1 month'),
    (
      'every 2 days water the cactus until March 1',
      'water the cactus',
      '*12-28, every 2 day until 03-01',
    ),
    ('exam 9-11am Wednesday', 'exam', '12-30 09:00, 120m'),
    ('remind me to call the bank in 15 min', 'remind me to call the bank', '*12-28 10:15'),
    ('Q3 review 11am', 'Q3 review', '*12-28 11:00'),
    ('swim 3x a week', 'swim 3x a week', ''),
    ('gym tomorrow, 6 pm, 1 hour', 'gym', '12-29 18:00, 60m'),
    ('Study 2h Thursday at 4 p.m.', 'Study', '12-31 16:00, 120m'),
    ('high priority: fix the leak today', 'fix the leak', '12-28, !high'),
    ('meds at 1am', 'meds', '*12-28 01:00'),
    ('leave home tomorrow at 4:30am', 'leave home', '12-28 04:30'),
    ('dentist on Jan 5 from 2:30 to 3:15pm', 'dentist', '01-05 14:30, 45m'),
    ('call Dana Sunday the 10th at noon', 'call Dana', '01-10 12:00'),
    ('gym every Monday from 6pm to 7:30pm', 'gym', '*12-28 18:00, 90m, every 1 week mo'),
    ('standup every day until Friday at 9am', 'standup', '*12-29 09:00, every 1 day until 01-01'),
    ('return the library books in a week', 'return the library books', '01-04'),
    ('buy milk, eggs and 6 rolls tonight', 'buy milk, eggs and 6 rolls', '12-28 21:00~'),
    ('rent every month on the 1st at 9am', 'rent', '01-01 09:00, every 1 month'),
    ('backup on the 28th of each month at 9am', 'backup', '01-28 09:00, every 1 month'),
    ('invoice 31st of every month', 'invoice', '12-31, every 1 month'),
    ('the 5th of every 3 months pay tax', 'pay tax', '01-05, every 3 month'),
    ('rent on the 1st of every month until 1 June', 'rent', '01-01, every 1 month until 06-01'),
    ('rent on the 1st of every month starting 15 February', 'rent', '03-01, every 1 month'),
    ('the 3rd of every week', 'the 3rd of every week', ''),
    ('watch Friday the 13th', 'watch Friday the 13th', ''),
    ('clean Monday 3rd floor', 'clean 3rd floor', '01-04'),
    ('lunch Sunday 10th at 1pm', 'lunch', '01-10 13:00'),
    ('meds every day at 3pm until 5 January', 'meds', '*12-28 15:00, every 1 day until 01-05'),
    ('pay card every 1st of the month', 'pay card', '01-01, every 1 month'),
    ('submit by midnight', 'submit', 'due *12-28 00:00'),
    ('submit before midnight tomorrow', 'submit', 'due 12-29 00:00'),
    ('make a midnight snack', 'make a midnight snack', ''),
    ('until Friday at 9am standup every day', 'standup', '*12-29 09:00, every 1 day until 01-01'),
    ('laundry every other Sunday', 'laundry', '*01-03, every 2 week su'),
    ('review every second Monday at 9am', 'review', '*01-04 09:00, every 2 week mo'),
    ('concert 31 Dec 11:30pm - 1am', 'concert', '12-31 23:30, 90m'),
  ]);
  runTable('everyday Arabic', <Case>[
    ('موعد الحلاق بكرا الساعة 4 ونص العصر', 'موعد الحلاق', '12-29 16:30'),
    ('اتصل بالبنك الأحد الصبح الساعة 10', 'اتصل بالبنك', '01-03 10:00'),
    ('دفع فاتورة الكهربا قبل آخر الشهر', 'دفع فاتورة الكهربا', 'due 12-31'),
    ('عيد ميلاد ماما بـ 14 شباط', 'عيد ميلاد ماما', '02-14'),
    ('جيم كل سبت واتنين واربعا الساعة 7 المسا', 'جيم', '*12-28 19:00, every 1 week mo+we+sa'),
    ('امتحان الرياضيات الأربعاء الجاي الساعة 8:30 الصبح', 'امتحان الرياضيات', '12-30 08:30'),
    ('أخد الدوا كل يوم 9 بالليل', 'أخد الدوا', '*12-28 21:00, every 1 day'),
    ('سهرة عند خالد الليلة عالتسعة', 'سهرة عند خالد', '12-28 21:00'),
    ('درس قيادة بكرا من 3 لـ 4 ونص', 'درس قيادة', '12-29 15:00?, 90m'),
    ('تسليم الوظيفة آخر موعد بكرا الساعة 11:59 المسا', 'تسليم الوظيفة', 'due 12-29 23:59'),
    ('مكالمة مع المدير عقب باجر الساعة 10 الصبح', 'مكالمة مع المدير', '12-30 10:00'),
    ('سفر يوم الجمعة الساعة 3 الفجر', 'سفر', '12-31 03:00'),
    ('فطور مع الشباب يوم الجمعة 10 ونص', 'فطور مع الشباب', '01-01 10:30?'),
    ('مشي ساعة ونص كل يوم بعد العصر', 'مشي بعد العصر', '*12-28, 90m, every 1 day'),
    ('اجتماع الفريق الساعة 12 الظهر يوم الاثنين', 'اجتماع الفريق', '01-04 12:00'),
    ('قراءة 20 صفحة كل يوم', 'قراءة 20 صفحة', '*12-28, every 1 day'),
    ('شراء 2 كيلو بندورة اليوم', 'شراء 2 كيلو بندورة', '12-28'),
    ('دكتور الأسنان يوم ٧ كانون التاني الساعة ٣ ونص', 'دكتور الأسنان', '01-07 15:30?'),
    (
      'محاضرة أونلاين اليوم 8 مساءً لمدة ساعتين #جامعة !عالي',
      'محاضرة أونلاين',
      '12-28 20:00, 120m, #جامعة, !high',
    ),
    ('تمرين كل يومين الساعة 6 الصبح لمدة 45 دقيقة', 'تمرين', '*12-29 06:00, 45m, every 2 day'),
    ('زيارة تيتا الجمعة بعد الصلاة', 'زيارة تيتا بعد الصلاة', '01-01'),
    ('باجر الساعة 5 العصر تمرين', 'تمرين', '12-29 17:00'),
    ('موعد الطبيب الخميس القادم الساعة الحادية عشرة صباحا', 'موعد الطبيب', '12-31 11:00'),
    ('اجتماع الساعة 1 ونص بعد الظهر', 'اجتماع', '*12-28 13:30'),
    ('قهوة مع رامي بعد شوي', 'قهوة مع رامي بعد شوي', ''),
    ('نقل الأغراض السبت والأحد', 'نقل الأغراض السبت والأحد', ''),
    ('نوم 11 ونص بالليل', 'نوم', '*12-28 23:30'),
    ('دراسة 3 ساعات بكرا من الساعة 4', 'دراسة', '12-29 16:00?, 180m'),
    ('حجز المطعم لـ 5 أشخاص الخميس 9 المسا', 'حجز المطعم لـ 5 أشخاص', '12-31 21:00'),
    ('مباراة سوريا والأردن اليوم الساعة 7', 'مباراة سوريا والأردن', '12-28 19:00?'),
    ('اشتراك النادي كل 3 شهور', 'اشتراك النادي', '*12-28, every 3 month'),
    ('كل جمعة غدا عند أهلي', 'غدا عند أهلي', '*01-01, every 1 week fr'),
    ('اتصال مع العميل 2:30 ظهرًا', 'اتصال مع العميل', '*12-28 14:30'),
    ('منبه بكرا 5 ونص الفجر', 'منبه', '12-29 05:30'),
    ('شغل ع المشروع بكرا بعد الظهر', 'شغل ع المشروع', '12-29 15:00~'),
    ('دفع القسط يوم 1 من كل شهر', 'دفع القسط', '01-01, every 1 month'),
    ('اجتماع نهار الثلاثاء الساعة 10', 'اجتماع', '12-29 10:00?'),
    ('بدي روح عالسوق السبت الجاي', 'بدي روح عالسوق', '01-02'),
    ('مقابلة شغل الاربعا ١١ ص', 'مقابلة شغل', '12-30 11:00'),
    ('حفلة تخرج سارة ٢٠ حزيران ٢٠٢٧ الساعة ٦ مساءً', 'حفلة تخرج سارة', '06-20 18:00'),
    ('مراجعة الدرس بكرا الساعة وحدة ونص', 'مراجعة الدرس', '12-29 13:30?'),
    ('ذكرني اتصل بأبو أحمد بعد ساعتين', 'ذكرني اتصل بأبو أحمد', '*12-28 12:00'),
    ('تنظيف السيارة بكرة المغرب', 'تنظيف السيارة', '12-29 18:00~'),
    ('دوام كل يوم من 8 الصبح لـ 4 العصر', 'دوام', '*12-29 08:00, 480m, every 1 day'),
    ('دفع الإيجار ١٥ من كل شهر', 'دفع الإيجار', '01-15, every 1 month'),
    ('دفع الإيجار كل شهر يوم 15 الساعة 10 الصبح', 'دفع الإيجار', '01-15 10:00, every 1 month'),
    ('دواء كل يوم الساعة 8 لحد 5 يناير', 'دواء', '*12-29 08:00?, every 1 day until 01-05'),
    ('أول كل شهر دفع الإيجار', 'دفع الإيجار', '01-01, every 1 month'),
    ('أول خميس من كل شهر عشا', 'أول خميس من كل شهر عشا', ''),
    ('كل يوم غدا صحي', 'غدا صحي', '*12-28, every 1 day'),
    ('تمرين كل يوم من غدًا', 'تمرين', '12-29, every 1 day'),
    ('سحب الرصيد عالعشرة', 'سحب الرصيد', '*12-28 22:00?'),
    ('اجتماع عالتلات', 'اجتماع عالتلات', ''),
    ('عالخمسة ونص بكرا موعد', 'موعد', '12-29 17:30?'),
    ('مشي بكرا 5 ونص كيلو', 'مشي 5 ونص كيلو', '12-29'),
    ('مشي من 3 لـ 4 ونص كيلو', 'مشي من 3 لـ 4 ونص كيلو', ''),
    ('طيارة بيروت الساعة 12 ونص بالليل يوم السبت', 'طيارة بيروت', '01-02 00:30'),
  ]);
  runTable('said on a Sunday', <Case>[
    ('call next Sunday', 'call', '01-10'),
    ('call Sunday', 'call', '01-10'),
    ('call this Sunday', 'call', '01-03'),
    ('call next Monday', 'call', '01-11'),
    ('call next week', 'call', '01-10'),
    ('call on Sunday next week', 'call', '01-10'),
    ('اتصال الأحد الجاي', 'اتصال', '01-10'),
    ('اتصال الأحد القادم', 'اتصال', '01-10'),
    ('اتصال هالأحد', 'اتصال', '01-03'),
    ('اتصال الأسبوع الجاي', 'اتصال', '01-10'),
    ('call by next Sunday', 'call', 'due 01-10'),
    ('call every Sunday', 'call', '*01-03, every 1 week su'),
  ], now: DateTime(2027, 1, 3, 10));
  runTable('after midnight', <Case>[
    ('call at 2am', 'call', '*12-28 02:00'),
    ('call at 1am', 'call', '*12-29 01:00'),
    ('gym 9am', 'gym', '*12-29 09:00'),
    ('gym 6pm', 'gym', '*12-29 18:00'),
    ('gym tomorrow 6pm', 'gym', '12-29 18:00'),
    ('oven in 2 hours', 'oven', '*12-28 03:30'),
    ('oven in 4 hours', 'oven', '*12-29 05:30'),
    ('سحور الساعة 3 الفجر', 'سحور', '*12-28 03:00'),
    ('سحور بعد ساعتين', 'سحور', '*12-28 03:30'),
    ('leave tomorrow 3am', 'leave', '12-29 03:00'),
    ('leave 29 December 3am', 'leave', '12-28 03:00'),
    ('سفر بكرا الساعة 4 الفجر', 'سفر', '12-29 04:00'),
    ('meds every day at 3am', 'meds', '*12-28 03:00, every 1 day'),
    ('leave today 3am', 'leave', '12-28 03:00'),
    ('leave tonight at 3am', 'leave', '12-28 03:00'),
    ('call at 5am', 'call', '*12-29 05:00'),
    ('nap from 2am to 6am', 'nap', '*12-28 02:00, 240m'),
    ('send it by 4am', 'send it', 'due *12-28 04:00'),
    ('call at midnight', 'call', '*12-29 00:00'),
    ('gym this Monday', 'gym', '12-28'),
    ('gym this Tuesday', 'gym', '12-29'),
    ('دوام الساعة 6 الصبح', 'دوام', '*12-29 06:00'),
  ], now: DateTime(2026, 12, 29, 1, 30));

  group('a repetition in the small hours', () {
    test('falls on the calendar day it is named with', () {
      final result = parse('سحور كل جمعة الساعة 4 الفجر');
      expect(result.start!.instant, DateTime(2027, 1, 1, 4));
      expect(describe(result), '*12-31 04:00, every 1 week th');
      expect(result.calendarRecurrence!.weekdays, <int>{DateTime.friday});
      final token = result.tokens.whereType<RecurrenceToken>().single;
      expect(token.recurrence.weekdays, <int>{DateTime.friday});
    });

    test('at night it follows the day, and an end moves along', () {
      final night = parse('حراسة كل خميس الساعة 1 بالليل');
      expect(night.start!.instant, DateTime(2027, 1, 1, 1));
      expect(describe(night), '*12-31 01:00, every 1 week th');
      expect(night.calendarRecurrence!.weekdays, <int>{DateTime.friday});
      final ended = parse('meds every day at 3am until 5 January');
      expect(ended.calendarRecurrence!.until, LogicalDate(2027, 1, 5));
      expect(ended.recurrence!.until, LogicalDate(2027, 1, 4));
    });

    test('the first of a month survives as the end of the one before', () {
      final result = parse('backup on the 1st of every month at 2am');
      final dates = result.recurrence!
          .occurrences(
            result.start!.date,
            from: LogicalDate(2027, 1, 1),
            to: LogicalDate(2027, 4, 30),
          )
          .map((date) => '${date.next}');
      expect(dates, <String>['2027-02-01', '2027-03-01', '2027-04-01', '2027-05-01']);
    });
  });

  test('every start is an occurrence of its own rule', () {
    for (final line in <String>[
      'gym every other Sunday', 'gym every other Sunday at 3am', 'gym every Mon and Thu 9am', //
      'gym on the 31st of every month', 'gym every 2 days at 6am', 'جيم كل سبت وأحد الساعة 4 الفجر',
    ]) {
      for (var day = 0; day < 40; day++) {
        for (final hour in <int>[1, 10, 23]) {
          final now = DateTime(2027, 1, 1 + day, hour);
          final result = parse(line, now: now);
          final start = result.start!;
          expect(result.recurrence!.includes(start.date, start.date), isTrue, reason: '$line $now');
          if (start.instant != null) expect(start.instant!.isAfter(now), isTrue, reason: line);
        }
      }
    }
  });

  test('a repetition and its end can be dismissed apart', () {
    const line = 'every day standup until Friday at 9am';
    final result = parse(line);
    expect(describe(result), '*12-29 09:00, every 1 day until 01-01');
    final end = result.tokens.whereType<RecurrenceEndToken>().single;
    expect(end.text, 'until Friday');
    final without = parse(line, dismissed: <String>{end.dismissalKey});
    expect(without.title, 'standup until Friday');
    expect(describe(without), '*12-29 09:00, every 1 day');
  });
}
