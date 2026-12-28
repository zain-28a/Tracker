import 'package:sembast/sembast.dart';

import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import '../repositories.dart';

/// Turns a stored JSON object into a model.
typedef RecordDecoder<T> = T Function(Object? json, [String path]);

/// The sembast store behind every record repository: one JSON object per
/// record, keyed by the record's id.
///
/// A stored object that no longer decodes (written by a damaged or newer
/// build) is skipped on read rather than breaking the whole list.
class SembastRecords<T extends StoredRecord> implements RecordRepository<T> {
  /// Opens the store [name] of [db].
  SembastRecords(this.db, String name, this.decode) : store = stringMapStoreFactory.store(name);

  /// The database.
  final Database db;

  /// The store holding the records.
  final StoreRef<String, Map<String, Object?>> store;

  /// Builds a model from a stored object.
  final RecordDecoder<T> decode;

  /// Matches live records.
  static final Filter live = Filter.isNull('deletedAt');

  /// Matches soft-deleted records.
  static final Filter deleted = Filter.notNull('deletedAt');

  /// Decodes [snapshots], skipping what does not decode, and sorts.
  List<T> decodeAll(
    Iterable<RecordSnapshot<String, Map<String, Object?>>> snapshots, {
    Comparator<T>? sort,
  }) {
    final records = <T>[];
    for (final snapshot in snapshots) {
      try {
        records.add(decode(snapshot.value, '${store.name}.${snapshot.key}'));
      } on FormatException {
        continue;
      }
    }
    if (sort != null) records.sort(sort);
    return records;
  }

  /// One-off read of the records matching [filter].
  Future<List<T>> find(Filter? filter, {Comparator<T>? sort}) async => decodeAll(
    await store.find(db, finder: Finder(filter: filter)),
    sort: sort,
  );

  /// A stream of the records matching [filter]: the current list on listen,
  /// then a new list after every change that touches it.
  Stream<List<T>> watchWhere(Filter? filter, {Comparator<T>? sort}) => store
      .query(finder: Finder(filter: filter))
      .onSnapshots(db)
      .map((snapshots) => decodeAll(snapshots, sort: sort));

  @override
  Future<T?> get(String id) async {
    final value = await store.record(id).get(db);
    if (value == null) return null;
    try {
      return decode(value, '${store.name}.$id');
    } on FormatException {
      return null;
    }
  }

  @override
  Future<List<T>> all({bool includeDeleted = false}) => find(includeDeleted ? null : live);

  @override
  Stream<List<T>> watchDeleted() =>
      watchWhere(deleted, sort: (a, b) => b.deletedAt!.compareTo(a.deletedAt!));

  @override
  Future<void> save(T record) => store.record(record.id).put(db, record.toJson());

  @override
  Future<void> saveAll(Iterable<T> records) => db.transaction((txn) async {
    for (final record in records) {
      await store.record(record.id).put(txn, record.toJson());
    }
  });

  @override
  Future<void> softDelete(Iterable<String> ids, DateTime at) => _stamp(ids, <String, Object?>{
    'deletedAt': instantToJson(at),
    'updatedAt': instantToJson(at),
  }, onlyWhenDeleted: false);

  @override
  Future<void> restore(Iterable<String> ids, DateTime at) => _stamp(ids, <String, Object?>{
    'deletedAt': null,
    'updatedAt': instantToJson(at),
  }, onlyWhenDeleted: true);

  Future<void> _stamp(
    Iterable<String> ids,
    Map<String, Object?> changes, {
    required bool onlyWhenDeleted,
  }) => db.transaction((txn) async {
    for (final id in ids.toSet()) {
      final record = store.record(id);
      final value = await record.get(txn);
      if (value == null) continue;
      if ((value['deletedAt'] != null) != onlyWhenDeleted) continue;
      await record.update(txn, changes);
    }
  });

  @override
  Future<List<String>> purgeDeletedBefore(DateTime cutoff) => db.transaction((txn) async {
    final purged = <String>[];
    for (final snapshot in await store.find(txn, finder: Finder(filter: deleted))) {
      final stamp = snapshot.value['deletedAt'];
      final at = stamp is String ? DateTime.tryParse(stamp) : null;
      if (at == null || !at.isBefore(cutoff)) continue;
      await store.record(snapshot.key).delete(txn);
      purged.add(snapshot.key);
    }
    return purged;
  });

  /// Gives the record at index `i` of [orderedIds] the sort order `i`, and
  /// moves every live record not listed after them, keeping their order.
  Future<void> applyOrder(List<String> orderedIds, DateTime at) => db.transaction((txn) async {
    final snapshots = await store.find(txn, finder: Finder(filter: live));
    final current = <String, int>{
      for (final s in snapshots) s.key: (s.value['sortOrder'] as num?)?.toInt() ?? 0,
    };
    final listed = <String>[
      for (final id in orderedIds.toSet())
        if (current.containsKey(id)) id,
    ];
    final rest = current.keys.where((id) => !listed.contains(id)).toList()
      ..sort((a, b) => current[a]!.compareTo(current[b]!));
    final order = <String>[...listed, ...rest];
    for (var i = 0; i < order.length; i++) {
      if (current[order[i]] == i) continue;
      await store.record(order[i]).update(txn, <String, Object?>{
        'sortOrder': i,
        'updatedAt': instantToJson(at),
      });
    }
  });
}
