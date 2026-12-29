import 'package:sembast/sembast.dart';

/// The sembast store behind the live timers of trackers and of tasks: one
/// record for each thing being timed, keyed by that thing's id, so there can
/// never be two for one.
///
/// Versions before owner decision 61 kept their only timer under the key
/// [_only]. It is read like any other, and moves to its own key when it is
/// next saved, so nothing is lost and nothing has to run at start-up.
abstract class SembastLiveTimers<T> {
  /// Opens the store [name] of [db]. [_decode] builds a timer from JSON.
  SembastLiveTimers(this._db, String name, this._decode)
    : _store = stringMapStoreFactory.store(name);

  static const String _only = 'live';

  final Database _db;
  final StoreRef<String, Map<String, Object?>> _store;
  final T Function(Object? json, [String path]) _decode;

  /// The id of what [timer] times.
  String subjectOf(T timer);

  /// When [timer] was started.
  DateTime startOf(T timer);

  /// The stored form of [timer].
  Map<String, Object?> encode(T timer);

  /// Every timer that is running or paused, the one started first in front.
  Stream<List<T>> watchAll() => _store.query().onSnapshots(_db).map(_read);

  /// One-off read of [watchAll].
  Future<List<T>> all() async => _read(await _store.find(_db));

  /// The timer of [subject], or `null` when it is not being timed.
  Future<T?> of(String subject) async =>
      (await all()).where((timer) => subjectOf(timer) == subject).firstOrNull;

  /// Stores [timer] as the one of what it times.
  Future<void> save(T timer) => _db.transaction((txn) async {
    await _dropOnly(txn, subjectOf(timer));
    await _store.record(subjectOf(timer)).put(txn, encode(timer));
  });

  /// Removes the timer of [subject]: this is what discarding does.
  Future<void> clear(String subject) => _db.transaction((txn) async {
    await _dropOnly(txn, subject);
    await _store.record(subject).delete(txn);
  });

  Future<void> _dropOnly(Transaction txn, String subject) async {
    final old = _tryDecode(_only, await _store.record(_only).get(txn));
    if (old != null && subjectOf(old) == subject) await _store.record(_only).delete(txn);
  }

  T? _tryDecode(String key, Map<String, Object?>? value) {
    if (value == null) return null;
    try {
      return _decode(value, '${_store.name}.$key');
    } on FormatException {
      return null;
    }
  }

  List<T> _read(List<RecordSnapshot<String, Map<String, Object?>>> snapshots) {
    final timers = <String, T>{};
    for (final snapshot in snapshots) {
      final timer = _tryDecode(snapshot.key, snapshot.value);
      if (timer == null) continue;
      // A timer under its own key is newer than one left under the old key.
      final isOld = snapshot.key == _only;
      if (!isOld || !timers.containsKey(subjectOf(timer))) timers[subjectOf(timer)] = timer;
    }
    return timers.values.toList()..sort((a, b) {
      final byStart = startOf(a).compareTo(startOf(b));
      return byStart != 0 ? byStart : subjectOf(a).compareTo(subjectOf(b));
    });
  }
}
