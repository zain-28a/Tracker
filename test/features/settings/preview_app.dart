// The settings over realistic in-memory data, for looking at them in a
// browser. Never part of the app: build it on purpose with
//
//   flutter build web --release -t test/features/settings/preview_app.dart \
//     --output /tmp/disciline-web-settings
//
// Query parameters: lang=en|ar, empty=1 for a device without data,
// vibration=1 to act out a phone with a precise motor.

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/feedback/haptic_capability.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/widgets.dart';

/// A clock that starts on a chosen evening and really runs.
class _PreviewClock implements Clock {
  final Stopwatch _watch = Stopwatch()..start();
  DateTime base = DateTime(2026, 12, 28, 19);

  @override
  DateTime now() => base.add(_watch.elapsed);
}

/// Plays nothing, but says that the device has a precise motor.
class _PhoneFeedback implements FeedbackService, HapticCapabilitySource {
  @override
  final ValueListenable<HapticCapability> capability = ValueNotifier<HapticCapability>(
    const HapticCapability(tier: HapticTier.rich),
  );

  @override
  void play(FeedbackToken token, {double intensity = 1}) {}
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
  final glass = GlassQualityController(settings: settings);
  await glass.start();
  final services = AppServices(
    clock: clock,
    feedback: query['vibration'] == null ? const NoopFeedbackService() : _PhoneFeedback(),
    settings: settings,
    glassQuality: glass,
    repositories: await SembastRepositories.inMemory(),
  );
  if (query['empty'] == null) await _seed(services, clock, arabic: arabic);
  runApp(DiscilineApp(services: services));
}

Future<void> _seed(AppServices app, _PreviewClock clock, {required bool arabic}) async {
  String t(String en, String ar) => arabic ? ar : en;
  Future<Tracker> add(String name, int color, FieldDefinition field, Goal goal) =>
      app.trackerService.save(
        app.trackerService
            .draft(color: color)
            .copyWith(
              name: name,
              icon: 'book',
              fields: <FieldDefinition>[field],
              primaryFieldId: field.id,
              goal: goal,
            ),
      );
  Future<Entry> log(Tracker tracker, FieldValue value) => app.entryService.log(
    trackerId: tracker.id,
    values: <String, FieldValue>{tracker.primaryFieldId: value},
  );

  final evening = clock.base;
  clock.base = DateTime(2026, 12, 10, 12);
  final study = await add(
    t('Study, physics', 'الدراسة، فيزياء'),
    0xFF7FA2FF,
    FieldDefinition.duration(id: 'f', name: t('Time', 'المدة')),
    const Goal.atLeast(4 * 3600),
  );
  final protein = await add(
    t('Protein', 'البروتين'),
    0xFFF08FA8,
    FieldDefinition.number(id: 'f', name: t('Amount', 'الكمية'), unit: t('g', 'غ')),
    const Goal.atLeast(120),
  );
  final guitar = await add(
    t('Guitar', 'الغيتار'),
    0xFFE3B25A,
    FieldDefinition.duration(id: 'f', name: t('Time', 'المدة')),
    const Goal.none(),
  );
  for (var day = 10; day < 28; day++) {
    clock.base = DateTime(2026, 12, day, 20);
    await log(study, DurationValue(Duration(minutes: 90 + day * 5)));
    await log(protein, NumberValue(70 + day * 2));
    if (day == 14) await app.trackerService.delete(guitar.id);
    if (day == 20) {
      await app.entryService.delete((await log(protein, const NumberValue(45))).id);
    }
    if (day == 27) {
      final wrong = await log(study, const DurationValue(Duration(hours: 1, minutes: 20)));
      await app.entryService.delete(wrong.id);
    }
  }
  clock.base = evening;
}
