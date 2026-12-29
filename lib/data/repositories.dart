import '../core/settings/settings_controller.dart';
import '../core/time/logical_day.dart';
import '../domain/models/category.dart';
import '../domain/models/entry.dart';
import '../domain/models/stored_record.dart';
import '../domain/models/tracker.dart';
import '../domain/timer/timer_state.dart';
import 'agenda/agenda_repository.dart';
import 'notes/note_repository.dart';
import 'reports/report_repositories.dart';
import 'tasks/task_repositories.dart';

export 'detached_repositories.dart';

/// What every repository of stored records offers.
///
/// Reads that a screen stays subscribed to are **streams**: each emits the
/// current value on listen and again after every change. One-off reads are
/// futures. Repositories store records exactly as given; stamping
/// `updatedAt` and deciding what a change means is the services' job
/// (`data/services`), which is why the methods that stamp take the instant.
///
/// Deleting is soft: [softDelete] stamps `deletedAt`, [restore] clears it,
/// and [purgeDeletedBefore] removes for good what was deleted long ago.
abstract interface class RecordRepository<T extends StoredRecord> {
  /// The record with [id], deleted or not, or `null`.
  Future<T?> get(String id);

  /// Every record; deleted ones only when [includeDeleted] is set.
  Future<List<T>> all({bool includeDeleted = false});

  /// The soft-deleted records, most recently deleted first: the "recently
  /// deleted" list.
  Stream<List<T>> watchDeleted();

  /// Stores [record] as given, replacing any record with the same id.
  Future<void> save(T record);

  /// Stores every record of [records] in one transaction.
  Future<void> saveAll(Iterable<T> records);

  /// Marks the records with [ids] deleted at [at]. Unknown ids are ignored.
  Future<void> softDelete(Iterable<String> ids, DateTime at);

  /// Brings the records with [ids] back, stamping `updatedAt` with [at].
  Future<void> restore(Iterable<String> ids, DateTime at);

  /// Removes for good every record deleted before [cutoff]; returns their
  /// ids.
  Future<List<String>> purgeDeletedBefore(DateTime cutoff);
}

/// The user's trackers.
abstract interface class TrackerRepository implements RecordRepository<Tracker> {
  /// The trackers in use (not deleted, not archived), in the user's order.
  Stream<List<Tracker>> watchActive();

  /// The archived trackers (not deleted), in the user's order.
  Stream<List<Tracker>> watchArchived();

  /// Every tracker that is not deleted, archived ones included, in the
  /// user's order: what analytics scores.
  Stream<List<Tracker>> watchAll();

  /// One tracker, deleted or not; `null` when it does not exist.
  Stream<Tracker?> watch(String id);

  /// Sets the order: the tracker at index `i` of [orderedIds] gets sort
  /// order `i`. Trackers not listed keep their place after the listed ones.
  Future<void> reorder(List<String> orderedIds, DateTime at);
}

/// The logged entries and skipped-day markers.
abstract interface class EntryRepository implements RecordRepository<Entry> {
  /// The live entries of one logical day, across trackers, oldest first.
  Stream<List<Entry>> watchDay(LogicalDate day);

  /// The live entries from [first] to [last], both included, oldest first.
  /// With [trackerId], only that tracker's.
  Stream<List<Entry>> watchRange(LogicalDate first, LogicalDate last, {String? trackerId});

  /// All live entries of one tracker, oldest first.
  Stream<List<Entry>> watchTracker(String trackerId);

  /// One-off read of the live entries from [first] to [last], both
  /// included. With [trackerId], only that tracker's.
  Future<List<Entry>> inRange(LogicalDate first, LogicalDate last, {String? trackerId});

  /// One-off read of a tracker's entries; deleted ones when asked.
  Future<List<Entry>> forTracker(String trackerId, {bool includeDeleted = false});

  /// Removes for good every entry, deleted or not, of the trackers with
  /// [trackerIds]. Used when a deleted tracker is purged.
  Future<void> purgeForTrackers(Iterable<String> trackerIds);
}

/// The user's categories.
abstract interface class CategoryRepository implements RecordRepository<Category> {
  /// The live categories, in the user's order.
  Stream<List<Category>> watchAll();

  /// Sets the order, as `TrackerRepository.reorder` does.
  Future<void> reorder(List<String> orderedIds, DateTime at);
}

/// The live timers of trackers: at most one for each tracker, and any number
/// at a time (owner decision 61).
abstract interface class TimerRepository {
  /// Every timer that is running or paused, the one started first in front.
  Stream<List<TimerState>> watchAll();

  /// One-off read of [watchAll].
  Future<List<TimerState>> all();

  /// The live timer of the tracker with [trackerId], or `null`.
  Future<TimerState?> of(String trackerId);

  /// Stores [state] as the live timer of its tracker.
  Future<void> save(TimerState state);

  /// Removes the live timer of the tracker with [trackerId]: this is what
  /// discarding does.
  Future<void> clear(String trackerId);
}

/// The stored settings. It is the `SettingsStore` that `SettingsController`
/// loads from and saves to.
abstract interface class SettingsRepository implements SettingsStore {}

/// The app's persistent data, behind interfaces.
///
/// Widgets reach it through `AppScope.of(context).repositories` and never
/// open a database themselves. Writes that mean something (log an entry,
/// delete with undo, finish a timer) go through the services in
/// `data/services`, not straight to a repository.
abstract interface class Repositories {
  /// The trackers.
  TrackerRepository get trackers;

  /// The entries and skipped-day markers.
  EntryRepository get entries;

  /// The categories.
  CategoryRepository get categories;

  /// The live timers of trackers.
  TimerRepository get timers;

  /// The tasks, their lists, sessions and live timers.
  TaskRepositories get tasks;

  /// The appointments.
  AgendaRepository get agenda;

  /// The notes.
  NoteRepository get notes;

  /// The folders of the notes.
  NoteFolderRepository get noteFolders;

  /// The reviews of finished weeks.
  WeekReviewRepository get weekReviews;

  /// The written reports kept so far.
  WrittenReportStore get writtenReports;

  /// The stored settings.
  SettingsRepository get settings;

  /// Releases the underlying storage. Called when the app shuts down, and by
  /// tests.
  Future<void> close();
}
