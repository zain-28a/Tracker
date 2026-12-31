// The real app over one made-up day, for the pictures of the presentation. Never
// part of the app: `presentation/capture/capture.sh` builds and photographs it.
//
// Query parameters: lang=en|ar, at=<minutes after midnight of 28 December 2026>
// (above 1440 for the small hours that still belong to it).

import 'dart:math' as math;

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/data/notes/note_image_store.dart';
import 'package:disciline/data/notes/picture_store.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:disciline/ui/glass/liquid/liquid_lens.dart';
import 'package:disciline/features/insights/logic/insights_controller.dart';
import 'package:disciline/features/insights/records_screen.dart';
import 'package:disciline/features/insights/relations_screen.dart';
import 'package:disciline/features/insights/rhythm_screen.dart';
import 'package:disciline/features/insights/trend_screen.dart';
import 'package:disciline/features/reports/week_review_screen.dart';
import 'package:flutter/widgets.dart';

import '../../test/features/notes/preview_app.dart' show seedNotes;
import '../../test/support/preview_clock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final arabic = query['lang'] == 'ar';
  final minutes = int.parse(query['at'] ?? '960');
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: arabic ? 'ar' : 'en'),
  );
  final clock = PreviewClock()..base = DateTime(2026, 12, 28, 0, minutes);
  final glassQuality = GlassQualityController(settings: settings);
  final services = AppServices(
    clock: clock,
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: glassQuality,
    repositories: await SembastRepositories.inMemory(),
    notePictures: PictureStore.platform(),
    noteImages: NoteImageStore.platform(),
  );
  await glassQuality.start();
  await LiquidLens.load();
  await _seed(services, clock, arabic: arabic, minutes: minutes, tasks: query['tasks'] != null);
  if (query['notes'] != null) await seedNotes(services, clock, arabic: arabic, heavy: false);
  final insights = InsightsController(services);
  runApp(
    DiscilineApp(
      services: services,
      home: switch (query['screen']) {
        'records' => RecordsScreen(controller: insights),
        'relations' => RelationsScreen(controller: insights),
        'rhythm' => RhythmScreen(controller: insights),
        'trend' => TrendScreen(controller: insights),
        'review' => WeekReviewScreen(week: LogicalDate(2026, 12, 20), startsAt: ReviewStep.report),
        _ => null,
      },
    ),
  );
}

Future<void> _seed(
  AppServices app,
  PreviewClock clock, {
  required bool arabic,
  required int minutes,
  required bool tasks,
}) async {
  String t(String en, String ar) => arabic ? ar : en;
  int color(int i) => AppColors.trackerPalette[i].toARGB32();
  final now = clock.base;
  final today = LogicalDate(2026, 12, 28);
  final start = today.addDays(-90);
  final stamp = DateTime(start.year, start.month, start.day, 6);
  final dice = math.Random(4);

  Tracker tracker(
    String id,
    int order,
    String name,
    int tint,
    String icon,
    FieldDefinition field,
    Goal goal, {
    bool onTimeline = true,
  }) => Tracker(
    id: id,
    name: name,
    icon: icon,
    color: color(tint),
    fields: <FieldDefinition>[field],
    primaryFieldId: 'f',
    goal: goal,
    sortOrder: order,
    showOnTimeline: onTimeline,
    history: <ConfigRevision>[
      ConfigRevision(
        effectiveFrom: start,
        config: ScoringConfig(
          primaryFieldId: 'f',
          primaryFieldType: field.type,
          unit: field.unit,
          goal: goal,
        ),
      ),
    ],
    createdAt: stamp,
    updatedAt: stamp,
  );
  final time = FieldDefinition.timeRange(id: 'f', name: t('Time', 'الوقت'));
  final trackers = <String, Tracker>{
    for (final item in <Tracker>[
      tracker('study', 0, t('Study', 'الدراسة'), 0, 'book', time, const Goal.atLeast(3 * 3600)),
      tracker('run', 1, t('Run', 'الجري'), 1, 'run', time, const Goal.atLeast(1800)),
      tracker(
        'water',
        2,
        t('Water', 'الماء'),
        3,
        'water',
        FieldDefinition.number(id: 'f', name: t('Water', 'الماء'), unit: t('cups', 'أكواب')),
        const Goal.atLeast(8),
      ),
      tracker(
        'phone',
        3,
        t('Phone', 'الهاتف'),
        4,
        'phone',
        FieldDefinition.duration(id: 'f', name: t('Time', 'المدة')),
        const Goal.atMost(2 * 3600),
      ),
      tracker(
        'sleep',
        4,
        t('Sleep', 'النوم'),
        5,
        'moon',
        time,
        const Goal.between(7 * 3600, 9 * 3600),
        onTimeline: false,
      ),
    ])
      item.id: item,
  };
  await app.repositories.trackers.saveAll(trackers.values.toList());

  final entries = <Entry>[];
  void log(
    String id,
    LogicalDate day,
    double hour,
    FieldValue Function(DateTime at) value, {
    double lasts = 0,
  }) {
    final at = DateTime(day.year, day.month, day.day, 0, (hour * 60).round());
    final done = at.add(Duration(minutes: (lasts * 60).round()));
    if (done.isAfter(now)) return;
    entries.add(
      Entry(
        id: 'e${entries.length}',
        trackerId: id,
        day: day,
        loggedAt: done,
        createdAt: done,
        updatedAt: done,
        snapshot: trackers[id]!.currentConfig(dayStartHour: 5),
        values: <String, FieldValue>{'f': value(at)},
      ),
    );
  }

  void range(String id, LogicalDate day, double hour, double hours) => log(
    id,
    day,
    hour,
    (at) => TimeRangeValue(
      start: at,
      end: at.add(Duration(minutes: (hours * 60).round())),
    ),
    lasts: hours,
  );
  for (var day = start; day.isBefore(today); day = day.next) {
    range('study', day, 8.5 + dice.nextDouble(), 1.6 + dice.nextDouble());
    if (dice.nextDouble() < 0.8) range('study', day, 14.5, 0.7 + dice.nextDouble() * 0.8);
    if (dice.nextDouble() < 0.8) range('run', day, 6.5, 0.4 + dice.nextDouble() * 0.5);
    log('water', day, 21, (_) => NumberValue(5.0 + dice.nextInt(4)));
    log('phone', day, 22, (_) => DurationValue(Duration(minutes: 85 + dice.nextInt(60))));
    range('sleep', day, 22.6 + dice.nextDouble(), 6.4 + dice.nextDouble() * 1.6);
  }
  range('run', today, 6.5, 0.75);
  range('study', today, 8.6, 2.4);
  range('study', today, 13.4, 1.2);
  for (final hour in <double>[7.5, 9.7, 12.2, 14, 16, 18.6, 20.5]) {
    log('water', today, hour, (_) => const NumberValue(1));
  }
  log('phone', today, 12.4, (_) => const DurationValue(Duration(minutes: 42)));
  log('phone', today, 21.4, (_) => const DurationValue(Duration(minutes: 51)));
  range('sleep', today, 23.2, 1);
  await app.repositories.entries.saveAll(entries);

  final lists = app.tasks.lists;
  final service = app.tasks.tasks;
  TaskDate on(int days, [double? hour]) =>
      TaskDate(today.addDays(days), minutes: hour == null ? null : (hour * 60).round());
  Future<Task> add(String title, Task Function(Task task) fill) =>
      service.save(fill(service.draft(title: title)));

  clock.base = DateTime(2026, 12, 25, 16);
  final uni = await lists.create(name: t('University', 'الجامعة'), color: color(5));
  final home = await lists.create(name: t('Home', 'المنزل'), color: color(4));
  final slides = await add(
    t('Seminar slides', 'عرض الندوة'),
    (task) => task.copyWith(listId: uni.id, workDate: on(-3, 9), deadline: on(2, 12)),
  );
  await service.reschedule(slides.id, on(-1, 11));
  final landlord = await add(
    t('Call the landlord', 'الاتصال بصاحب البيت'),
    (task) => task.copyWith(listId: home.id, workDate: on(-3)),
  );
  clock.base = DateTime(2026, 12, 27, 16);
  await service.reschedule(slides.id, on(1, 15));
  await service.reschedule(landlord.id, on(-1));
  final report = await add(
    t('Send the report', 'إرسال التقرير'),
    (task) => task.copyWith(listId: uni.id, workDate: on(0, 12)),
  );
  final review = await add(
    t('Physics review', 'مراجعة الفيزياء'),
    (task) => task.copyWith(
      listId: uni.id,
      workDate: on(0, 19),
      deadline: on(1, 10),
      estimate: const Duration(minutes: 90),
      priority: TaskPriority.high,
    ),
  );
  await add(
    t('Water the plants', 'سقاية النباتات'),
    (task) => task.copyWith(listId: home.id, workDate: on(1)),
  );
  // More of what a task can hold, for the pictures of the tasks.
  if (tasks) {
    await service.save(
      review.copyWith(
        tags: <String>[t('exam', 'امتحان')],
        trackerId: 'study',
        subtasks: <Subtask>[
          service.newSubtask(t('Chapter 3', 'الفصل الثالث')).copyWith(isDone: true),
          service.newSubtask(t('Chapter 4', 'الفصل الرابع')),
          service.newSubtask(t('Old exam questions', 'أسئلة قديمة')),
        ],
      ),
    );
    await add(
      t('Renew the passport', 'تجديد جواز السفر'),
      (task) => task.copyWith(listId: home.id, deadline: on(12), priority: TaskPriority.medium),
    );
    await add(
      t('Weekly shopping', 'تسوّق الأسبوع'),
      (task) => task.copyWith(
        listId: home.id,
        workDate: on(2),
        recurrence: const Recurrence(unit: RecurrenceUnit.week),
      ),
    );
  }
  Future<void> meet(String title, int days, double hour, int length, int tint, String place) =>
      app.appointments.create(
        AppointmentDetails(
          title: title,
          place: place,
          time: TimedSpan.lasting(WallDateTime(today.addDays(days), (hour * 60).round()), length),
          color: color(tint),
        ),
      );
  await meet(t('Breakfast with Lina', 'فطور مع لينا'), 0, 7.4, 50, 2, '');
  await meet(t('Chemistry lecture', 'محاضرة الكيمياء'), 0, 17, 90, 6, t('Hall B', 'القاعة ب'));
  await meet(t('Dentist', 'طبيب الأسنان'), 2, 10, 45, 2, '');

  final midnight = DateTime(2026, 12, 28);
  if (minutes > 11.4 * 60) {
    clock.base = midnight.add(const Duration(hours: 11, minutes: 24));
    await service.complete(<String>[report.id]);
  }
  // Two timers at once in the morning, one for the task in the evening.
  if (minutes > 8.6 * 60 && minutes < 11 * 60) {
    clock.base = midnight.add(const Duration(hours: 8, minutes: 36));
    await app.timerService.start('study');
    clock.base = now.subtract(const Duration(minutes: 12, seconds: 9));
    await app.tasks.timers.start(review.id);
  }
  if (minutes >= 22 * 60) {
    clock.base = midnight.add(const Duration(hours: 20, minutes: 40));
    await service.complete(<String>[review.id]);
  }
  clock.base = now;
}
