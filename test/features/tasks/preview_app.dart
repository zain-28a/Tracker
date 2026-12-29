// The whole app over realistic tasks, appointments and trackers in memory, for
// looking at it in a browser. Never part of the app: build it on purpose with
//
//   flutter build web --release -t test/features/tasks/preview_app.dart \
//     --output /tmp/disciline-web-tasks
//
// Query parameters: lang=en|ar, empty=1, timer=1 for a running task timer,
// timeline=1 for a stand-in Timeline tab, reminders=1 (or off, for a device that
// refuses) for the choice of reminders, which the web itself does not have.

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
import 'package:disciline/features/reminders/reminder_gateway.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/slots/timeline_slot.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:disciline/ui/glass/liquid/liquid_lens.dart';
import 'package:flutter/widgets.dart';

import '../../support/fake_reminders.dart';

/// A clock that starts on a chosen afternoon and really runs.
class _PreviewClock implements Clock {
  final Stopwatch _watch = Stopwatch()..start();
  DateTime base = DateTime(2026, 12, 28, 15, 20);

  @override
  DateTime now() => base.add(_watch.elapsed);
}

Widget _timeline(BuildContext context) => const SizedBox.expand();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: query['lang'] == 'ar' ? 'ar' : 'en'),
  );
  final clock = _PreviewClock();
  final glassQuality = GlassQualityController(settings: settings);
  final services = AppServices(
    clock: clock,
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: glassQuality,
    repositories: await SembastRepositories.inMemory(),
    reminders: switch (query['reminders']) {
      null => const NoReminders(),
      final answer => FakeReminders(grants: answer != 'off'),
    },
  );
  await glassQuality.start();
  await LiquidLens.load();
  if (query['empty'] == null) {
    await _seed(services, clock, arabic: query['lang'] == 'ar', timer: query['timer'] != null);
  }
  runApp(
    DiscilineApp(
      services: services,
      home: query['timeline'] == null
          ? const AppShell()
          : const AppShell(timeline: TimelineSlot(tab: _timeline)),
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

  // Two days ago, when what is left over was planned.
  clock.base = now.subtract(const Duration(days: 2));
  final study = await services.trackerService.save(
    services.trackerService
        .draft(color: color(0))
        .copyWith(
          name: t('Study', 'الدراسة'),
          icon: 'book',
          fields: const <FieldDefinition>[FieldDefinition.timeRange(id: 'f', name: 'v')],
          primaryFieldId: 'f',
          goal: const Goal.atLeast(3 * 3600),
        ),
  );
  await services.trackerService.save(
    services.trackerService
        .draft(color: color(3))
        .copyWith(
          name: t('Water', 'الماء'),
          icon: 'water',
          fields: <FieldDefinition>[
            FieldDefinition.number(id: 'f', name: 'v', unit: t('cups', 'أكواب')),
          ],
          primaryFieldId: 'f',
          goal: const Goal.atLeast(8),
        ),
  );
  await services.entryService.log(
    trackerId: study.id,
    values: <String, FieldValue>{
      'f': TimeRangeValue(start: DateTime(2026, 12, 26, 9), end: DateTime(2026, 12, 26, 11, 10)),
    },
  );
  final lists = services.tasks.lists;
  final uni = await lists.create(name: t('University', 'الجامعة'), color: color(0));
  final home = await lists.create(name: t('Home', 'المنزل'), color: color(4));
  final work = await lists.create(name: t('Work', 'العمل'), color: color(2));

  final tasks = services.tasks.tasks;
  Future<Task> add(String title, Task Function(Task task) fill) =>
      tasks.save(fill(tasks.draft(title: title)));
  TaskDate on(int days, [int? hour]) =>
      TaskDate(today.addDays(days), minutes: hour == null ? null : hour * 60);

  await add(
    t('Return the library books', 'إعادة كتب المكتبة'),
    (task) => task.copyWith(listId: uni.id, workDate: on(-1)),
  );
  final slipped = await add(
    t('Call the landlord', 'الاتصال بصاحب البيت'),
    (task) => task.copyWith(listId: home.id, workDate: on(-2)),
  );
  clock.base = now.subtract(const Duration(days: 1));
  await tasks.planFor(<String>[slipped.id], today.previous);
  clock.base = now.subtract(const Duration(hours: 5));

  final review = await add(
    t('Physics review', 'مراجعة الفيزياء'),
    (task) => task.copyWith(
      listId: uni.id,
      workDate: on(0, 17),
      deadline: on(3),
      estimate: const Duration(minutes: 90),
      priority: TaskPriority.high,
      trackerId: study.id,
      tags: <String>[t('exam', 'امتحان')],
      subtasks: <Subtask>[
        tasks.newSubtask(t('Chapter 3', 'الفصل الثالث')).copyWith(isDone: true),
        tasks.newSubtask(t('Chapter 4', 'الفصل الرابع')),
        tasks.newSubtask(t('Old exam questions', 'أسئلة الامتحانات السابقة')),
      ],
    ),
  );
  final report = await add(
    t('Send the monthly report', 'إرسال التقرير الشهري'),
    (task) => task.copyWith(
      listId: work.id,
      workDate: on(0),
      deadline: on(0),
      priority: TaskPriority.medium,
    ),
  );
  await tasks.complete(<String>[report.id]);
  await add(
    t('Water the plants', 'سقاية النباتات'),
    (task) => task.copyWith(
      listId: home.id,
      workDate: on(0),
      recurrence: const Recurrence(unit: RecurrenceUnit.day, interval: 3),
    ),
  );
  await add(
    t('Prepare the presentation slides', 'تجهيز شرائح العرض'),
    (task) => task.copyWith(
      listId: work.id,
      workDate: on(1, 10),
      estimate: const Duration(hours: 2),
      priority: TaskPriority.medium,
    ),
  );
  await add(
    t('Buy a birthday present', 'شراء هدية عيد ميلاد'),
    (task) => task.copyWith(listId: home.id, workDate: on(4)),
  );
  await add(
    t('Renew the passport', 'تجديد جواز السفر'),
    (task) => task.copyWith(deadline: on(20), priority: TaskPriority.low),
  );
  final gone = await add(t('Old idea', 'فكرة قديمة'), (task) => task);
  await tasks.delete(<String>[gone.id]);

  Future<void> meet(
    String title,
    int hour,
    int minutes,
    int tint, {
    String place = '',
    Recurrence? rule,
  }) => services.appointments.create(
    AppointmentDetails(
      title: title,
      place: place,
      time: TimedSpan.lasting(WallDateTime.at(today, hour), minutes),
      color: color(tint),
    ),
    recurrence: rule,
  );
  await meet(t('Dentist', 'طبيب الأسنان'), 11, 45, 6);
  await meet(
    t('Chemistry lecture', 'محاضرة الكيمياء'),
    15,
    90,
    5,
    place: t('Hall B', 'القاعة ب'),
    rule: const Recurrence(
      unit: RecurrenceUnit.week,
      weekdays: <int>{DateTime.monday, DateTime.wednesday},
    ),
  );
  if (timer) {
    clock.base = now.subtract(const Duration(minutes: 24));
    await services.tasks.timers.start(review.id);
  }
  clock.base = now;
}
