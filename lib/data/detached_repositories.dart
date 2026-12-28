import '../core/time/logical_day.dart';
import '../domain/models/category.dart';
import '../domain/models/entry.dart';
import '../domain/models/stored_record.dart';
import '../domain/models/tracker.dart';
import '../domain/timer/timer_state.dart';
import 'repositories.dart';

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
  TimerRepository get timer => const _DetachedTimer();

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

class _DetachedTimer implements TimerRepository {
  const _DetachedTimer();

  @override
  Stream<TimerState?> watch() => Stream<TimerState?>.value(null);

  @override
  Future<TimerState?> get() async => null;

  @override
  Future<void> save(TimerState state) async {}

  @override
  Future<void> clear() async {}
}

class _DetachedSettings implements SettingsRepository {
  const _DetachedSettings();

  @override
  Future<Map<String, Object?>?> read() async => null;

  @override
  Future<void> write(Map<String, Object?> settings) async {}
}
