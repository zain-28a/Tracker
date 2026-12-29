import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter/widgets.dart';

const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _enDaysLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _enMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _arDays = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _arMonths = [
  'كانون الثاني',
  'شباط',
  'آذار',
  'نيسان',
  'أيار',
  'حزيران',
  'تموز',
  'آب',
  'أيلول',
  'تشرين الأول',
  'تشرين الثاني',
  'كانون الأول',
];

String _two(int n) => n.toString().padLeft(2, '0');
String _time(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

/// English words for the gallery and the tests.
final TimelineStrings englishStrings = TimelineStrings(
  direction: TextDirection.ltr,
  axisLabel: (unit, date, {required compact}) => switch (unit) {
    TimelineUnit.month => _enMonths[date.month - 1].substring(0, 3),
    TimelineUnit.day => compact ? '${date.day}' : '${_enDays[date.weekday - 1]} ${date.day}',
    _ => _time(date),
  },
  axisContext: (unit, date) => switch (unit) {
    TimelineUnit.day => '${_enDaysLong[date.weekday - 1]} ${date.day} ${_enMonths[date.month - 1]}',
    TimelineUnit.month => '${_enMonths[date.month - 1]} ${date.year}',
    _ => '${date.year}',
  },
  now: _time,
  backToNow: 'Now',
  duration: (d) => d.inHours == 0
      ? '${d.inMinutes} min'
      : d.inMinutes % 60 == 0
      ? '${d.inHours} h'
      : '${d.inHours} h ${d.inMinutes % 60} min',
  pointTime: (p) => p.allDay
      ? 'Any time'
      : p.end == null
      ? _time(p.start)
      : '${_time(p.start)} to ${_time(p.end!)}',
  moment: (t, {required dateOnly}) => dateOnly
      ? '${_enDays[t.weekday - 1]} ${t.day} ${_enMonths[t.month - 1].substring(0, 3)}'
      : '${_enDays[t.weekday - 1]} ${_time(t)}',
  stretch: (a, b) => '${_time(a)} – ${_time(b)}',
  postponed: (n) => n == 1
      ? 'postponed once'
      : n == 2
      ? 'postponed twice'
      : 'postponed $n times',
  overdueCount: (n) => '$n overdue',
  deadlineOf: (p) => 'Due: ${p.title}',
  timeLeft: (d) => d.inDays > 1 ? '${d.inDays} days left' : '${d.inHours} hours left',
  timePast: (d) => d.inDays > 1 ? '${d.inDays} days late' : '${d.inHours} hours late',
  viewLabel: 'Timeline',
  dayHeading: (d) => '${_enDaysLong[d.weekday - 1]} ${d.day} ${_enMonths[d.month - 1]}',
  pointSummary: (p, {required isOverdue}) =>
      '${isOverdue
          ? 'Overdue task'
          : p.isTask
          ? 'Task'
          : 'Appointment'}: ${p.title}, ${_time(p.start)}',
  spanSummary: (s) => '${s.title} from ${_time(s.start)}',
  emptyList: 'Nothing here yet',
);

/// Arabic words for the gallery and the tests.
final TimelineStrings arabicStrings = TimelineStrings(
  direction: TextDirection.rtl,
  axisLabel: (unit, date, {required compact}) => switch (unit) {
    TimelineUnit.month => '${date.month}',
    TimelineUnit.day => compact ? '${date.day}' : '${_arDays[date.weekday - 1]} ${date.day}',
    _ => _time(date),
  },
  axisContext: (unit, date) => switch (unit) {
    TimelineUnit.day => '${_arDays[date.weekday - 1]} ${date.day} ${_arMonths[date.month - 1]}',
    TimelineUnit.month => '${_arMonths[date.month - 1]} ${date.year}',
    _ => '${date.year}',
  },
  now: _time,
  backToNow: 'الآن',
  duration: (d) => d.inHours == 0
      ? '${d.inMinutes} د'
      : d.inMinutes % 60 == 0
      ? '${d.inHours} س'
      : '${d.inHours} س ${d.inMinutes % 60} د',
  pointTime: (p) => p.allDay
      ? 'في أي وقت'
      : p.end == null
      ? _time(p.start)
      : '${_time(p.start)} إلى ${_time(p.end!)}',
  moment: (t, {required dateOnly}) => dateOnly
      ? '${_arDays[t.weekday - 1]} ${t.day}/${t.month}'
      : '${_arDays[t.weekday - 1]} ${_time(t)}',
  stretch: (a, b) => '${_time(a)} – ${_time(b)}',
  postponed: (n) => n == 1
      ? 'أُجّلت مرة'
      : n == 2
      ? 'أُجّلت مرتين'
      : 'أُجّلت $n مرات',
  overdueCount: (n) => '$n متأخرة',
  deadlineOf: (p) => 'موعد نهائي: ${p.title}',
  timeLeft: (d) => 'بقي ${d.inDays} أيام',
  timePast: (d) => 'فات منذ ${d.inDays} أيام',
  viewLabel: 'الخط الزمني',
  dayHeading: (d) => '${_arDays[d.weekday - 1]} ${d.day} ${_arMonths[d.month - 1]}',
  pointSummary: (p, {required isOverdue}) =>
      '${isOverdue
          ? 'مهمة متأخرة'
          : p.isTask
          ? 'مهمة'
          : 'موعد'}: ${p.title}، ${_time(p.start)}',
  spanSummary: (s) => '${s.title} من ${_time(s.start)}',
  emptyList: 'لا شيء هنا بعد',
);
