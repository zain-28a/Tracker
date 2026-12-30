// An account in memory, with the guarantees `RemoteStore` asks for, and a way to
// let calls fail before or after they had their effect.

import 'dart:convert';
import 'dart:typed_data';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sync/remote_store.dart';

/// A call that did not come back.
class ConnectionLost implements Exception {}

/// When a call to the account fails.
enum Failure {
  /// The account never hears of it.
  before,

  /// The account did it, and the answer was lost.
  after,
}

class _Row {
  _Row(this.kind, this.id, this.version, this.schema, this.body, this.place);

  final String kind;
  final String id;
  final String version;
  final int schema;
  // Text, as on a real wire: nothing is shared between devices by accident.
  final String? body;
  final int place;

  RemoteChange get change => RemoteChange(
    kind: kind,
    id: id,
    version: version,
    schema: schema,
    body: body == null ? null : jsonDecode(body!) as Map<String, Object?>,
  );
}

/// What the service keeps for one account.
class FakeAccount {
  /// Creates an empty account.
  FakeAccount(this.clock, {this.id = 'account'});

  /// The name of the account.
  final String id;

  /// The clock of the service.
  final FixedClock clock;

  final Map<String, _Row> _rows = <String, _Row>{};

  /// The pictures kept.
  final Map<String, Uint8List> pictures = <String, Uint8List>{};
  int _last = 0;

  /// Every record there is, as `kind/id`, with its body.
  Map<String, Object?> get contents => <String, Object?>{
    for (final row in _rows.values) '${row.kind}/${row.id}': row.change.body,
  };

  /// Puts a record in as some other app would.
  void plant(RemoteChange change) => _put(change);

  void _put(RemoteChange change) {
    _rows['${change.kind}/${change.id}'] = _Row(
      change.kind,
      change.id,
      change.version,
      change.schema,
      change.body == null ? null : jsonEncode(change.body),
      ++_last,
    );
  }
}

/// One device's access to a [FakeAccount].
class FakeRemoteStore implements RemoteStore {
  /// Connects to [account].
  FakeRemoteStore(this.account);

  /// The account.
  final FakeAccount account;

  /// Decides, for the number of a call and its name, whether it fails.
  Failure? Function(int call, String name)? failure;

  /// Runs before the push reaches the account: another device being faster.
  Future<void> Function()? beforePush;

  /// The names of the calls made so far.
  final List<String> calls = <String>[];

  Future<T> _call<T>(String name, T Function() action) async {
    calls.add(name);
    final fails = failure?.call(calls.length, name);
    if (fails == Failure.before) throw ConnectionLost();
    await Future<void>.delayed(Duration.zero);
    final result = action();
    if (fails == Failure.after) throw ConnectionLost();
    return result;
  }

  @override
  String get accountId => account.id;

  @override
  Future<RemotePage> pull({required String? cursor, required int limit}) => _call('pull', () {
    final from = cursor == null ? 0 : int.parse(cursor);
    final rows = account._rows.values.where((row) => row.place > from).toList()
      ..sort((a, b) => a.place.compareTo(b.place));
    final page = rows.take(limit).toList();
    return RemotePage(
      changes: <RemoteChange>[for (final row in page) row.change],
      cursor: '${page.isEmpty ? from : page.last.place}',
      hasMore: rows.length > page.length,
      serverTime: account.clock.now(),
    );
  });

  @override
  Future<List<RemoteChange>> push(List<RemotePush> changes) async {
    final race = beforePush;
    beforePush = null;
    await race?.call();
    return _call('push', () {
      final refused = <RemoteChange>[];
      for (final RemotePush(:change, :base) in changes) {
        final row = account._rows['${change.kind}/${change.id}'];
        if (row?.version == change.version) continue;
        if (row == null || row.version == base) {
          account._put(change);
        } else {
          refused.add(row.change);
        }
      }
      return refused;
    });
  }

  @override
  Future<void> putPicture(String id, Uint8List bytes) =>
      _call('putPicture', () => account.pictures.putIfAbsent(id, () => bytes));

  @override
  Future<Uint8List?> getPicture(String id) => _call('getPicture', () => account.pictures[id]);
}
