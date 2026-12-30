import 'dart:typed_data';

import '../../domain/models/json.dart';

/// One record as the account holds it.
class RemoteChange {
  /// Creates a change.
  const RemoteChange({
    required this.kind,
    required this.id,
    required this.version,
    required this.schema,
    required this.body,
  });

  /// The name of the kind, `SyncKind.store`.
  final String kind;

  /// The key of the record within its kind.
  final String id;

  /// The version, a `RecordVersion` as text. The account only compares it for
  /// equality.
  final String version;

  /// The `ExportCodec.schemaVersion` of the app that wrote [body].
  final int schema;

  /// The record, or `null` once it is gone for good.
  final JsonMap? body;
}

/// A change to send, with the version it was made on.
class RemotePush {
  /// Creates a change to send.
  const RemotePush(this.change, {required this.base});

  /// The record as this device has it.
  final RemoteChange change;

  /// The version this device last saw in the account, or `null` for none.
  final String? base;
}

/// A part of the changes since a cursor.
class RemotePage {
  /// Creates a page.
  const RemotePage({
    required this.changes,
    required this.cursor,
    required this.hasMore,
    required this.serverTime,
  });

  /// The changed records as they are now, in the order they were taken in.
  final List<RemoteChange> changes;

  /// Where the next pull goes on.
  final String cursor;

  /// Whether there is more to pull already.
  final bool hasMore;

  /// The time of the service, which shows a clock here that runs ahead.
  final DateTime serverTime;
}

/// The account's data in the cloud, as the sync engine needs it. An adapter to a
/// service implements it; `docs/sync-design.md` says what it has to guarantee.
///
/// Every method throws when it did not succeed. A call may then have had its
/// effect all the same, and is made again later.
abstract interface class RemoteStore {
  /// Names the account. Stable, and different for every account.
  String get accountId;

  /// The records changed since [cursor], or all of them for `null`.
  ///
  /// * A record appears once, as it is now, also when this device changed it.
  /// * A change taken in later never gets a place before a cursor that was
  ///   already handed out.
  /// * Changes of one push keep their order.
  Future<RemotePage> pull({required String? cursor, required int limit});

  /// Takes in each of [changes] whose record is still at its `base`, is not
  /// there, or is already at the version being sent. Returns the others, as the
  /// account has them.
  Future<List<RemoteChange>> push(List<RemotePush> changes);

  /// Keeps [bytes] as the picture [id]. The bytes of an id never change, so
  /// one that is there may stay.
  Future<void> putPicture(String id, Uint8List bytes);

  /// The picture [id], or `null` when there is none.
  Future<Uint8List?> getPicture(String id);
}

/// Thrown when the account holds records of a newer version of the app. Nothing
/// has been changed; the user has to update.
class SyncNeedsUpdateException implements Exception {
  /// Creates the error.
  const SyncNeedsUpdateException();

  @override
  String toString() => 'SyncNeedsUpdateException: the account was used by a newer app';
}

/// Thrown when this device's data was synced with another account before. The
/// two must not be mixed without asking; `SyncEngine.forgetAccount` allows it.
class SyncOtherAccountException implements Exception {
  /// Creates the error.
  const SyncOtherAccountException();

  @override
  String toString() => 'SyncOtherAccountException: the data here belongs to another account';
}
