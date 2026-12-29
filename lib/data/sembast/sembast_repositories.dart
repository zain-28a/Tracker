import 'package:sembast/sembast_memory.dart';

import '../../core/time/logical_day.dart';
import '../../domain/models/category.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/tracker.dart';
import '../../domain/timer/timer_state.dart';
import '../agenda/agenda_repository.dart';
import '../agenda/sembast_agenda_repository.dart';
import '../notes/note_repository.dart';
import '../notes/sembast_note_repositories.dart';
import '../reports/report_repositories.dart';
import '../reports/sembast_report_repositories.dart';
import '../repositories.dart';
import '../tasks/sembast_task_repositories.dart';
import '../tasks/task_repositories.dart';
import 'database_opener.dart';
import 'sembast_records.dart';

/// The sembast-backed [Repositories]: one database with the stores `trackers`,
/// `entries`, `categories`, `timer` and `settings`, beside those of the tasks,
/// the agenda and the notes, which their own classes name.
class SembastRepositories implements Repositories {
  /// Wraps an open [database].
  SembastRepositories(this.database)
    : trackers = _Trackers(database),
      entries = _Entries(database),
      categories = _Categories(database),
      timer = _Timer(database),
      tasks = SembastTaskRepositories(database),
      agenda = SembastAgendaRepository(database),
      notes = SembastNoteRepository(database),
      noteFolders = SembastNoteFolderRepository(database),
      weekReviews = SembastWeekReviews(database),
      writtenReports = SembastWrittenReports(database),
      settings = _Settings(database);

  /// Opens the app's database: a file in the app's support directory on
  /// devices, IndexedDB on the web.
  static Future<SembastRepositories> open({String name = 'disciline.db'}) async =>
      SembastRepositories(await openAppDatabase(name));

  /// Opens a fresh database that lives in memory only. For tests.
  static Future<SembastRepositories> inMemory() async =>
      SembastRepositories(await newDatabaseFactoryMemory().openDatabase('memory.db'));

  /// The open database.
  final Database database;

  @override
  final TrackerRepository trackers;

  @override
  final EntryRepository entries;

  @override
  final CategoryRepository categories;

  @override
  final TimerRepository timer;

  @override
  final TaskRepositories tasks;

  @override
  final AgendaRepository agenda;

  @override
  final NoteRepository notes;

  @override
  final NoteFolderRepository noteFolders;

  @override
  final WeekReviewRepository weekReviews;

  @override
  final WrittenReportStore writtenReports;

  @override
  final SettingsRepository settings;

  @override
  Future<void> close() => database.close();
}

int _bySortOrder(Tracker a, Tracker b) {
  final byOrder = a.sortOrder.compareTo(b.sortOrder);
  return byOrder != 0 ? byOrder : a.createdAt.compareTo(b.createdAt);
}

int _byTimeLogged(Entry a, Entry b) {
  final byDay = a.day.compareTo(b.day);
  if (byDay != 0) return byDay;
  final byTime = a.loggedAt.compareTo(b.loggedAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

class _Trackers extends SembastRecords<Tracker> implements TrackerRepository {
  _Trackers(Database db) : super(db, 'trackers', Tracker.fromJson);

  @override
  Stream<List<Tracker>> watchActive() => watchWhere(
    Filter.and(<Filter>[SembastRecords.live, Filter.isNull('archivedAt')]),
    sort: _bySortOrder,
  );

  @override
  Stream<List<Tracker>> watchArchived() => watchWhere(
    Filter.and(<Filter>[SembastRecords.live, Filter.notNull('archivedAt')]),
    sort: _bySortOrder,
  );

  @override
  Stream<List<Tracker>> watchAll() => watchWhere(SembastRecords.live, sort: _bySortOrder);

  @override
  Stream<Tracker?> watch(String id) => store.record(id).onSnapshot(db).map((snapshot) {
    if (snapshot == null) return null;
    try {
      return Tracker.fromJson(snapshot.value, 'trackers.$id');
    } on FormatException {
      return null;
    }
  });

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) => applyOrder(orderedIds, at);
}

class _Entries extends SembastRecords<Entry> implements EntryRepository {
  _Entries(Database db) : super(db, 'entries', Entry.fromJson);

  // Days are stored as `yyyy-MM-dd`, which sorts as text in date order.
  Filter _range(LogicalDate first, LogicalDate last, String? trackerId) => Filter.and(<Filter>[
    SembastRecords.live,
    Filter.greaterThanOrEquals('day', first.toString()),
    Filter.lessThanOrEquals('day', last.toString()),
    if (trackerId != null) Filter.equals('trackerId', trackerId),
  ]);

  @override
  Stream<List<Entry>> watchDay(LogicalDate day) =>
      watchWhere(_range(day, day, null), sort: _byTimeLogged);

  @override
  Stream<List<Entry>> watchRange(LogicalDate first, LogicalDate last, {String? trackerId}) =>
      watchWhere(_range(first, last, trackerId), sort: _byTimeLogged);

  @override
  Stream<List<Entry>> watchTracker(String trackerId) => watchWhere(
    Filter.and(<Filter>[SembastRecords.live, Filter.equals('trackerId', trackerId)]),
    sort: _byTimeLogged,
  );

  @override
  Future<List<Entry>> inRange(LogicalDate first, LogicalDate last, {String? trackerId}) =>
      find(_range(first, last, trackerId), sort: _byTimeLogged);

  @override
  Future<List<Entry>> forTracker(String trackerId, {bool includeDeleted = false}) => find(
    Filter.and(<Filter>[
      if (!includeDeleted) SembastRecords.live,
      Filter.equals('trackerId', trackerId),
    ]),
    sort: _byTimeLogged,
  );

  @override
  Future<void> purgeForTrackers(Iterable<String> trackerIds) async {
    final ids = trackerIds.toList();
    if (ids.isEmpty) return;
    await store.delete(db, finder: Finder(filter: Filter.inList('trackerId', ids)));
  }
}

class _Categories extends SembastRecords<Category> implements CategoryRepository {
  _Categories(Database db) : super(db, 'categories', Category.fromJson);

  @override
  Stream<List<Category>> watchAll() => watchWhere(
    SembastRecords.live,
    sort: (a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.createdAt.compareTo(b.createdAt);
    },
  );

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) => applyOrder(orderedIds, at);
}

class _Timer implements TimerRepository {
  _Timer(this._db);

  final Database _db;
  final RecordRef<String, Map<String, Object?>> _record = stringMapStoreFactory
      .store('timer')
      .record('live');

  TimerState? _decode(Map<String, Object?>? value) {
    if (value == null) return null;
    try {
      return TimerState.fromJson(value, 'timer.live');
    } on FormatException {
      return null;
    }
  }

  @override
  Stream<TimerState?> watch() =>
      _record.onSnapshot(_db).map((snapshot) => _decode(snapshot?.value));

  @override
  Future<TimerState?> get() async => _decode(await _record.get(_db));

  @override
  Future<void> save(TimerState state) => _record.put(_db, state.toJson());

  @override
  Future<void> clear() => _record.delete(_db);
}

class _Settings implements SettingsRepository {
  _Settings(this._db);

  final Database _db;
  final RecordRef<String, Map<String, Object?>> _record = stringMapStoreFactory
      .store('settings')
      .record('app');

  @override
  Future<Map<String, Object?>?> read() async {
    final value = await _record.get(_db);
    return value == null ? null : Map<String, Object?>.of(value);
  }

  @override
  Future<void> write(Map<String, Object?> settings) => _record.put(_db, settings);
}
