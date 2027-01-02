import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/feedback/feedback_service.dart';
import '../core/settings/app_settings.dart';
import '../core/settings/settings_controller.dart';
import '../core/time/clock.dart';
import '../core/time/logical_day.dart';
import '../data/health/health_source.dart';
import '../data/screen_time/screen_time_source.dart';
import '../data/screen_time/screen_time_store.dart';
import '../data/agenda/appointment_service.dart';
import '../data/notes/note_folder_service.dart';
import '../data/notes/note_image_store.dart';
import '../data/notes/note_service.dart';
import '../data/notes/picture_store.dart';
import '../data/reports/report_service.dart';
import '../data/reports/week_review_service.dart';
import '../data/repositories.dart';
import '../data/services/services.dart';
import '../data/tasks/task_services.dart';
import '../domain/ids.dart';
import '../features/account/cloud_account.dart';
import '../features/auto_fill/auto_filler.dart';
import '../features/reminders/reminder_gateway.dart';
import '../features/screen_time/screen_time_controller.dart';
import '../features/tasks/timer/live_timer.dart';
import '../features/timer_notification/timer_notification_gateway.dart';
import '../ui/glass/glass_quality.dart';

/// The long-lived objects of the app, created once at start-up and handed to
/// everything through [AppScope].
///
/// State objects take what they need from here through their constructors;
/// widgets read it with `AppScope.of(context)`.
class AppServices {
  /// Bundles the services.
  AppServices({
    required this.clock,
    required this.feedback,
    required this.settings,
    required this.glassQuality,
    required this.repositories,
    this.ids = const UuidGenerator(),
    this.reminders = const NoReminders(),
    this.cloud,
    this.health = const NoHealth(),
    this.screenTimeSource = const NoScreenTime(),
    ScreenTimeStore? screenTimeStore,
    this.timerNotifications = const NoTimerNotifications(),
    PictureStore? notePictures,
    NoteImageStore? noteImages,
  }) : notePictures = notePictures ?? MemoryPictureStore(),
       noteImages = noteImages ?? MemoryNoteImageStore(),
       screenTimeStore = screenTimeStore ?? ScreenTimeStore.inMemory();

  /// The source of "now". Never call `DateTime.now()` in app code.
  final Clock clock;

  /// Plays haptic and sound feedback.
  final FeedbackService feedback;

  /// The user's settings: read `settings.value`, change with `settings.update`.
  final SettingsController settings;

  /// The glass tier being drawn: the user's setting, lowered where the device
  /// needs it. Surfaces read it through `GlassQualityScope`.
  final ValueListenable<GlassQuality> glassQuality;

  /// The persistent data. Screens read through it (streams) and write
  /// through the services below.
  final Repositories repositories;

  /// Pictures of the drawings in notes, which can always be made again.
  final PictureStore notePictures;

  /// The pictures the user put into notes.
  final NoteImageStore noteImages;

  /// Makes the ids of new records.
  final IdGenerator ids;

  /// The device's notifications. Screens ask it only whether there are any and
  /// for the permission; `ReminderScheduler` does the scheduling.
  final ReminderGateway reminders;

  /// The account and the sync with it, or `null` in a build that has no cloud
  /// service (see `CloudConfig`). Everything works without.
  final CloudAccount? cloud;

  /// The device's health store, read only.
  final HealthSource health;

  /// The device's usage history (Android).
  final ScreenTimeSource screenTimeSource;

  /// The daily screen time totals, on this device only.
  final ScreenTimeStore screenTimeStore;

  /// Reads screen time and keeps the totals; one for the app.
  late final ScreenTimeController screenTime = ScreenTimeController(
    source: screenTimeSource,
    store: screenTimeStore,
    settings: settings,
    clock: clock,
  );

  /// Fills the trackers that are linked to the phone or the watch; one for
  /// the app.
  late final AutoFiller autoFill = AutoFiller(this);

  /// The device's notifications of running timers; `TimerNotifier` fills them.
  final TimerNotificationGateway timerNotifications;

  /// Which live timer is in front, wherever several are shown.
  final FrontTimer frontTimer = FrontTimer();

  ServiceContext get _context => ServiceContext(
    repositories: repositories,
    clock: clock,
    ids: ids,
    currentLogicalDay: () => settings.value.logicalDay,
  );

  /// Create, edit, duplicate, archive, delete and reorder trackers.
  TrackerService get trackerService => TrackerService(_context);

  /// Log, edit and delete entries; mark days skipped.
  EntryService get entryService => EntryService(_context);

  /// Start, pause, resume, finish and discard the live timers of trackers.
  TimerService get timerService => TimerService(_context, entryService);

  /// Tasks, their lists and their timers: `tasks.tasks`, `tasks.lists`,
  /// `tasks.timers`. Read through `repositories.tasks`.
  late final TaskServices tasks = TaskServices(
    context: _context,
    repositories: repositories.tasks,
    entries: entryService,
  );

  /// Read, create, edit and delete appointments.
  late final AppointmentService appointments = AppointmentService(
    repository: repositories.agenda,
    clock: clock,
    ids: ids,
    currentLogicalDay: () => settings.value.logicalDay,
  );

  /// Read, write, file and delete notes.
  late final NoteService notes = NoteService(
    repository: repositories.notes,
    clock: clock,
    ids: ids,
  );

  /// Create, rename, delete and reorder the folders of the notes.
  late final NoteFolderService noteFolders = NoteFolderService(
    repository: repositories.noteFolders,
    clock: clock,
    ids: ids,
  );

  /// Writes and keeps the reports of finished weeks and months.
  late final ReportService reports = ReportService(
    repositories: repositories,
    clock: clock,
    currentLogicalDay: () => settings.value.logicalDay,
    screenDays: () => screenTime.days(),
  );

  /// What the user wrote about their weeks.
  late final WeekReviewService weekReviews = WeekReviewService(
    repository: repositories.weekReviews,
    clock: clock,
    ids: ids,
  );

  /// Create, rename, delete and reorder categories.
  CategoryService get categoryService => CategoryService(_context);

  /// Export and import.
  BackupService get backupService => BackupService(_context, noteImages);

  /// Removes for good everything deleted more than 30 days ago. Run once at
  /// start-up.
  Future<void> purgeExpired() async {
    final cutoff = clock.now().toUtc().subtract(TrackerService.retention);
    await trackerService.purgeExpired();
    await tasks.tasks.purgeExpired();
    await appointments.purgeDeletedBefore(cutoff);
    await notes.purgeDeletedBefore(cutoff);
    await noteFolders.purgeDeletedBefore(cutoff);
    await weekReviews.purgeDeletedBefore(cutoff);
    // Not waited for: what is left over does no harm meanwhile.
    unawaited(sweepNoteImages(noteImages, notes.usedImageIds).onError((_, _) {}));
  }

  /// The logical-day rule for the current day start hour.
  LogicalDay get logicalDay => settings.value.logicalDay;

  /// The logical date of the present moment.
  LogicalDate get today => logicalDay.today(clock);
}

/// Carries [AppServices] and the current [AppSettings] down the tree.
///
/// Place one above the app's `MaterialApp`, so every route and overlay sees
/// it. It also provides the [FeedbackScope] that shared widgets such as
/// `Pressable` read, and the [GlassQualityScope] that glass surfaces read.
///
/// * `AppScope.of(context)` returns the services. They never change, so this
///   does not cause rebuilds.
/// * `AppScope.settingsOf(context)` returns the settings and rebuilds the
///   caller whenever they change.
class AppScope extends StatelessWidget {
  /// Provides [services] to [child].
  const AppScope({super.key, required this.services, required this.child});

  /// The services to provide.
  final AppServices services;

  /// The app.
  final Widget child;

  /// The app's services.
  static AppServices of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_ServicesScope>();
    assert(scope != null, 'No AppScope above this context.');
    return scope!.services;
  }

  /// The current settings. The caller rebuilds when they change.
  static AppSettings settingsOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SettingsScope>();
    assert(scope != null, 'No AppScope above this context.');
    return scope!.settings;
  }

  @override
  Widget build(BuildContext context) {
    return _ServicesScope(
      services: services,
      child: FeedbackScope(
        service: services.feedback,
        child: GlassQualityScope(
          quality: services.glassQuality,
          child: ValueListenableBuilder<AppSettings>(
            valueListenable: services.settings,
            child: child,
            builder: (context, settings, child) =>
                _SettingsScope(settings: settings, child: child!),
          ),
        ),
      ),
    );
  }
}

class _ServicesScope extends InheritedWidget {
  const _ServicesScope({required this.services, required super.child});

  final AppServices services;

  @override
  bool updateShouldNotify(_ServicesScope oldWidget) => services != oldWidget.services;
}

class _SettingsScope extends InheritedWidget {
  const _SettingsScope({required this.settings, required super.child});

  final AppSettings settings;

  @override
  bool updateShouldNotify(_SettingsScope oldWidget) => settings != oldWidget.settings;
}
