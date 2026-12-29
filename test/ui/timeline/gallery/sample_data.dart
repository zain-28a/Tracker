import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter/painting.dart';

/// The present in the gallery and in the tests: a Monday evening.
final DateTime sampleNow = DateTime(2026, 12, 28, 18, 40);

const Color _study = Color(0xFF7FA2FF);
const Color _run = Color(0xFF62D2A2);
const Color _read = Color(0xFFE3B25A);
const Color _work = Color(0xFFB79CFF);
const Color _home = Color(0xFFF08FA8);
const Color _health = Color(0xFF5CC8D9);

/// A repeatable pseudo random sequence in 0..1.
class _Dice {
  int _state = 20261228;
  double roll() {
    _state = (_state * 1103515245 + 12345) & 0x7fffffff;
    return _state / 0x7fffffff;
  }
}

/// Fourteen months of made-up life around [sampleNow], in Arabic or English.
TimelineData sampleData({bool arabic = false}) {
  String t(String en, String ar) => arabic ? ar : en;
  DateTime at(int day, int hour, [int minute = 0]) => DateTime(2026, 12, 28 + day, hour, minute);
  final dice = _Dice();

  final spans = <TimelineSpan>[];
  void log(String title, Color color, int day, double hour, double hours) {
    final start = at(day, 0, (hour * 60).round());
    final end = start.add(Duration(minutes: (hours * 60).round()));
    if (end.isAfter(sampleNow)) return;
    spans.add(
      TimelineSpan(id: 'span-${spans.length}', title: title, color: color, start: start, end: end),
    );
  }

  for (var day = -400; day <= -1; day++) {
    // Good weeks and slack ones.
    final mood = 0.35 + 0.65 * dice.roll() * (0.55 + 0.45 * ((day ~/ 17) % 3) / 2);
    if (dice.roll() < 0.86) {
      log(t('Study', 'الدراسة'), _study, day, 9 + dice.roll() * 1.5, 1 + 3 * mood);
    }
    if (dice.roll() < 0.5) {
      log(t('Work', 'العمل'), _work, day, 14 + dice.roll(), 0.8 + 2.4 * mood);
    }
    if (dice.roll() < 0.45) log(t('Run', 'الركض'), _run, day, 18 + dice.roll(), 0.5 + 0.6 * mood);
    if (dice.roll() < 0.6) {
      log(t('Reading', 'القراءة'), _read, day, 20.5 + dice.roll(), 0.4 + mood);
    }
  }
  log(t('Run', 'الركض'), _run, 0, 6.5, 0.8);
  log(t('Study', 'الدراسة'), _study, 0, 9.1, 2.7);
  log(t('Reading', 'القراءة'), _read, 0, 12.6, 0.7);
  log(t('Study', 'الدراسة'), _study, 0, 14, 1.9);
  spans.add(
    TimelineSpan(id: 'running', title: t('Work', 'العمل'), color: _work, start: at(0, 17, 25)),
  );

  final points = <TimelinePoint>[
    // Slipped.
    TimelinePoint(
      id: 'physics',
      title: t('Physics report', 'تقرير الفيزياء'),
      kind: TimelinePointKind.task,
      color: _study,
      start: at(-1, 16),
      originalStart: at(-4, 16),
      postponements: 3,
      deadline: at(2, 12),
    ),
    TimelinePoint(
      id: 'dentist-call',
      title: t('Call the dentist', 'الاتصال بطبيب الأسنان'),
      kind: TimelinePointKind.task,
      color: _health,
      start: at(0, 11),
      originalStart: at(-1, 11),
      postponements: 1,
    ),
    TimelinePoint(
      id: 'tax',
      title: t('Tax papers', 'أوراق الضرائب'),
      kind: TimelinePointKind.task,
      color: _read,
      start: at(-9, 10),
      originalStart: at(-26, 10),
      postponements: 2,
      deadline: at(17, 17),
    ),
    // Moved to a new date.
    TimelinePoint(
      id: 'slides',
      title: t('Seminar slides', 'عرض الندوة'),
      kind: TimelinePointKind.task,
      color: _work,
      start: at(1, 15),
      originalStart: at(-2, 9),
      postponements: 2,
      deadline: at(3, 9),
    ),
    TimelinePoint(
      id: 'bike',
      title: t('Fix the bike', 'إصلاح الدراجة'),
      kind: TimelinePointKind.task,
      color: _run,
      start: at(9, 10),
      originalStart: at(-12, 10),
      postponements: 1,
    ),
    TimelinePoint(
      id: 'essay',
      title: t('Essay draft', 'مسودة المقال'),
      kind: TimelinePointKind.task,
      color: _study,
      start: at(0, 14, 30),
      originalStart: at(-7, 14, 30),
      postponements: 1,
      completedAt: at(-3, 13),
    ),
    // Today and the days around it.
    TimelinePoint(
      id: 'breakfast',
      title: t('Breakfast with Lina', 'فطور مع لينا'),
      kind: TimelinePointKind.appointment,
      color: _home,
      start: at(0, 8),
      end: at(0, 8, 45),
    ),
    TimelinePoint(
      id: 'groceries',
      title: t('Groceries', 'البقالة'),
      kind: TimelinePointKind.task,
      color: _home,
      start: at(0, 12),
      completedAt: at(0, 13, 35),
    ),
    TimelinePoint(
      id: 'dinner',
      title: t('Dinner with Sami', 'عشاء مع سامي'),
      kind: TimelinePointKind.appointment,
      color: _home,
      start: at(0, 20),
      end: at(0, 21, 30),
    ),
    TimelinePoint(
      id: 'plan',
      title: t('Plan tomorrow', 'خطة الغد'),
      kind: TimelinePointKind.task,
      start: at(0, 22),
    ),
    TimelinePoint(
      id: 'lecture',
      title: t('Optics lecture', 'محاضرة البصريات'),
      kind: TimelinePointKind.appointment,
      color: _study,
      start: at(1, 9),
      end: at(1, 11),
    ),
    TimelinePoint(
      id: 'gym',
      title: t('Gym', 'النادي'),
      kind: TimelinePointKind.task,
      color: _run,
      start: at(1, 18),
      end: at(1, 19),
    ),
    TimelinePoint(
      id: 'dentist',
      title: t('Dentist', 'طبيب الأسنان'),
      kind: TimelinePointKind.appointment,
      color: _health,
      start: at(3, 10),
      end: at(3, 11),
    ),
    TimelinePoint(
      id: 'new-year',
      title: t('New Year dinner', 'عشاء رأس السنة'),
      kind: TimelinePointKind.appointment,
      color: _home,
      start: at(3, 20),
      end: at(3, 23, 30),
    ),
    TimelinePoint(
      id: 'laundry',
      title: t('Laundry', 'الغسيل'),
      kind: TimelinePointKind.task,
      start: at(-1, 12),
      completedAt: at(-1, 12, 40),
    ),
    TimelinePoint(
      id: 'market',
      title: t('Farmers market', 'سوق المزارعين'),
      kind: TimelinePointKind.appointment,
      color: _home,
      start: at(-2, 10),
      end: at(-2, 12),
    ),
    TimelinePoint(
      id: 'backup',
      title: t('Back up photos', 'نسخ الصور احتياطياً'),
      kind: TimelinePointKind.task,
      start: at(5, 12),
      allDay: true,
    ),
    TimelinePoint(
      id: 'exam',
      title: t('Physics exam', 'امتحان الفيزياء'),
      kind: TimelinePointKind.appointment,
      color: _study,
      start: at(12, 9),
      end: at(12, 12),
    ),
    TimelinePoint(
      id: 'trip',
      title: t('Trip to the coast', 'رحلة إلى الساحل'),
      kind: TimelinePointKind.appointment,
      color: _run,
      start: at(24, 8),
      end: at(27, 20),
    ),
  ];
  for (var i = 0; i < 90; i++) {
    final day = -380 + (i * 4.15).floor();
    if (day > -5) break;
    points.add(
      TimelinePoint(
        id: 'old-$i',
        title: t('Errand ${i + 1}', 'مهمة ${i + 1}'),
        kind: i.isEven ? TimelinePointKind.task : TimelinePointKind.appointment,
        color: [_study, _home, _work, null][i % 4],
        start: at(day, 10 + i % 8),
        end: i.isEven ? null : at(day, 11 + i % 8),
        completedAt: i.isEven ? at(day, 10 + i % 8) : null,
      ),
    );
  }
  for (var i = 0; i < 16; i++) {
    points.add(
      TimelinePoint(
        id: 'far-$i',
        title: t('Checkup ${i + 1}', 'فحص ${i + 1}'),
        kind: i % 3 == 0 ? TimelinePointKind.task : TimelinePointKind.appointment,
        color: [_health, _work, null][i % 3],
        start: at(15 + i * 11, 9 + i % 6),
        end: i % 3 == 0 ? null : at(15 + i * 11, 10 + i % 6),
      ),
    );
  }
  return TimelineData(spans: spans, points: points);
}
