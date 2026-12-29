import '../core/feedback/platform_feedback_service.dart';
import '../core/settings/settings_controller.dart';
import '../core/time/clock.dart';
import '../data/notes/picture_store.dart';
import '../data/sembast/sembast_repositories.dart';
import '../ui/glass/glass_quality.dart';
import 'app_scope.dart';

/// Creates the app's services before the first frame.
///
/// This is the one place where implementations are chosen: the database
/// (sembast: a file on devices, IndexedDB on the web) with the settings
/// stored in it, the clock, the platform's haptics and the glass tier.
///
/// It also loads the glass shader, so that the first frame already refracts,
/// and removes for good what was deleted more than 30 days ago.
Future<AppServices> bootstrap() async {
  final repositories = await SembastRepositories.open();
  final settings = await SettingsController.load(repositories.settings);
  final glassQuality = GlassQualityController(settings: settings);
  final services = AppServices(
    clock: const SystemClock(),
    feedback: PlatformFeedbackService(settings: settings),
    settings: settings,
    glassQuality: glassQuality,
    repositories: repositories,
    notePictures: PictureStore.platform(),
  );
  await Future.wait(<Future<void>>[glassQuality.start(), services.purgeExpired()]);
  return services;
}
