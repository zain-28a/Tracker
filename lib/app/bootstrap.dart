import '../core/feedback/feedback_service.dart';
import '../core/settings/settings_controller.dart';
import '../core/time/clock.dart';
import '../data/repositories.dart';
import 'app_scope.dart';

/// Creates the app's services before the first frame.
///
/// This is the one place where implementations are chosen. The data layer
/// swaps in the database-backed [Repositories] and settings store here, and
/// the feedback work swaps in the platform [FeedbackService].
Future<AppServices> bootstrap() async {
  final settings = await SettingsController.load(MemorySettingsStore());
  return AppServices(
    clock: const SystemClock(),
    feedback: const NoopFeedbackService(),
    settings: settings,
    repositories: const DetachedRepositories(),
  );
}
