import 'package:sembast/sembast.dart';

import '../../core/time/clock.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/models/tracker.dart';
import '../../domain/sync/record_version.dart';
import '../../domain/sync/sync_kind.dart';
import '../../domain/tasks/tasks.dart';
import 'change_log.dart';

/// What versions alone cannot settle: records that are each fine and do not go
/// together. Two devices that were apart may have logged the same day of a
/// "once a day" tracker, gone on with the same repeating task, or finished one
/// timer twice.
///
/// It only looks at records the account has never seen, right after everything
/// was pulled, so it is always the one device that comes second that settles.
/// Its changes are ordinary ones: they are noted, and sent.
class SyncSettling {
  /// Works on the database behind [_log].
  const SyncSettling(this._log, {required this._clock});

  final ChangeLog _log;
  final Clock _clock;

  /// How far a clock may run ahead before its changes are given the time of the
  /// service.
  static const Duration tolerance = Duration(minutes: 2);

  static StoreRef<String, Map<String, Object?>> _store(SyncKind kind) => ChangeLog.storeOf(kind);

  /// Of two timers started apart for one thing: whether ours stays. One that was
  /// finished gives way, otherwise the one started first stays.
  Future<bool> keepsFirstTimer(
    DatabaseClient client,
    SyncKind kind, {
    required JsonMap ours,
    required JsonMap theirs,
  }) async {
    final oursDone = await _logged(client, kind, ours) != null;
    if (oursDone != (await _logged(client, kind, theirs) != null)) return !oursDone;
    int order(JsonMap timer) =>
        DateTime.parse(timer['startedAt']! as String).microsecondsSinceEpoch;
    final byStart = order(ours).compareTo(order(theirs));
    return byStart != 0 ? byStart < 0 : '${ours['id']}'.compareTo('${theirs['id']}') < 0;
  }

  /// What the session of [timer] was kept as, once it was finished: the record
  /// takes over the id of the timer.
  static Future<JsonMap?> _logged(DatabaseClient client, SyncKind kind, JsonMap timer) async {
    final sessions = kind == SyncKind.timer ? SyncKind.entry : SyncKind.taskSession;
    final session = await _store(sessions).record('${timer['id']}').get(client);
    return session == null || session['deletedAt'] != null ? null : session;
  }

  /// Settles everything that needs it.
  Future<void> settle(Transaction txn, {required DateTime serverTime}) async {
    final pending = <(SyncKind, String, RecordState)>[
      for (final record in await _log.states(txn))
        if (record.$3.isPending) record,
    ];
    await _dropFinishedTimers(txn, SyncKind.timer);
    await _dropFinishedTimers(txn, SyncKind.taskTimer);
    final unseen = <(SyncKind, String)>[
      for (final (kind, id, state) in pending)
        if (state.base == null) (kind, id),
    ];
    await _keepOnePerDay(txn, <String>[
      for (final (kind, id) in unseen)
        if (kind == SyncKind.entry) id,
    ]);
    for (final (kind, id) in unseen) {
      if (kind == SyncKind.task) await _keepOneOccurrence(txn, id);
    }
    await _turnBackClocks(txn, serverTime);
  }

  /// A timer finished on one device and still live on the other, which may have
  /// paused it since.
  Future<void> _dropFinishedTimers(Transaction txn, SyncKind kind) async {
    for (final timer in await _store(kind).find(txn)) {
      final session = await _logged(txn, kind, timer.value);
      if (session == null) continue;
      if (kind == SyncKind.taskTimer && session['entryId'] == null) {
        // Finishing may have been interrupted before the session was logged in
        // the tracker of the task. Finishing again completes it.
        final task = await _store(SyncKind.task).record(timer.key).get(txn);
        if (task?['trackerId'] != null) continue;
      }
      await _store(kind).record(timer.key).delete(txn);
    }
  }

  /// Both sides logged a day of a "once a day" tracker. As in an import, the
  /// side with the latest change keeps the day, and the other goes to "recently
  /// deleted".
  Future<void> _keepOnePerDay(Transaction txn, List<String> unseen) async {
    final entries = _store(SyncKind.entry);
    final ours = <(String, String), List<Entry>>{};
    for (final id in unseen) {
      final entry = _read(await entries.record(id).get(txn), Entry.fromJson);
      if (entry == null || entry.isDeleted || entry.isSkip) continue;
      (ours[(entry.trackerId, '${entry.day}')] ??= <Entry>[]).add(entry);
    }
    for (final MapEntry(key: (trackerId, day), value: mine) in ours.entries) {
      final tracker = await _store(SyncKind.tracker).record(trackerId).get(txn);
      if (tracker?['entryMode'] != EntryMode.once.name) continue;
      // Changed here just now, perhaps from "many a day": then all of them count.
      final state = await _log.stateOf(txn, SyncKind.tracker, trackerId);
      if (state == null || state.isPending) continue;
      final own = <String>{for (final entry in mine) entry.id};
      final theirs = <Entry>[
        for (final record in await entries.find(
          txn,
          finder: Finder(
            filter: Filter.and(<Filter>[
              Filter.equals('trackerId', trackerId),
              Filter.equals('day', day),
              Filter.isNull('deletedAt'),
            ]),
          ),
        ))
          if (!own.contains(record.key))
            if (_read(record.value, Entry.fromJson) case final entry? when !entry.isSkip) entry,
      ];
      if (theirs.isEmpty) continue;
      final losers = _latest(mine).isAfter(_latest(theirs)) ? theirs : mine;
      final now = instantToJson(_clock.now());
      for (final entry in losers) {
        await entries.record(entry.id).update(txn, <String, Object?>{
          'deletedAt': now,
          'updatedAt': now,
        });
      }
    }
  }

  static DateTime _latest(List<Entry> entries) =>
      entries.map((e) => e.updatedAt).reduce((a, b) => b.isAfter(a) ? b : a);

  /// Both sides closed the same occurrence of a repeating task, and each created
  /// the next one. The one nobody has touched goes.
  Future<void> _keepOneOccurrence(Transaction txn, String id) async {
    final tasks = _store(SyncKind.task);
    final mine = _read(await tasks.record(id).get(txn), Task.fromJson);
    final own = mine?.occurrence;
    if (mine == null || own == null || !mine.isOpen) return;
    final series = await tasks.find(
      txn,
      finder: Finder(filter: Filter.equals('occurrence.seriesId', own.seriesId)),
    );
    for (final record in series) {
      if (record.key == id) continue;
      final other = _read(record.value, Task.fromJson);
      if (other == null || other.isDeleted) continue;
      if ((await _log.stateOf(txn, SyncKind.task, other.id))?.base == null) continue;
      final byDate = own.date.compareTo(other.occurrence!.date);
      if (byDate != 0 && !other.isOpen) continue;
      // The later date holds; on the same one, what the account has.
      for (final candidate in byDate <= 0 ? <Task>[mine, other] : <Task>[other, mine]) {
        if (!await _isUnused(txn, candidate)) continue;
        await tasks.record(candidate.id).delete(txn);
        if (candidate.id == id) return;
        break;
      }
    }
  }

  static Future<bool> _isUnused(Transaction txn, Task task) async {
    if (!TaskRecurrence.isUntouched(task)) return false;
    if (await _store(SyncKind.taskTimer).record(task.id).exists(txn)) return false;
    final sessions = await _store(SyncKind.taskSession)
        .findFirst(txn, finder: Finder(filter: Filter.equals('taskId', task.id)));
    return sessions == null;
  }

  static T? _read<T extends StoredRecord>(JsonMap? body, T Function(Object? json) decode) {
    if (body == null) return null;
    try {
      return decode(body);
    } on FormatException {
      return null;
    }
  }

  /// Changes made while the clock here ran ahead would beat all later ones for
  /// as long as it was ahead. They count as made now.
  Future<void> _turnBackClocks(Transaction txn, DateTime serverTime) async {
    final limit = serverTime.add(tolerance).millisecondsSinceEpoch;
    for (final (kind, id, state) in await _log.states(txn)) {
      if (!state.isPending || state.version.millis <= limit || state.version.isPurge) continue;
      if (state.base != null && state.base!.millis > limit) continue;
      final version = RecordVersion.after(state.base, at: serverTime, device: state.version.device);
      await _log.setState(txn, kind, id, RecordState(version, state.base));
    }
  }

  /// Clearing out an owner here takes along what belongs to it. When the owner
  /// was brought back elsewhere before, the account still has that. This forgets
  /// that it was ever here and returns whether there was any, so that it is
  /// pulled anew.
  Future<bool> forgetLostClearOuts(Transaction txn) async {
    var found = false;
    for (final (kind, id, state) in await _log.states(txn)) {
      final owner = state.clearedWith;
      if (owner == null || !state.isPending || state.base == null) continue;
      if (!await ChangeLog.hasLiveOwner(txn, kind, <String, Object?>{kind.ownerKey!: owner})) {
        continue;
      }
      await _log.setState(txn, kind, id, null);
      found = true;
    }
    return found;
  }
}
