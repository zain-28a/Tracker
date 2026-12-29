// The analytics screens over a realistic in-memory data set, for looking at
// them in a browser. Never part of the app: build it on purpose with
//
//   flutter build web -t test/features/analytics/preview_app.dart \
//     --output /tmp/disciline-web-analytics
//
// Query parameters: lang=en|ar, screen=home|detail, tracker=<id>, shell=1.

import 'dart:math' as math;

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/analytics/tracker_detail_screen.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final arabic = query['lang'] == 'ar';
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: arabic ? 'ar' : 'en'),
  );
  final services = AppServices(
    clock: FixedClock(DateTime(2026, 12, 24, 19)),
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: GlassQualityController(settings: settings),
    repositories: await SembastRepositories.inMemory(),
  );
  if (query['empty'] == null) await seedPreview(services, arabic: arabic);
  runApp(
    DiscilineApp(
      services: services,
      home: query['screen'] == 'detail'
          ? TrackerDetailScreen(trackerId: query['tracker'] ?? 'study')
          : null,
    ),
  );
}

/// Four months of a plausible life, the same on every run.
Future<void> seedPreview(AppServices services, {required bool arabic}) async {
  final random = math.Random(7);
  final stamp = DateTime(2026, 9, 1, 12);
  final start = LogicalDate(2026, 9, 1);
  final today = services.today;
  String t(String en, String ar) => arabic ? ar : en;

  Category category(String id, String name, int order) =>
      Category(id: id, name: name, sortOrder: order, createdAt: stamp, updatedAt: stamp);
  await services.repositories.categories.saveAll(<Category>[
    category('learn', t('Learning', 'التعلّم'), 0),
    category('health', t('Health', 'الصحة'), 1),
  ]);

  Tracker tracker(
    String id,
    String name,
    int color,
    FieldDefinition field, {
    String? categoryId,
    Goal goal = const Goal.none(),
    Schedule? schedule,
    EntryMode mode = EntryMode.once,
    List<FieldDefinition> more = const <FieldDefinition>[],
    int order = 0,
  }) => Tracker(
    id: id,
    name: name,
    icon: 'book',
    color: color,
    categoryId: categoryId,
    fields: <FieldDefinition>[field, ...more],
    primaryFieldId: field.id,
    entryMode: mode,
    goal: goal,
    schedule: schedule,
    sortOrder: order,
    history: <ConfigRevision>[
      ConfigRevision(
        effectiveFrom: start,
        config: ScoringConfig(
          primaryFieldId: field.id,
          primaryFieldType: field.type,
          unit: field.unit,
          goal: goal,
          schedule: schedule,
        ),
      ),
    ],
    createdAt: stamp,
    updatedAt: stamp,
  );

  final trackers = <Tracker>[
    tracker(
      'study',
      t('Study', 'الدراسة'),
      0xFF7FA2FF,
      FieldDefinition.duration(id: 'f', name: t('Time', 'المدة')),
      categoryId: 'learn',
      goal: const Goal.atLeast(3 * 3600),
      mode: EntryMode.many,
      more: <FieldDefinition>[FieldDefinition.text(id: 'n', name: t('Subject', 'المادة'))],
    ),
    tracker(
      'reading',
      t('Reading', 'القراءة'),
      0xFFE3B25A,
      FieldDefinition.number(id: 'f', name: t('Pages', 'الصفحات'), unit: t('pages', 'صفحة')),
      categoryId: 'learn',
      goal: const Goal.atLeast(20),
      order: 1,
    ),
    tracker(
      'sleep',
      t('Sleep', 'النوم'),
      0xFFA88BFF,
      FieldDefinition.timeRange(id: 'f', name: t('Sleep', 'النوم')),
      categoryId: 'health',
      goal: const Goal.between(7 * 3600, 9 * 3600),
      more: <FieldDefinition>[FieldDefinition.rating(id: 'r', name: t('Quality', 'الجودة'))],
      order: 2,
    ),
    tracker(
      'run',
      t('Running', 'الركض'),
      0xFF62D2A2,
      FieldDefinition.yesNo(id: 'f', name: t('Ran', 'ركضت')),
      categoryId: 'health',
      schedule: const Schedule.timesPerWeek(3),
      order: 3,
    ),
    tracker(
      'phone',
      t('Phone', 'الهاتف'),
      0xFF5CC8D9,
      FieldDefinition.duration(id: 'f', name: t('Time', 'المدة')),
      goal: const Goal.atMost(2 * 3600),
      order: 4,
    ),
    tracker(
      'mood',
      t('Mood', 'المزاج'),
      0xFFF08FA8,
      FieldDefinition.singleSelect(
        id: 'f',
        name: t('Mood', 'المزاج'),
        options: <SelectOption>[
          SelectOption(id: 'a', label: t('Calm', 'هادئ')),
          SelectOption(id: 'b', label: t('Tired', 'متعب')),
          SelectOption(id: 'c', label: t('Cheerful', 'مبتهج')),
        ],
      ),
      order: 5,
    ),
    tracker(
      'focus',
      t('Focus', 'التركيز'),
      0xFFFF9F6B,
      const FieldDefinition.rating(id: 'f', name: 'Focus'),
      order: 6,
    ),
    tracker(
      'wake',
      t('Wake-up', 'الاستيقاظ'),
      0xFFB9E05A,
      FieldDefinition.timeOfDay(id: 'f', name: t('Time', 'الوقت')),
      goal: const Goal.between(6 * 60, 7 * 60 + 30),
      order: 7,
    ),
  ];
  await services.repositories.trackers.saveAll(trackers);
  final byId = <String, Tracker>{for (final tracker in trackers) tracker.id: tracker};

  final entries = <Entry>[];
  void log(String id, LogicalDate day, Map<String, FieldValue> values, {int hour = 18}) {
    final at = DateTime(day.year, day.month, day.day, hour, random.nextInt(60));
    entries.add(
      Entry(
        id: 'e${entries.length}',
        trackerId: id,
        day: day,
        loggedAt: at,
        values: values,
        snapshot: byId[id]!.currentConfig(dayStartHour: 5),
        createdAt: at,
        updatedAt: at,
      ),
    );
  }

  final subjects = arabic
      ? <String>['فيزياء', 'رياضيات', 'كيمياء']
      : <String>['Physics', 'Maths', 'Chemistry'];
  var n = 0;
  for (var day = start; !day.isAfter(today); day = day.next) {
    final drift = n++ / 115; // Things slowly get better.
    bool chance(double p) => random.nextDouble() < p;
    int around(int centre, int spread) => centre + random.nextInt(spread * 2 + 1) - spread;
    if (chance(0.7 + 0.25 * drift)) {
      for (var i = 0; i < 1 + random.nextInt(2); i++) {
        log('study', day, <String, FieldValue>{
          'f': DurationValue(Duration(minutes: around(80 + (50 * drift).round(), 40))),
          'n': TextValue(subjects[random.nextInt(3)]),
        }, hour: 10 + i * 5);
      }
    }
    if (chance(0.75)) {
      log('reading', day, <String, FieldValue>{
        'f': NumberValue(around(17 + (6 * drift).round(), 9).toDouble()),
      });
    }
    if (chance(0.94)) {
      final from = DateTime(day.year, day.month, day.day, 23, around(20, 50));
      log('sleep', day, <String, FieldValue>{
        'f': TimeRangeValue(
          start: from,
          end: from.add(Duration(minutes: around(445, 70))),
        ),
        'r': RatingValue(2 + random.nextInt(4)),
      }, hour: 23);
    }
    if (chance(0.45)) log('run', day, const <String, FieldValue>{'f': YesNoValue(true)}, hour: 17);
    if (chance(0.9)) {
      log('phone', day, <String, FieldValue>{
        'f': DurationValue(Duration(minutes: around(115, 45))),
      });
    }
    if (chance(0.6)) {
      log('mood', day, <String, FieldValue>{
        'f': SingleSelectValue(<String>['a', 'b', 'c'][random.nextInt(3)]),
      });
    }
    if (chance(0.7)) {
      log('focus', day, <String, FieldValue>{'f': RatingValue(2 + random.nextInt(4))});
    }
    if (chance(0.9)) {
      log('wake', day, <String, FieldValue>{'f': TimeOfDayValue(around(425, 45))}, hour: 7);
    }
  }
  await services.repositories.entries.saveAll(entries);
}
