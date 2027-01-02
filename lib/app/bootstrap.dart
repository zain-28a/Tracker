import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/accessibility/screen_reader.dart';
import '../core/feedback/platform_feedback_service.dart';
import '../core/settings/settings_controller.dart';
import '../core/time/clock.dart';
import '../data/cloud/cloud_config.dart';
import '../data/cloud/cloud_session.dart';
import '../data/cloud/supabase_auth.dart';
import '../data/health/platform_health_source.dart';
import '../data/notes/note_image_store.dart';
import '../data/notes/picture_store.dart';
import '../data/screen_time/android_screen_time_source.dart';
import '../data/screen_time/screen_time_source.dart';
import '../data/screen_time/screen_time_store.dart';
import '../data/sembast/sembast_repositories.dart';
import '../data/sync/sync_engine.dart';
import '../data/temporary_files.dart';
import '../features/account/cloud_account.dart';
import '../features/reminders/local_reminder_gateway.dart';
import '../features/reminders/reminder_gateway.dart';
import '../features/reminders/reminder_scheduler.dart';
import '../features/timer_notification/timer_notification_gateway.dart';
import '../features/timer_notification/timer_notifier.dart';
import '../ui/glass/glass_quality.dart';
import '../ui/glass/liquid/liquid_lens.dart';
import 'app_scope.dart';

/// Creates the app's services before the first frame.
///
/// This is the one place where implementations are chosen: the database
/// (sembast: a file on devices, IndexedDB on the web) with the settings
/// stored in it, the clock, the platform's haptics, the glass tier and the
/// device's notifications.
///
/// It also loads the glass shader, so that the first frame already refracts,
/// and removes for good what was deleted more than 30 days ago.
Future<AppServices> bootstrap() async {
  final repositories = await SembastRepositories.open();
  final settings = await SettingsController.load(repositories.settings);
  final glassQuality = GlassQualityController(settings: settings);
  final hasReminders =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  final noteImages = NoteImageStore.platform();
  final cloud = _cloudAccount(repositories, settings, noteImages);
  final services = AppServices(
    clock: const SystemClock(),
    feedback: PlatformFeedbackService(settings: settings),
    settings: settings,
    glassQuality: glassQuality,
    repositories: repositories,
    health: platformHealthSource(),
    screenTimeSource: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? const AndroidScreenTime()
        : const NoScreenTime(),
    screenTimeStore: ScreenTimeStore.onDevice(),
    notePictures: PictureStore.platform(),
    noteImages: noteImages,
    cloud: cloud,
    reminders: hasReminders ? LocalReminderGateway() : const NoReminders(),
    timerNotifications: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? AndroidTimerNotifications()
        : const NoTimerNotifications(),
  );
  await Future.wait(<Future<void>>[
    glassQuality.start(),
    LiquidLens.load(),
    services.purgeExpired(),
    ScreenReader.start(),
  ]);
  // Not waited for: the first frame does not depend on it.
  unawaited(deletePickedFiles());
  unawaited(ReminderScheduler(services).start());
  if (cloud != null) unawaited(cloud.start());
  TimerNotifier(services).start();
  unawaited(services.screenTime.start());
  services.autoFill.start();
  return services;
}

/// The account of the user, in a build that names a cloud service.
CloudAccount? _cloudAccount(
  SembastRepositories repositories,
  SettingsController settings,
  NoteImageStore images,
) {
  final config = CloudConfig.fromEnvironment();
  if (config == null) return null;
  const clock = SystemClock();
  return CloudAccount(
    auth: SupabaseAuth(
      config: config,
      client: http.Client(),
      store: const SecureSessionStore(),
      clock: clock,
    ),
    engine: SyncEngine(
      repositories: repositories,
      images: images,
      settings: settings,
      clock: clock,
    ),
    changes: repositories.changeLog,
    clock: clock,
  );
}
