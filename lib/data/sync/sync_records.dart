import 'package:sembast/sembast.dart';

import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import '../../domain/export/export_codec.dart';
import '../../domain/models/json.dart';
import '../../domain/notes/note.dart';
import '../../domain/sync/record_version.dart';
import '../../domain/sync/shared_settings.dart';
import '../../domain/sync/sync_kind.dart';
import 'change_log.dart';
import 'remote_store.dart';
import 'sync_settling.dart';

/// A copy that lost a conflict. It is kept on the device that settled it, for
/// [SyncRecords.keepLosersFor], so that no conflict destroys work silently.
class LosingCopy {
  /// Creates a copy.
  const LosingCopy({required this.kind, required this.id, required this.at, required this.body});

  /// The kind of the record.
  final SyncKind kind;

  /// The key of the record.
  final String id;

  /// When the conflict was settled.
  final DateTime at;

  /// The record as it was in the losing copy.
  final JsonMap body;
}

/// What taking in changes did.
class TakenChanges {
  /// How many records changed here.
  int changed = 0;

  /// How many conflicts were settled.
  int conflicts = 0;

  /// The records in the account that cannot be read, as `kind/id`. They are
  /// left alone on both sides.
  final Set<String> unreadable = <String>{};

  /// The settings of the account, when they changed.
  SharedSettings? settings;
}

/// The local half of the sync: takes in what the account sends, by the rule of
/// `docs/sync-design.md`, and tells what is to be sent.
///
/// Every method is one transaction, so an app killed at any point goes on from
/// a whole state. None of them waits for the network.
class SyncRecords {
  /// Works on the database behind [_log].
  SyncRecords(this._log, {required this._clock});

  final ChangeLog _log;
  final Clock _clock;
  late final SyncSettling _settling = SyncSettling(_log, clock: _clock);

  /// How long losing copies are kept.
  static const Duration keepLosersFor = Duration(days: 30);

  static final RecordRef<String, Map<String, Object?>> _account = stringMapStoreFactory
      .store('syncState')
      .record('account');
  static final StoreRef<int, Map<String, Object?>> _losers = intMapStoreFactory.store('syncLosers');
  static final StoreRef<String, Map<String, Object?>> _pictures = stringMapStoreFactory.store(
    'syncPictures',
  );

  Database get _db => _log.database;

  /// Ties this device to [accountId] and notes the records written before there
  /// was a log. Throws a [SyncOtherAccountException] when it is tied to another.
  Future<void> begin(String accountId) => _db.transaction((txn) async {
    final known = await _account.get(txn);
    if (known != null && known['id'] != accountId) throw const SyncOtherAccountException();
    // What a former version could not read may be readable now: start over.
    if (known == null || known['schema'] != ExportCodec.schemaVersion) {
      await _account.put(txn, <String, Object?>{
        'id': accountId,
        'cursor': null,
        'schema': ExportCodec.schemaVersion,
      });
    }
    await _moveOldTimer(txn, SyncKind.timer);
    await _moveOldTimer(txn, SyncKind.taskTimer);
    final noted = <(SyncKind, String)>{
      for (final (kind, id, _) in await _log.states(txn)) (kind, id),
    };
    for (final kind in SyncKind.values) {
      for (final record in await ChangeLog.storeOf(kind).find(txn)) {
        if (record.key == ChangeLog.oldTimerKey || noted.contains((kind, record.key))) continue;
        final version = await _log.versionOf(txn, record.value);
        await _log.setState(txn, kind, record.key, RecordState(version, null));
      }
    }
    final cutoff = _clock.now().toUtc().subtract(keepLosersFor);
    await _losers.delete(txn, finder: Finder(filter: Filter.lessThan('at', instantToJson(cutoff))));
  });

  /// The only timer of the first versions lies under a key of its own.
  static Future<void> _moveOldTimer(Transaction txn, SyncKind kind) async {
    final store = ChangeLog.storeOf(kind);
    final old = store.record(ChangeLog.oldTimerKey);
    final body = await old.get(txn);
    if (body == null) return;
    final subject = body[kind.idKey];
    if (subject is String && _isReadable(kind, subject, body)) {
      if (!await store.record(subject).exists(txn)) await store.record(subject).put(txn, body);
      await old.delete(txn);
    }
  }

  /// The account this device is tied to, or `null`.
  Future<String?> accountId() async => (await _account.get(_db))?['id'] as String?;

  /// Notes that a sync went through [at] this moment.
  Future<void> finished(DateTime at) => _db.transaction(
    (txn) => _account.update(txn, <String, Object?>{'syncedAt': instantToJson(at)}),
  );

  /// When the last sync went through, or `null`.
  Future<DateTime?> syncedAt() async =>
      DateTime.tryParse('${(await _account.get(_db))?['syncedAt']}');

  /// Unties this device from its account. All data stays; the next account it
  /// is tied to receives all of it.
  Future<void> forgetAccount() => _db.transaction((txn) async {
    await _account.delete(txn);
    await _pictures.delete(txn);
    for (final (kind, id, state) in await _log.states(txn)) {
      await _log.setState(txn, kind, id, RecordState(state.version, null));
    }
  });

  /// Where to pull from.
  Future<String?> cursor() async => (await _account.get(_db))?['cursor'] as String?;

  /// Notes the settings that all devices share, as they are here now.
  ///
  /// The first time, they get the lowest version there is: a device that signs
  /// in takes the settings of the account and does not set them.
  Future<void> noteSettings({required int dayStartHour}) => _db.transaction((txn) async {
    final record = ChangeLog.storeOf(SyncKind.sharedSettings).record(SharedSettings.onlyId);
    final stored = await record.get(txn);
    if (stored == null && dayStartHour == LogicalDay.defaultStartHour) return;
    if (stored?['dayStartHour'] == dayStartHour) return;
    final at = stored == null ? DateTime.utc(1970) : _clock.now();
    final settings = SharedSettings(dayStartHour: dayStartHour, createdAt: at, updatedAt: at);
    await record.put(txn, settings.toJson());
  });

  /// Takes in [changes] of the account and, with them, the [cursor] after them.
  ///
  /// Throws a [SyncNeedsUpdateException], and changes nothing, when one was
  /// written by a newer version of the app.
  Future<TakenChanges> take(List<RemoteChange> changes, {String? cursor}) {
    for (final change in changes) {
      if (change.schema > ExportCodec.schemaVersion || SyncKind.named(change.kind) == null) {
        throw const SyncNeedsUpdateException();
      }
    }
    return _log.silently((txn) async {
      final taken = TakenChanges();
      for (final change in changes) {
        await _take(txn, change, taken);
      }
      if (cursor != null) await _account.update(txn, <String, Object?>{'cursor': cursor});
      return taken;
    });
  }

  static bool _isReadable(SyncKind kind, String id, JsonMap body) {
    try {
      kind.decode(body);
      return body[kind.idKey] == id;
    } on FormatException {
      return false;
    }
  }

  static RecordVersion? _versionIn(RemoteChange change) {
    try {
      return RecordVersion.parse(change.version);
    } on FormatException {
      return null;
    }
  }

  Future<void> _take(Transaction txn, RemoteChange change, TakenChanges taken) async {
    final kind = SyncKind.named(change.kind)!;
    final id = change.id;
    final theirs = _versionIn(change);
    final body = change.body;
    if (theirs == null || (body != null && !_isReadable(kind, id, body))) {
      taken.unreadable.add('${change.kind}/$id');
      return;
    }

    final ours = await ChangeLog.storeOf(kind).record(id).get(txn);
    final state =
        await _log.stateOf(txn, kind, id) ??
        (ours == null ? null : RecordState(await _log.versionOf(txn, ours), null));

    Future<void> settle(RecordVersion version) =>
        _log.setState(txn, kind, id, RecordState(version, theirs));

    // The change itself: it replaces what is here.
    Future<void> adopt() async {
      await settle(theirs);
      if (sameJson(ours, body)) return;
      taken.changed++;
      final record = ChangeLog.storeOf(kind).record(id);
      if (body == null) {
        await record.delete(txn);
      } else {
        await record.put(txn, body);
        await _onAdopted(txn, kind, body, taken);
      }
    }

    if (state == null) return adopt();
    final mine = state.version;
    if (theirs == mine || theirs == state.base) {
      if (state.base != theirs) await settle(theirs);
      return;
    }
    // Cleared out elsewhere along with its owner, which was brought back here in
    // the meantime: it is needed again.
    if (theirs.isPurge &&
        mine == theirs.unpurged &&
        ours != null &&
        ours['deletedAt'] == null &&
        await ChangeLog.hasLiveOwner(txn, kind, ours)) {
      return settle(RecordVersion.after(theirs, at: _clock.now(), device: await _log.device(txn)));
    }
    if (!state.isPending) {
      // The account never goes back to an earlier version.
      if (theirs > mine) await adopt();
      return;
    }
    if (sameJson(ours, body)) return settle(theirs);

    // Both sides changed it.
    var weWin = mine > theirs;
    var version = mine;
    // Settings from before the first sync give way to those of the account.
    if (kind == SyncKind.sharedSettings && state.base == null) weWin = false;
    if (kind.isTimer && ours != null && body != null && ours['id'] != body['id']) {
      weWin = await _settling.keepsFirstTimer(txn, kind, ours: ours, theirs: body);
      if (weWin && theirs > mine) {
        version = RecordVersion.after(theirs, at: _clock.now(), device: await _log.device(txn));
      }
    }
    taken.conflicts++;
    final loser = weWin ? body : ours;
    if (loser != null && loser['deletedAt'] == null && kind != SyncKind.sharedSettings) {
      await _losers.add(txn, <String, Object?>{
        'kind': kind.store,
        'id': id,
        'at': instantToJson(_clock.now()),
        'body': loser,
      });
    }
    if (weWin) {
      await settle(version);
    } else {
      await adopt();
    }
  }

  Future<void> _onAdopted(Transaction txn, SyncKind kind, JsonMap body, TakenChanges taken) async {
    if (kind == SyncKind.note) {
      for (final id in Note.fromJson(body).document.imageIds) {
        await _pictures.record(id).put(txn, const <String, Object?>{'state': 'wanted'});
      }
    } else if (kind == SyncKind.sharedSettings) {
      final settings = SharedSettings.fromJson(body);
      taken.settings = settings;
      // In the same step, or a restart would take the old hour here for a
      // change made after the account's.
      final stored = stringMapStoreFactory.store('settings').record('app');
      await stored.put(txn, <String, Object?>{
        ...?await stored.get(txn),
        'dayStartHour': settings.dayStartHour,
      });
    }
  }

  /// Settles what only shows once everything was pulled; see [SyncSettling].
  /// Returns `false` when the account has to be pulled anew from the start.
  Future<bool> settle({required DateTime serverTime}) => _db.transaction((txn) async {
    await _settling.settle(txn, serverTime: serverTime);
    if (!await _settling.forgetLostClearOuts(txn)) return true;
    await _account.update(txn, <String, Object?>{'cursor': null});
    return false;
  });

  /// The changes the account does not have, owners first.
  Future<List<RemotePush>> pending() => _db.transaction((txn) async {
    final pending = <RemotePush>[];
    for (final (kind, id, state) in await _log.states(txn)) {
      if (!state.isPending) continue;
      final body = await ChangeLog.storeOf(kind).record(id).get(txn);
      if (body == null && state.base == null) {
        // Came and went without the account ever hearing of it.
        await _log.setState(txn, kind, id, null);
        continue;
      }
      // A record this version cannot read is nothing to pass on.
      if (body != null && !_isReadable(kind, id, body)) continue;
      pending.add(
        RemotePush(
          RemoteChange(
            kind: kind.store,
            id: id,
            version: '${state.version}',
            schema: ExportCodec.schemaVersion,
            body: body,
          ),
          base: state.base?.toString(),
        ),
      );
    }
    return pending;
  });

  /// Notes that the account has taken [sent] in. What was changed again in the
  /// meantime goes on waiting.
  Future<void> confirm(Iterable<RemotePush> sent) => _db.transaction((txn) async {
    for (final push in sent) {
      final kind = SyncKind.named(push.change.kind)!;
      final state = await _log.stateOf(txn, kind, push.change.id);
      if (state == null) continue;
      final base = RecordVersion.parse(push.change.version);
      await _log.setState(txn, kind, push.change.id, RecordState(state.version, base));
    }
  });

  /// Whether anything waits to be sent.
  Future<bool> hasPending() async => (await _log.states(_db)).any((record) => record.$3.isPending);

  /// The pictures named by [ids] that the account may lack.
  Future<Set<String>> picturesToSend(Set<String> ids) async => <String>{
    for (final id in ids)
      if ((await _pictures.record(id).get(_db))?['state'] != 'sent') id,
  };

  /// The pictures of notes that came from the account.
  Future<Set<String>> picturesWanted() async => <String>{
    for (final record in await _pictures.find(
      _db,
      finder: Finder(filter: Filter.equals('state', 'wanted')),
    ))
      record.key,
  };

  /// Notes that the account has the picture [id].
  Future<void> pictureSent(String id) =>
      _pictures.record(id).put(_db, const <String, Object?>{'state': 'sent'});

  /// Notes that the picture [id] need not be asked for any more.
  Future<void> pictureArrived(String id) => _pictures.record(id).delete(_db);

  /// The copies that lost a conflict on this device, the latest first.
  Future<List<LosingCopy>> losingCopies() async {
    final copies = <LosingCopy>[
      for (final record in await _losers.find(_db))
        if (SyncKind.named('${record.value['kind']}') case final kind?)
          LosingCopy(
            kind: kind,
            id: record.value['id']! as String,
            at: DateTime.parse(record.value['at']! as String),
            body: record.value['body']! as JsonMap,
          ),
    ];
    return copies.reversed.toList();
  }
}
