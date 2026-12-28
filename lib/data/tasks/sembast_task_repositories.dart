import 'package:sembast/sembast.dart';

import '../../core/time/logical_day.dart';
import '../../domain/tasks/tasks.dart';
import '../sembast/sembast_records.dart';
import 'task_repositories.dart';

/// The sembast-backed [TaskRepositories]: the stores `tasks`, `taskLists`,
/// `taskSessions` and `taskTimer` of the app's one database.
class SembastTaskRepositories implements TaskRepositories {
  /// Uses the open [database], normally `SembastRepositories.database`.
  SembastTaskRepositories(Database database)
    : tasks = _Tasks(database),
      lists = _Lists(database),
      sessions = _Sessions(database),
      timer = _Timer(database);

  @override
  final TaskRepository tasks;

  @override
  final TaskListRepository lists;

  @override
  final TaskSessionRepository sessions;

  @override
  final TaskTimerRepository timer;
}

int _byCreation(Task a, Task b) {
  final byTime = a.createdAt.compareTo(b.createdAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

class _Tasks extends SembastRecords<Task> implements TaskRepository {
  _Tasks(Database db) : super(db, 'tasks', Task.fromJson);

  // Days are stored as `yyyy-MM-dd`, which sorts as text in date order.
  static const String _workDay = 'workDate.date';

  static final Filter _open = Filter.and(<Filter>[
    SembastRecords.live,
    Filter.isNull('completion'),
  ]);

  @override
  Stream<List<Task>> watchAll() => watchWhere(SembastRecords.live, sort: _byCreation);

  @override
  Stream<List<Task>> watchOpen() => watchWhere(_open, sort: _byCreation);

  @override
  Stream<List<Task>> watchPlan(LogicalDate day) => watchWhere(
    Filter.and(<Filter>[SembastRecords.live, Filter.equals(_workDay, day.toString())]),
    sort: _byCreation,
  );

  @override
  Stream<List<Task>> watchLeftOver(LogicalDate today) => watchWhere(
    Filter.and(<Filter>[
      _open,
      Filter.notNull(_workDay),
      Filter.lessThan(_workDay, today.toString()),
    ]),
    sort: _byCreation,
  );

  @override
  Stream<Task?> watch(String id) => store.record(id).onSnapshot(db).map((snapshot) {
    if (snapshot == null) return null;
    try {
      return Task.fromJson(snapshot.value, 'tasks.$id');
    } on FormatException {
      return null;
    }
  });

  @override
  Future<List<Task>> forSeries(String seriesId) => find(
    Filter.and(<Filter>[SembastRecords.live, Filter.equals('occurrence.seriesId', seriesId)]),
    sort: (a, b) => a.occurrence!.date.compareTo(b.occurrence!.date),
  );

  @override
  Future<void> write({
    Iterable<Task> save = const <Task>[],
    Iterable<String> remove = const <String>[],
  }) => db.transaction((txn) async {
    for (final task in save) {
      await store.record(task.id).put(txn, task.toJson());
    }
    for (final id in remove) {
      await store.record(id).delete(txn);
    }
  });
}

class _Lists extends SembastRecords<TaskList> implements TaskListRepository {
  _Lists(Database db) : super(db, 'taskLists', TaskList.fromJson);

  @override
  Stream<List<TaskList>> watchAll() => watchWhere(
    SembastRecords.live,
    sort: (a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.createdAt.compareTo(b.createdAt);
    },
  );

  @override
  Future<void> reorder(List<String> orderedIds, DateTime at) => applyOrder(orderedIds, at);
}

class _Sessions extends SembastRecords<TaskSession> implements TaskSessionRepository {
  _Sessions(Database db) : super(db, 'taskSessions', TaskSession.fromJson);

  static int _byStart(TaskSession a, TaskSession b) {
    final byTime = a.startedAt.compareTo(b.startedAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }

  @override
  Stream<List<TaskSession>> watchAll() => watchWhere(SembastRecords.live, sort: _byStart);

  @override
  Stream<List<TaskSession>> watchTask(String taskId) => watchWhere(
    Filter.and(<Filter>[SembastRecords.live, Filter.equals('taskId', taskId)]),
    sort: _byStart,
  );

  @override
  Stream<List<TaskSession>> watchRange(LogicalDate first, LogicalDate last) => watchWhere(
    Filter.and(<Filter>[
      SembastRecords.live,
      Filter.greaterThanOrEquals('day', first.toString()),
      Filter.lessThanOrEquals('day', last.toString()),
    ]),
    sort: _byStart,
  );

  @override
  Future<void> purgeForTasks(Iterable<String> taskIds) async {
    final ids = taskIds.toList();
    if (ids.isEmpty) return;
    await store.delete(db, finder: Finder(filter: Filter.inList('taskId', ids)));
  }
}

class _Timer implements TaskTimerRepository {
  _Timer(this._db);

  final Database _db;
  final RecordRef<String, Map<String, Object?>> _record = stringMapStoreFactory
      .store('taskTimer')
      .record('live');

  TaskTimer? _decode(Map<String, Object?>? value) {
    if (value == null) return null;
    try {
      return TaskTimer.fromJson(value, 'taskTimer.live');
    } on FormatException {
      return null;
    }
  }

  @override
  Stream<TaskTimer?> watch() => _record.onSnapshot(_db).map((snapshot) => _decode(snapshot?.value));

  @override
  Future<TaskTimer?> get() async => _decode(await _record.get(_db));

  @override
  Future<void> save(TaskTimer timer) => _record.put(_db, timer.toJson());

  @override
  Future<void> clear() => _record.delete(_db);
}
