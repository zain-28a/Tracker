import 'package:sembast/sembast.dart';

import '../../core/time/clock.dart';
import '../../domain/ids.dart';
import '../../domain/models/json.dart';
import '../../domain/sync/record_version.dart';
import '../../domain/sync/sync_kind.dart';

/// Where a record stands: its [version] here, and the version the account was
/// last seen to have, [base]. They differ while a change waits to be sent.
class RecordState {
  /// Creates a state.
  const RecordState(this.version, this.base, {this.clearedWith});

  /// The version here.
  final RecordVersion version;

  /// The version in the account, or `null` when it has never been seen there.
  final RecordVersion? base;

  /// The id of the owner this record was cleared out with, though it had not
  /// been deleted itself.
  final String? clearedWith;

  /// Whether the account does not have this version yet.
  bool get isPending => version != base;
}

/// Notes every change to a synced record in the very transaction that makes it,
/// beside the records in a store of its own.
///
/// The records keep their shape: databases and exports of every version stay as
/// they are, and nothing that writes has to know about sync. A record without a
/// note was last written before there was a log. What is gone for good leaves
/// its note behind, so that the account hears of it.
class ChangeLog {
  /// Starts noting the changes to [database].
  ChangeLog(this.database, {this._clock = const SystemClock()}) {
    for (final kind in SyncKind.values) {
      storeOf(kind).addOnChangesListener(database, (txn, changes) => _note(kind, txn, changes));
    }
  }

  /// The database.
  final Database database;
  final Clock _clock;

  /// Called after a change was noted, from within its transaction.
  void Function()? onChange;

  static final StoreRef<String, Map<String, Object?>> _states = stringMapStoreFactory.store(
    'syncRecords',
  );
  static final RecordRef<String, Map<String, Object?>> _device = stringMapStoreFactory
      .store('syncState')
      .record('device');

  /// Key of the only timer up to version 1.0; see `SembastLiveTimers`.
  static const String oldTimerKey = 'live';

  bool _silent = false;

  /// The store of [kind].
  static StoreRef<String, Map<String, Object?>> storeOf(SyncKind kind) =>
      stringMapStoreFactory.store(kind.store);

  /// Runs [action] in a transaction whose changes are not noted: the account's
  /// own changes, for which the caller sets the states itself.
  Future<T> silently<T>(Future<T> Function(Transaction txn) action) =>
      database.transaction((txn) async {
        // Transactions run one at a time, so no other change is missed.
        _silent = true;
        try {
          return await action(txn);
        } finally {
          _silent = false;
        }
      });

  /// The name of this device in versions. Made when it is first needed.
  Future<String> device(DatabaseClient client) async {
    final known = (await _device.get(client))?['id'];
    if (known is String) return known;
    final id = const UuidGenerator().newId().replaceAll('-', '').substring(0, 16);
    await _device.put(client, <String, Object?>{'id': id});
    return id;
  }

  /// The state of a record, or `null` when none was noted.
  Future<RecordState?> stateOf(DatabaseClient client, SyncKind kind, String id) async =>
      _decode(await _states.record(_key(kind, id)).get(client));

  /// Sets the state of a record; `null` forgets it.
  Future<void> setState(DatabaseClient client, SyncKind kind, String id, RecordState? state) async {
    final record = _states.record(_key(kind, id));
    if (state == null) {
      await record.delete(client);
      return;
    }
    await record.put(client, <String, Object?>{
      'version': '${state.version}',
      'base': state.base?.toString(),
      'clearedWith': ?state.clearedWith,
    });
  }

  /// All states, in the order of [SyncKind] and then of the ids.
  Future<List<(SyncKind, String, RecordState)>> states(DatabaseClient client) async {
    final all = <(SyncKind, String, RecordState)>[
      for (final snapshot in await _states.find(client))
        if (_decode(snapshot.value) case final state?)
          if (SyncKind.named(snapshot.key.split('/').first) case final kind?)
            (kind, snapshot.key.substring(kind.store.length + 1), state),
    ];
    return all..sort((a, b) {
      final byKind = a.$1.index.compareTo(b.$1.index);
      return byKind != 0 ? byKind : a.$2.compareTo(b.$2);
    });
  }

  /// The version a record is given that was written before there was a log.
  Future<RecordVersion> versionOf(DatabaseClient client, Map<String, Object?> body) async =>
      RecordVersion.after(null, at: _changedAt(body), device: await device(client));

  static String _key(SyncKind kind, String id) => '${kind.store}/$id';

  static RecordState? _decode(Map<String, Object?>? value) {
    if (value == null) return null;
    final base = value['base'];
    return RecordState(
      RecordVersion.parse(value['version']! as String),
      base == null ? null : RecordVersion.parse(base as String),
      clearedWith: value['clearedWith'] as String?,
    );
  }

  DateTime _changedAt(Map<String, Object?> body) {
    final stamp = body['updatedAt'];
    return (stamp is String ? DateTime.tryParse(stamp) : null) ?? _clock.now();
  }

  Future<void> _note(
    SyncKind kind,
    Transaction txn,
    List<RecordChange<String, Map<String, Object?>>> changes,
  ) async {
    if (_silent) return;
    for (final change in changes) {
      final id = change.ref.key;
      final before = change.oldValue;
      final after = change.newValue;
      if (sameJson(before, after) || (kind.isTimer && id == oldTimerKey)) continue;
      final state = await stateOf(txn, kind, id);
      final previous = state?.version ?? (before == null ? null : await versionOf(txn, before));
      final RecordVersion version;
      String? clearedWith;
      if (after != null) {
        // The date in the record, not the present: an import writes records
        // that were changed long ago, and must not beat later changes.
        version = RecordVersion.after(previous, at: _changedAt(after), device: await device(txn));
      } else if (before!['deletedAt'] != null) {
        version = previous!.purged;
      } else if (kind.owner != null && !await hasLiveOwner(txn, kind, before)) {
        // Cleared out by the clean-up, along with what it belonged to.
        version = previous!.purged;
        clearedWith = before[kind.ownerKey] as String?;
      } else {
        version = RecordVersion.after(previous, at: _clock.now(), device: await device(txn));
      }
      await setState(txn, kind, id, RecordState(version, state?.base, clearedWith: clearedWith));
      onChange?.call();
    }
  }

  /// Whether what [body] belongs to is here and not deleted.
  static Future<bool> hasLiveOwner(
    DatabaseClient client,
    SyncKind kind,
    Map<String, Object?> body,
  ) async {
    final id = body[kind.ownerKey];
    if (kind.owner == null || id is! String) return false;
    final owner = await storeOf(kind.owner!).record(id).get(client);
    return owner != null && owner['deletedAt'] == null;
  }
}
