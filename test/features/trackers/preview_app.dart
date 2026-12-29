// The Trackers library over sample data in memory, for looking at it in a
// browser. Never part of the app: build it on purpose with
//
//   flutter build web -t test/features/trackers/preview_app.dart \
//     --output /tmp/disciline-web-trackers
//
// Query parameters: lang=en|ar, empty=1.

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:disciline/ui/glass/liquid/liquid_lens.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final arabic = query['lang'] == 'ar';
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: arabic ? 'ar' : 'en'),
  );
  final glassQuality = GlassQualityController(settings: settings);
  final services = AppServices(
    clock: const SystemClock(),
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: glassQuality,
    repositories: await SembastRepositories.inMemory(),
  );
  await glassQuality.start();
  await LiquidLens.load();
  if (query['empty'] == null) await _seed(services, arabic: arabic);
  runApp(DiscilineApp(services: services));
}

Future<void> _seed(AppServices services, {required bool arabic}) async {
  String t(String en, String ar) => arabic ? ar : en;
  final study = await services.categoryService.create(t('Study', 'الدراسة'));
  final health = await services.categoryService.create(t('Health', 'الصحة'));
  await services.categoryService.create(t('Home', 'المنزل'));

  Future<Tracker> add(
    String name,
    String icon,
    int color,
    FieldDefinition field, {
    Goal goal = const Goal.none(),
    Schedule? schedule,
    Category? category,
  }) => services.trackerService.save(
    services.trackerService
        .draft(color: color)
        .copyWith(
          name: name,
          icon: icon,
          fields: <FieldDefinition>[field],
          primaryFieldId: field.id,
          goal: goal,
          schedule: schedule,
          categoryId: category?.id,
        ),
  );

  await add(
    t('Physics', 'الفيزياء'),
    'science',
    0xFF7FA2FF,
    const FieldDefinition.timeRange(id: 'f', name: 'v'),
    goal: const Goal.atLeast(4 * 3600),
    schedule: Schedule.weekdays(const <int>{7, 1, 2, 3, 4}),
    category: study,
  );
  await add(
    t('Reading', 'القراءة'),
    'book',
    0xFFB79CFF,
    FieldDefinition.number(id: 'f', name: 'v', unit: t('pages', 'صفحة')),
    goal: const Goal.atLeast(20),
    category: study,
  );
  await add(
    t('Running', 'الركض'),
    'run',
    0xFF62D2A2,
    const FieldDefinition.duration(id: 'f', name: 'v'),
    goal: const Goal.atLeast(1800),
    schedule: const Schedule.timesPerWeek(3),
    category: health,
  );
  await add(
    t('Protein', 'البروتين'),
    'protein',
    0xFFF08FA8,
    FieldDefinition.number(id: 'f', name: 'v', unit: t('g', 'غ')),
    goal: const Goal.between(110, 140),
    category: health,
  );
  await add(
    t('Wake up', 'الاستيقاظ'),
    'wake',
    0xFFFF9E7A,
    const FieldDefinition.timeOfDay(id: 'f', name: 'v'),
    goal: const Goal.atMost(420),
    category: health,
  );
  await add(
    t('Phone', 'الهاتف'),
    'phone',
    0xFF5CC8D9,
    const FieldDefinition.duration(id: 'f', name: 'v'),
    goal: const Goal.atMost(7200),
  );
  await add(t('Mood', 'المزاج'), 'mood', 0xFFE3B25A, FieldDefinition.rating(id: 'f', name: 'v'));
  final archived = await add(
    t('Piano', 'البيانو'),
    'music',
    0xFF7FA2FF,
    const FieldDefinition.duration(id: 'f', name: 'v'),
    category: study,
  );
  await services.trackerService.archive(archived.id);
  final deleted = await add(
    t('Coffee', 'القهوة'),
    'coffee',
    0xFFFF9E7A,
    FieldDefinition.number(id: 'f', name: 'v', unit: t('cups', 'أكواب')),
  );
  await services.trackerService.delete(deleted.id);
}
