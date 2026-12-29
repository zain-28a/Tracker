import '../core/time/logical_day.dart';
import '../domain/agenda/agenda.dart';
import '../domain/agenda/appointment.dart';
import '../domain/models/category.dart';
import '../domain/models/entry.dart';
import '../domain/models/stored_record.dart';
import '../domain/models/tracker.dart';
import '../domain/notes/note.dart';
import '../domain/notes/note_folder.dart';
import '../domain/tasks/tasks.dart';
import '../domain/timer/timer_state.dart';
import 'agenda/agenda_repository.dart';
import '../domain/reports/week_review.dart';
import '../domain/reports/written_report.dart';
import 'notes/note_repository.dart';
import 'reports/report_repositories.dart';
import 'repositories.dart';
import 'tasks/task_repositories.dart';

/// A [Repositories] with no storage behind it: every read is empty and every
/// write is dropped. Widget tests that touch no data use it; tests that need
/// data open `SembastRepositories.inMemory()` instead.
class DetachedRepositories implements Repositories {
  /// Creates the storage-less set.
  const DetachedRepositories();

  @override
  TrackerRepository get trackers => const _DetachedTrackers();

  @override
  EntryRepository get entries => const _DetachedEntries();

  @override
  CategoryRepository get categories => const _DetachedCategories();

  @override
  TimerRepository get timers => const _DetachedTimers();

  @override
  TaskRepositories get tasks => const _DetachedTaskSet();

  @override
  AgendaRepository get agenda => const _DetachedAgenda();

  @override
  NoteRepository get notes => const _DetachedNotes();

  @override
  NoteFolderRepository get noteFolders => const _DetachedNoteFolders();

  @override
  WeekReviewRepository get weekReviews => const _DetachedWeekReviews();

  @override
  WrittenReportStore get writtenReports => const _DetachedWrittenReports();

  @override
  SettingsRepository get settings => const _DetachedSettings();

  @override
  Future<void> close() async {}
}

Stream<List<T>> _none<T>() => Stream<List<T>>.value(List<T>.empty());

abstract class _DetachedRecords<T extends StoredRecord> implements RecordRepository<T> {
  const _DetachedRecords();

  @override
  Future<T?> get(String id) async => null;

  @override
  Future<List<T>> all({bool includeDeleted = false}) async => <T>[];

  @override
  Stream<List<T>> watchDeleted() => _none<T>();

  @override
  Future<void> save(T record) async {}

  @override
  Future<void> saveAll(Iterable<T> records) async {}

  @override
  Future<void> softDelete(Iterable<String> ids, DateTime at) async {}

  @override
  Future<void> restore(Iterable<String> ids, DateTime at) async {}

  @override
  Future<List<String>> purgeDeletedBefore(DateTime cutoff) async => <String>[];
}

class _DetachedTrackers extends _DetachedRecords<Tracker> implements TrackerRepository {
  const _DetachedTrackers();

  @override
  Stream<List<Tracker>> watchActive() => _none<Tracker>();

  @override
  Stream<List<Tracker>> watchArchived() => _none<Tracker>();

  @override
  Stream<List<Tracker>> watchAll() => _none<Tracker>();

  @override
  Stream<Tracker?> watch(String id) => Stream<Tracker?>.value(null);

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) async {}
}

class _DetachedEntries extends _DetachedRecords<Entry> implements EntryRepository {
  const _DetachedEntries();

  @override
  Stream<List<Entry>> watchDay(LogicalDate day) => _none<Entry>();

  @override
  Stream<List<Entry>> watchRange(LogicalDate first, LogicalDate last, {String? trackerId}) =>
      _none<Entry>();

  @override
  Stream<List<Entry>> watchTracker(String trackerId) => _none<Entry>();

  @override
  Future<List<Entry>> inRange(LogicalDate first, LogicalDate last, {String? trackerId}) async =>
      <Entry>[];

  @override
  Future<List<Entry>> forTracker(String trackerId, {bool includeDeleted = false}) async =>
      <Entry>[];

  @override
  Future<void> purgeForTrackers(Iterable<String> trackerIds) async {}
}

class _DetachedCategories extends _DetachedRecords<Category> implements CategoryRepository {
  const _DetachedCategories();

  @override
  Stream<List<Category>> watchAll() => _none<Category>();

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) async {}
}

class _DetachedTimers implements TimerRepository {
  const _DetachedTimers();

  @override
  Stream<List<TimerState>> watchAll() => _none<TimerState>();

  @override
  Future<List<TimerState>> all() async => const <TimerState>[];

  @override
  Future<TimerState?> of(String trackerId) async => null;

  @override
  Future<void> save(TimerState state) async {}

  @override
  Future<void> clear(String trackerId) async {}
}

class _DetachedSettings implements SettingsRepository {
  const _DetachedSettings();

  @override
  Future<Map<String, Object?>?> read() async => null;

  @override
  Future<void> write(Map<String, Object?> settings) async {}
}

class _DetachedTaskSet implements TaskRepositories {
  const _DetachedTaskSet();

  @override
  TaskRepository get tasks => const _DetachedTasks();

  @override
  TaskListRepository get lists => const _DetachedTaskLists();

  @override
  TaskSessionRepository get sessions => const _DetachedTaskSessions();

  @override
  TaskTimerRepository get timers => const _DetachedTaskTimers();
}

class _DetachedTasks extends _DetachedRecords<Task> implements TaskRepository {
  const _DetachedTasks();

  @override
  Stream<List<Task>> watchAll() => _none<Task>();

  @override
  Stream<List<Task>> watchOpen() => _none<Task>();

  @override
  Stream<List<Task>> watchPlan(LogicalDate day) => _none<Task>();

  @override
  Stream<List<Task>> watchLeftOver(LogicalDate today) => _none<Task>();

  @override
  Stream<Task?> watch(String id) => Stream<Task?>.value(null);

  @override
  Future<List<Task>> forSeries(String seriesId) async => <Task>[];

  @override
  Future<void> write({
    Iterable<Task> save = const <Task>[],
    Iterable<String> remove = const <String>[],
  }) async {}
}

class _DetachedTaskLists extends _DetachedRecords<TaskList> implements TaskListRepository {
  const _DetachedTaskLists();

  @override
  Stream<List<TaskList>> watchAll() => _none<TaskList>();

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) async {}
}

class _DetachedTaskSessions extends _DetachedRecords<TaskSession> implements TaskSessionRepository {
  const _DetachedTaskSessions();

  @override
  Stream<List<TaskSession>> watchAll() => _none<TaskSession>();

  @override
  Stream<List<TaskSession>> watchTask(String taskId) => _none<TaskSession>();

  @override
  Stream<List<TaskSession>> watchRange(LogicalDate first, LogicalDate last) => _none<TaskSession>();

  @override
  Future<void> purgeForTasks(Iterable<String> taskIds) async {}
}

class _DetachedTaskTimers implements TaskTimerRepository {
  const _DetachedTaskTimers();

  @override
  Stream<List<TaskTimer>> watchAll() => _none<TaskTimer>();

  @override
  Future<List<TaskTimer>> all() async => const <TaskTimer>[];

  @override
  Future<TaskTimer?> of(String taskId) async => null;

  @override
  Future<void> save(TaskTimer timer) async {}

  @override
  Future<void> clear(String taskId) async {}
}

class _DetachedAgenda implements AgendaRepository {
  const _DetachedAgenda();

  static const AgendaSnapshot _empty = AgendaSnapshot();

  @override
  RecordRepository<AppointmentSeries> get series => const _DetachedSeries();

  @override
  RecordRepository<AppointmentException> get exceptions => const _DetachedExceptions();

  @override
  Stream<AgendaSnapshot> watch() => Stream<AgendaSnapshot>.value(_empty);

  @override
  Future<AgendaSnapshot> snapshot() async => _empty;

  @override
  Future<List<AppointmentException>> exceptionsOf(String seriesId) async =>
      <AppointmentException>[];

  @override
  Future<void> saveTogether({
    Iterable<AppointmentSeries> series = const <AppointmentSeries>[],
    Iterable<AppointmentException> exceptions = const <AppointmentException>[],
    Iterable<String> removed = const <String>[],
  }) async {}

  @override
  Future<void> purgeDeletedBefore(DateTime cutoff) async {}
}

class _DetachedSeries extends _DetachedRecords<AppointmentSeries> {
  const _DetachedSeries();
}

class _DetachedExceptions extends _DetachedRecords<AppointmentException> {
  const _DetachedExceptions();
}

class _DetachedNotes extends _DetachedRecords<Note> implements NoteRepository {
  const _DetachedNotes();

  @override
  Stream<List<Note>> watchAll() => _none<Note>();

  @override
  Stream<Note?> watch(String id) => Stream<Note?>.value(null);

  @override
  Future<List<Note>> updateEach(Iterable<String> ids, Note? Function(Note note) change) async =>
      <Note>[];
}

class _DetachedNoteFolders extends _DetachedRecords<NoteFolder> implements NoteFolderRepository {
  const _DetachedNoteFolders();

  @override
  Stream<List<NoteFolder>> watchAll() => _none<NoteFolder>();

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) async {}
}

class _DetachedWeekReviews extends _DetachedRecords<WeekReview> implements WeekReviewRepository {
  const _DetachedWeekReviews();

  @override
  Stream<List<WeekReview>> watchAll() => _none<WeekReview>();

  @override
  Future<List<WeekReview>> ofWeek(LogicalDate week) async => <WeekReview>[];
}

class _DetachedWrittenReports implements WrittenReportStore {
  const _DetachedWrittenReports();

  @override
  Future<List<WrittenReport>> all() async => <WrittenReport>[];

  @override
  Stream<List<WrittenReport>> watchAll() => _none<WrittenReport>();

  @override
  Future<void> save(WrittenReport report) async {}

  @override
  Future<void> remove(String key) async {}
}
