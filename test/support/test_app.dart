// Helpers for widget tests: mount a widget inside the real app root, with
// the scope, theme and strings every screen expects.

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/health/health_source.dart';
import 'package:disciline/data/repositories.dart';
import 'package:disciline/data/screen_time/screen_time_source.dart';
import 'package:disciline/domain/ids.dart';
import 'package:disciline/features/reminders/reminder_gateway.dart';
import 'package:disciline/features/timer_notification/timer_notification_gateway.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A [FeedbackService] that records every token played, in order.
class RecordingFeedback implements FeedbackService {
  /// The tokens played so far.
  final List<FeedbackToken> played = <FeedbackToken>[];

  @override
  void play(FeedbackToken token, {double intensity = 1}) => played.add(token);
}

/// Services for a test: a fixed clock, recorded feedback, settings in memory
/// and no storage. Replace any of them through the parameters; for real
/// storage pass `await SembastRepositories.inMemory()`.
AppServices testServices({
  Clock? clock,
  FeedbackService? feedback,
  AppSettings settings = const AppSettings(),
  Repositories repositories = const DetachedRepositories(),
  IdGenerator? ids,
  ReminderGateway reminders = const NoReminders(),
  HealthSource health = const NoHealth(),
  ScreenTimeSource screenTime = const NoScreenTime(),
  TimerNotificationGateway timerNotifications = const NoTimerNotifications(),
}) {
  final controller = SettingsController(MemorySettingsStore(), initial: settings);
  final glassQuality = GlassQualityController(settings: controller);
  addTearDown(glassQuality.dispose);
  final services = AppServices(
    clock: clock ?? FixedClock(DateTime(2026, 12, 28, 19)),
    feedback: feedback ?? RecordingFeedback(),
    settings: controller,
    glassQuality: glassQuality,
    repositories: repositories,
    ids: ids ?? const UuidGenerator(),
    reminders: reminders,
    health: health,
    screenTimeSource: screenTime,
    timerNotifications: timerNotifications,
  );
  if (screenTime.isSupported) addTearDown(() => services.screenTime.dispose());
  if (screenTime.isSupported || health.isSupported) addTearDown(() => services.autoFill.dispose());
  return services;
}

/// Pumps [child] as the home of the real app root.
///
/// [languageCode] is `'en'` or `'ar'`. Returns the services in use, so the
/// test can move the clock, read the feedback played or change settings.
Future<AppServices> pumpApp(
  WidgetTester tester,
  Widget child, {
  String languageCode = 'en',
  AppServices? services,
}) async {
  final resolved = services ?? testServices(settings: AppSettings(languageCode: languageCode));
  // Not in testServices: tests without widgets have no binding to listen to.
  if (resolved.glassQuality case final GlassQualityController quality) quality.start();
  await tester.pumpWidget(DiscilineApp(services: resolved, home: child));
  await tester.pump();
  return resolved;
}
