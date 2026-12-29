// The app with a year of made-up life in memory, open for looking at the
// Timeline tab. Never part of the app: build it on purpose with
//
//   flutter build web --release -t test/features/timeline/preview_app.dart \
//     --output /tmp/disciline-web-timeline
//
// Query parameters: lang=en|ar, empty=1, timer=1 for a running timer, shell=0
// for the screen without the bars.

import 'dart:math' as math;

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/timeline/timeline_screen.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:disciline/ui/glass/liquid/liquid_lens.dart';
import 'package:flutter/widgets.dart';

class _PreviewClock implements Clock {
  final Stopwatch _watch = Stopwatch()..start();
  DateTime base = DateTime(2026, 12, 28, 16, 10);

  @override
  DateTime now() => base.add(_watch.elapsed);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final arabic = query['lang'] == 'ar';
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: arabic ? 'ar' : 'en'),
  );
  final clock = _PreviewClock();
  final glassQuality = GlassQualityController(settings: settings);
  final services = AppServices(
    clock: clock,
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: glassQuality,
    repositories: await SembastRepositories.inMemory(),
  );
  await glassQuality.start();
  await LiquidLens.load();
  if (query['empty'] == null) {
    await _seed(services, clock, arabic: arabic, timer: query['timer'] != null);
  }
  runApp(
    DiscilineApp(
      services: services,
      home: query['shell'] == '0' ? const TimelineScreen() : const AppShell(),
    ),
  );
}

Future<void> _seed(
  AppServices services,
  _PreviewClock clock, {
  required bool arabic,
  required bool timer,
}) async {
  String t(String en, String ar) => arabic ? ar : en;
  int color(int i) => AppColors.trackerPalette[i].toARGB32();
  final now = clock.base;
  final today = services.today;
  final dice = math.Random(4);

  Future<Tracker> tracker(String name, int tint, FieldDefinition field, String icon) {
    final draft = services.trackerService.draft(color: color(tint));
    return services.trackerService.save(
      draft.copyWith(
        name: name,
        icon: icon,
        fields: <FieldDefinition>[field],
        primaryFieldId: field.id,
      ),
    );
  }

  const range = FieldDefinition.timeRange(id: 'f', name: 'v');
  final study = await tracker(t('Study', 'الدراسة'), 0, range, 'book');
  final run = await tracker(t('Run', 'الجري'), 1, range, 'run');
  final water = await tracker(
    t('Water', 'الماء'),
    3,
    FieldDefinition.number(id: 'f', name: 'v', unit: t('cups', 'أكواب')),
    'water',
  );

  final entries = <Entry>[];
  void log(Tracker tracker, int day, double hour, FieldValue Function(DateTime at) value) {
    final at = DateTime(2026, 12, 28 + day, 0, (hour * 60).round());
    entries.add(
      Entry(
        id: 'e${entries.length}',
        trackerId: tracker.id,
        day: today.addDays(day),
        loggedAt: at,
        createdAt: at,
        updatedAt: at,
        values: <String, FieldValue>{'f': value(at)},
      ),
    );
  }

  FieldValue Function(DateTime) lasting(double hours) =>
      (at) => TimeRangeValue(
        start: at,
        end: at.add(Duration(minutes: (hours * 60).round())),
      );
  for (var day = -360; day < 0; day++) {
    if (dice.nextDouble() < 0.8) {
      log(study, day, 9 + dice.nextDouble(), lasting(1 + dice.nextDouble() * 3));
    }
    if (dice.nextDouble() < 0.4) log(run, day, 18, lasting(0.5 + dice.nextDouble() * 0.6));
    if (dice.nextDouble() < 0.5) log(study, day, 14.5, lasting(0.7 + dice.nextDouble()));
  }
  log(run, 0, 6.5, lasting(0.75));
  log(study, 0, 8.6, lasting(2.4));
  log(study, 0, 13.4, lasting(1.2));
  log(water, 0, 12.2, (_) => const NumberValue(3));
  await services.repositories.entries.saveAll(entries);

  final lists = services.tasks.lists;
  final uni = await lists.create(name: t('University', 'الجامعة'), color: color(5));
  final home = await lists.create(name: t('Home', 'المنزل'), color: color(4));
  final tasks = services.tasks.tasks;
  Future<Task> add(String title, Task Function(Task task) fill) =>
      tasks.save(fill(tasks.draft(title: title)));
  TaskDate on(int days, [double? hour]) =>
      TaskDate(today.addDays(days), minutes: hour == null ? null : (hour * 60).round());

  clock.base = now.subtract(const Duration(days: 3));
  final slides = await add(
    t('Seminar slides', 'عرض الندوة'),
    (task) => task.copyWith(listId: uni.id, workDate: on(-3, 9), deadline: on(2, 12)),
  );
  await tasks.reschedule(slides.id, on(-1, 11));
  final landlord = await add(
    t('Call the landlord', 'الاتصال بصاحب البيت'),
    (task) => task.copyWith(listId: home.id, workDate: on(-3)),
  );
  clock.base = now.subtract(const Duration(days: 1));
  await tasks.reschedule(slides.id, on(1, 15));
  await tasks.reschedule(landlord.id, on(-1));
  clock.base = now.subtract(const Duration(hours: 6));
  final report = await add(
    t('Send the report', 'إرسال التقرير'),
    (task) => task.copyWith(listId: uni.id, workDate: on(0, 12)),
  );
  clock.base = now.subtract(const Duration(hours: 4, minutes: 40));
  await tasks.complete(<String>[report.id]);
  final review = await add(
    t('Physics review', 'مراجعة الفيزياء'),
    (task) => task.copyWith(
      listId: uni.id,
      workDate: on(0, 20),
      deadline: on(1, 10),
      estimate: const Duration(minutes: 90),
    ),
  );
  await add(
    t('Water the plants', 'سقاية النباتات'),
    (task) => task.copyWith(listId: home.id, workDate: on(1)),
  );
  await add(
    t('Renew the passport', 'تجديد جواز السفر'),
    (task) => task.copyWith(deadline: on(5, 14)),
  );

  Future<void> meet(
    String title,
    int days,
    double hour,
    int minutes,
    int tint, {
    Recurrence? rule,
  }) => services.appointments.create(
    AppointmentDetails(
      title: title,
      place: days == 0 ? t('Hall B', 'القاعة ب') : '',
      time: TimedSpan.lasting(WallDateTime(today.addDays(days), (hour * 60).round()), minutes),
      color: color(tint),
    ),
    recurrence: rule,
  );
  await meet(
    t('Chemistry lecture', 'محاضرة الكيمياء'),
    0,
    17.5,
    90,
    6,
    rule: const Recurrence(
      unit: RecurrenceUnit.week,
      weekdays: <int>{DateTime.monday, DateTime.wednesday},
    ),
  );
  await meet(t('Dentist', 'طبيب الأسنان'), 2, 10, 45, 2);
  await meet(t('Breakfast with Lina', 'فطور مع لينا'), 0, 7.4, 50, 2);
  if (timer) {
    clock.base = now.subtract(const Duration(minutes: 34));
    await services.tasks.timers.start(review.id);
  }
  clock.base = now;
}
