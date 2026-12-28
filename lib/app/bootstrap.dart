import '../core/feedback/feedback_service.dart';
import '../core/settings/settings_controller.dart';
import '../core/time/clock.dart';
import '../data/sembast/sembast_repositories.dart';
import 'app_scope.dart';

/// Creates the app's services before the first frame.
///
/// This is the one place where implementations are chosen: the database
/// (sembast: a file on devices, IndexedDB on the web) with the settings
/// stored in it, the clock, and the feedback service, which the feedback
/// work swaps for the platform one.
///
/// It also removes for good what was deleted more than 30 days ago.
Future<AppServices> bootstrap() async {
  final repositories = await SembastRepositories.open();
  final settings = await SettingsController.load(repositories.settings);
  final services = AppServices(
    clock: const SystemClock(),
    feedback: const NoopFeedbackService(),
    settings: settings,
    repositories: repositories,
  );
  await services.trackerService.purgeExpired();
  return services;
}
