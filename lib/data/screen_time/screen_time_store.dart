import 'package:sembast/sembast_memory.dart';

import '../../core/time/logical_day.dart';
import '../../domain/screen_time/screen_time.dart';
import '../sembast/database_opener.dart';

/// The daily totals and the history of the limit, in a database of their own
/// that neither export, sync nor Android's backup reads. No app is named in it.
class ScreenTimeStore {
  /// Keeps them in the database that [open] gives, opened when first needed.
  ScreenTimeStore(this._open);

  /// The store of the device.
  ScreenTimeStore.onDevice() : this(() => openAppDatabase(fileName));

  /// A store in memory, for tests.
  ScreenTimeStore.inMemory()
    : this(() => newDatabaseFactoryMemory().openDatabase('screen_time.db'));

  /// The file, which the backup rules leave out by name.
  static const String fileName = 'screen_time.db';

  final Future<Database> Function() _open;
  late final Future<Database> _database = _open();

  final StoreRef<String, Map<String, Object?>> _days = stringMapStoreFactory.store('days');
  final StoreRef<String, Map<String, Object?>> _limits = stringMapStoreFactory.store('limits');

  /// Every day, oldest first.
  Future<List<ScreenDay>> days() async => _read(await _days.find(await _database, finder: _byKey));

  /// [days], again after each change.
  Stream<List<ScreenDay>> watch() async* {
    yield* _days.query(finder: _byKey).onSnapshots(await _database).map(_read);
  }

  static final Finder _byKey = Finder(
    sortOrders: <SortOrder<Object?>>[SortOrder<Object?>(Field.key)],
  );

  List<ScreenDay> _read(List<RecordSnapshot<String, Map<String, Object?>>> records) => <ScreenDay>[
    for (final record in records)
      ScreenDay(
        day: LogicalDate.parse(record.key),
        total: Duration(seconds: record.value['seconds']! as int),
        limit: _seconds(record.value['limit']),
        isFinal: record.value['final'] == true,
      ),
  ];

  static Duration? _seconds(Object? value) => value is int ? Duration(seconds: value) : null;

  /// Stores [days], each over what was kept for its date.
  Future<void> save(Iterable<ScreenDay> days) async {
    final database = await _database;
    await database.transaction((transaction) async {
      for (final day in days) {
        await _days.record(day.day.toString()).put(transaction, <String, Object?>{
          'seconds': day.total.inSeconds,
          'limit': day.limit?.inSeconds,
          'final': day.isFinal,
        });
      }
    });
  }

  /// The changes of the limit, oldest first.
  Future<List<LimitChange>> limits() async => <LimitChange>[
    for (final record in await _limits.find(await _database, finder: _byKey))
      LimitChange(LogicalDate.parse(record.key), _seconds(record.value['limit'])),
  ];

  /// Replaces the changes of the limit.
  Future<void> saveLimits(List<LimitChange> changes) async {
    final database = await _database;
    await database.transaction((transaction) async {
      await _limits.delete(transaction);
      for (final change in changes) {
        await _limits.record(change.from.toString()).put(transaction, <String, Object?>{
          'limit': change.limit?.inSeconds,
        });
      }
    });
  }
}
