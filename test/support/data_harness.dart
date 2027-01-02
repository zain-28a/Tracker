// A full set of services over a fresh in-memory database, for data tests.

import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/health/health_source.dart';
import 'package:disciline/data/screen_time/screen_time_source.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/reminders/reminder_gateway.dart';
import 'package:disciline/features/timer_notification/timer_notification_gateway.dart';

import 'domain_fixtures.dart';
import 'test_app.dart';

/// Services, storage and a clock the test can move. Starts at noon on
/// 10 December 2026, local time.
class DataHarness {
  DataHarness._(this.repositories, this.clock, this.services);

  /// Opens a harness with an empty database.
  static Future<DataHarness> open({
    AppSettings settings = const AppSettings(),
    ReminderGateway reminders = const NoReminders(),
    String idPrefix = '',
    ScreenTimeSource screenTime = const NoScreenTime(),
    HealthSource health = const NoHealth(),
    TimerNotificationGateway timerNotifications = const NoTimerNotifications(),
  }) async {
    final clock = FixedClock(DateTime(2026, 12, 10, 12));
    final repositories = await SembastRepositories.inMemory(clock: clock);
    return DataHarness._(
      repositories,
      clock,
      testServices(
        clock: clock,
        repositories: repositories,
        ids: SequentialIds(idPrefix),
        settings: settings,
        reminders: reminders,
        timerNotifications: timerNotifications,
        screenTime: screenTime,
        health: health,
      ),
    );
  }

  /// The in-memory repositories.
  final SembastRepositories repositories;

  /// The clock behind the services.
  final FixedClock clock;

  /// The services under test.
  final AppServices services;

  /// Moves the clock to [hour]:[minute] on [day] December 2026.
  void goTo(int day, [int hour = 12, int minute = 0]) =>
      clock.time = DateTime(2026, 12, day, hour, minute);

  /// Saves a one-field tracker through the service.
  Future<Tracker> addTracker({
    String id = 't',
    FieldType type = FieldType.duration,
    Goal goal = const Goal.atLeast(8 * 3600),
    EntryMode entryMode = EntryMode.many,
  }) => services.trackerService.save(
    trackerWith(id: id, type: type, goal: goal, entryMode: entryMode),
  );

  /// Logs [hours] hours on the tracker [id].
  Future<Entry> logHours(num hours, {String id = 't', LogicalDate? day}) =>
      services.entryService.log(
        trackerId: id,
        values: <String, FieldValue>{'f': DurationValue(Duration(minutes: (hours * 60).round()))},
        day: day,
      );
}
