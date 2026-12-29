// The insights, reports and weekly review over a made-up autumn, for looking
// at them in a browser. Never part of the app: build it on purpose with
//
//   flutter build web -t test/features/reports/preview_app.dart --output <folder>
//
// Query parameters: lang=en|ar, screen=home|trend|rhythm|records|relations|
// compare|tasks|report|month|archive|review, step=0..5. Without a screen it is
// the app itself, on a Sunday, with the review on offer.

import 'dart:math' as math;

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/insights/compare_screen.dart';
import 'package:disciline/features/insights/logic/insights_controller.dart';
import 'package:disciline/features/insights/records_screen.dart';
import 'package:disciline/features/insights/relations_screen.dart';
import 'package:disciline/features/insights/rhythm_screen.dart';
import 'package:disciline/features/insights/task_insights_screen.dart';
import 'package:disciline/features/insights/trend_screen.dart';
import 'package:disciline/features/reports/report_screen.dart';
import 'package:disciline/features/reports/reports_archive_screen.dart';
import 'package:disciline/features/reports/week_review_screen.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:flutter/widgets.dart';

import '../analytics/preview_app.dart' show seedPreview;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final arabic = query['lang'] == 'ar';
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: arabic ? 'ar' : 'en'),
  );
  final services = AppServices(
    clock: FixedClock(DateTime(2026, 12, 27, 10)),
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: GlassQualityController(settings: settings),
    repositories: await SembastRepositories.inMemory(),
  );
  if (query['empty'] == null) {
    await seedPreview(services, arabic: arabic);
    await seedTasks(services, arabic: arabic);
  }
  final insights = InsightsController(services);
  final week = LogicalDate(2026, 12, 20);
  runApp(
    DiscilineApp(
      services: services,
      home: switch (query['screen']) {
        'trend' => TrendScreen(controller: insights),
        'rhythm' => RhythmScreen(controller: insights),
        'records' => RecordsScreen(controller: insights),
        'relations' => RelationsScreen(controller: insights),
        'compare' => CompareScreen(controller: insights),
        'tasks' => const TaskInsightsScreen(),
        'report' => ReportScreen(kind: ReportKind.week, first: week),
        'month' => ReportScreen(kind: ReportKind.month, first: LogicalDate(2026, 11, 1)),
        'archive' => const ReportsArchiveScreen(),
        'review' => WeekReviewScreen(
          week: week,
          startsAt: ReviewStep.values[int.parse(query['step'] ?? '0')],
        ),
        _ => null,
      },
    ),
  );
}

/// Tasks around the same months, some of them late.
Future<void> seedTasks(AppServices services, {required bool arabic}) async {
  final random = math.Random(11);
  final titles = arabic
      ? const <String>[
          'مراجعة الفصل الرابع', 'تسليم التقرير', 'الاتصال بالبنك', 'تنظيم المكتب', 'حجز موعد', //
          'كتابة المسودة', 'قراءة المقال', 'ترتيب الصور',
        ]
      : const <String>[
          'Review chapter four', 'Hand in the report', 'Call the bank', 'Tidy the desk', //
          'Book an appointment', 'Write the draft', 'Read the paper', 'Sort the photos',
        ];
  final tasks = <Task>[];
  final sessions = <TaskSession>[];
  var id = 0;
  for (var day = LogicalDate(2026, 10, 1); day.isBefore(LogicalDate(2027, 1, 3)); day = day.next) {
    for (var i = random.nextInt(3); i > 0; i--) {
      id++;
      final late = random.nextInt(4) == 0;
      final done = day.isBefore(LogicalDate(2026, 12, 27)) && (!late || random.nextBool());
      final doneOn = late ? day.next : day;
      final at = DateTime(doneOn.year, doneOn.month, doneOn.day, 17);
      final made = DateTime(day.year, day.month, day.day, 6);
      final timed = random.nextInt(3) == 0;
      tasks.add(
        Task(
          id: 'task$id',
          title: titles[id % titles.length],
          workDate: TaskDate(day),
          deadline: random.nextInt(6) == 0 ? TaskDate(day.addDays(1)) : null,
          estimate: timed ? const Duration(minutes: 60) : null,
          completion: done ? TaskCompletion(at: at, day: doneOn) : null,
          createdAt: made,
          updatedAt: made,
        ),
      );
      if (!timed || !done) continue;
      final length = Duration(minutes: 55 + random.nextInt(60));
      sessions.add(
        TaskSession(
          id: 'session$id',
          taskId: 'task$id',
          day: doneOn,
          startedAt: at.subtract(length),
          endedAt: at,
          elapsed: length,
          createdAt: at,
          updatedAt: at,
        ),
      );
    }
  }
  final stamp = DateTime(2026, 12, 20);
  for (final (i, title) in titles.take(3).indexed) {
    tasks.add(
      Task(
        id: 'loose$i',
        title: title,
        deadline: i == 0 ? TaskDate(LogicalDate(2026, 12, 30)) : null,
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );
  }
  await services.repositories.tasks.tasks.saveAll(tasks);
  await services.repositories.tasks.sessions.saveAll(sessions);
}
