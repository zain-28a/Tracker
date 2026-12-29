// The entry sheets over realistic in-memory data, for looking at them in a
// browser. Never part of the app: build it on purpose with
//
//   flutter build web --release -t test/features/entry/preview_app.dart \
//     --output /tmp/disciline-web-entry
//
// Query parameters: lang=en|ar, open=<tracker id>|add|timer|busy|replace, many=1 for
// more trackers than targets, empty=1 for none.

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/entry/add_sheet.dart';
import 'package:disciline/features/entry/entry_sheet.dart';
import 'package:disciline/features/entry/timer/timer_flow.dart';
import 'package:disciline/features/entry/timer/timer_sheet.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:flutter/widgets.dart';

/// A clock that starts on a chosen evening and really runs.
class _PreviewClock implements Clock {
  final Stopwatch _watch = Stopwatch()..start();
  DateTime base = DateTime(2026, 12, 28, 19);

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
  final services = AppServices(
    clock: clock,
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: GlassQualityController(settings: settings),
    repositories: await SembastRepositories.inMemory(),
  );
  if (query['empty'] == null) {
    await _seed(services, arabic: arabic, many: query['many'] != null);
  }
  final open = query['open'];
  if (open == 'timer' || open == 'busy') {
    clock.base = DateTime(2026, 12, 28, 17, 36);
    await services.timerService.start('study');
    clock.base = DateTime(2026, 12, 28, 19);
  }
  if (open == 'replace') {
    clock.base = DateTime(2026, 12, 28, 18, 20);
    await services.timerService.start('phone');
    clock.base = DateTime(2026, 12, 28, 19);
    await services.entryService.log(
      trackerId: 'phone',
      values: const <String, FieldValue>{'f': DurationValue(Duration(minutes: 75))},
    );
  }
  runApp(
    DiscilineApp(
      services: services,
      home: _Opener(open: open),
    ),
  );
}

Future<void> _seed(AppServices services, {required bool arabic, required bool many}) async {
  String t(String en, String ar) => arabic ? ar : en;
  Future<void> add(
    String id,
    String name,
    String icon,
    int color,
    List<FieldDefinition> fields, {
    Goal goal = const Goal.none(),
    EntryMode mode = EntryMode.many,
  }) async {
    final draft = services.trackerService.draft(color: AppColors.trackerPalette[color].toARGB32());
    await services.trackerService.save(
      draft.copyWith(
        id: id,
        name: name,
        icon: icon,
        fields: fields,
        primaryFieldId: fields.first.id,
        goal: goal,
        entryMode: mode,
      ),
    );
  }

  await add('study', t('Study', 'الدراسة'), 'book', 0, <FieldDefinition>[
    FieldDefinition.timeRange(id: 'f', name: t('Session', 'الجلسة')),
    FieldDefinition.singleSelect(
      id: 's',
      name: t('Subject', 'المادة'),
      options: <SelectOption>[
        SelectOption(id: 'a', label: t('Physics', 'فيزياء')),
        SelectOption(id: 'b', label: t('Maths', 'رياضيات')),
        SelectOption(id: 'c', label: t('Chemistry', 'كيمياء')),
      ],
    ),
    FieldDefinition.rating(id: 'r', name: t('Focus', 'التركيز')),
    FieldDefinition.text(id: 'n', name: t('Note', 'ملاحظة')),
  ], goal: const Goal.atLeast(3 * 3600));
  await add('protein', t('Protein', 'البروتين'), 'food', 2, <FieldDefinition>[
    FieldDefinition.number(id: 'f', name: t('Amount', 'الكمية'), unit: t('g', 'غ')),
  ], goal: const Goal.atLeast(120));
  await add(
    'phone',
    t('Phone', 'الهاتف'),
    'phone',
    3,
    <FieldDefinition>[FieldDefinition.duration(id: 'f', name: t('Time', 'المدة'))],
    goal: const Goal.atMost(7200),
    mode: EntryMode.once,
  );
  await add('pray', t('Stretching', 'تمارين الإطالة'), 'walk', 1, <FieldDefinition>[
    FieldDefinition.yesNo(id: 'f', name: t('Done', 'تم')),
    FieldDefinition.timeOfDay(id: 'w', name: t('When', 'الوقت')),
    FieldDefinition.number(id: 'x', name: t('Rounds', 'الجولات')),
  ]);
  await add('mood', t('Mood', 'المزاج'), 'mood', 5, <FieldDefinition>[
    FieldDefinition.rating(id: 'f', name: t('Mood', 'المزاج'), max: 10),
  ]);
  await add(
    'wake',
    t('Woke up', 'الاستيقاظ'),
    'sun',
    4,
    <FieldDefinition>[FieldDefinition.timeOfDay(id: 'f', name: t('Time', 'الوقت'))],
    goal: const Goal.atMost(420),
    mode: EntryMode.once,
  );
  if (many) {
    for (var i = 1; i <= 5; i++) {
      await add('m$i', t('Reading $i', 'القراءة $i'), 'book', (i + 5) % 8, <FieldDefinition>[
        FieldDefinition.yesNo(id: 'f', name: t('Done', 'تم')),
      ]);
    }
  }

  final log = services.entryService.log;
  await log(
    trackerId: 'study',
    values: <String, FieldValue>{
      'f': TimeRangeValue(start: DateTime(2026, 12, 28, 10), end: DateTime(2026, 12, 28, 11, 20)),
      's': const SingleSelectValue('a'),
      'r': const RatingValue(4),
    },
    at: DateTime(2026, 12, 28, 11, 20),
  );
  for (final (hour, grams) in <(int, double)>[(9, 35), (14, 55)]) {
    await log(
      trackerId: 'protein',
      values: <String, FieldValue>{'f': NumberValue(grams)},
      at: DateTime(2026, 12, 28, hour, 10),
    );
  }
  await log(trackerId: 'wake', values: const <String, FieldValue>{'f': TimeOfDayValue.at(6, 40)});
  for (final day in <int>[21, 22, 24, 26]) {
    await log(
      trackerId: 'protein',
      values: const <String, FieldValue>{'f': NumberValue(110)},
      day: LogicalDate(2026, 12, day),
    );
  }
  await services.entryService.markDaySkipped('protein', LogicalDate(2026, 12, 25));
}

class _Opener extends StatefulWidget {
  const _Opener({required this.open});

  final String? open;

  @override
  State<_Opener> createState() => _OpenerState();
}

class _OpenerState extends State<_Opener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      switch (widget.open) {
        case null:
          break;
        case 'add':
          showAddSheet(context);
        case 'timer' || 'replace':
          showTimerSheet(context, 'study');
        case 'busy':
          startTrackerTimer(context, trackerId: 'phone');
        case final id:
          showEntrySheet(context, trackerId: id);
      }
    });
  }

  @override
  Widget build(BuildContext context) => const AppShell();
}
