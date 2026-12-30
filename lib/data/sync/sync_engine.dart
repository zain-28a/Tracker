import 'dart:convert';
import 'dart:typed_data';

import '../../core/settings/settings_controller.dart';
import '../../core/time/clock.dart';
import '../../domain/notes/note.dart';
import '../../domain/sync/sync_kind.dart';
import '../notes/note_image_store.dart';
import '../sembast/sembast_repositories.dart';
import '../services/run_alone.dart';
import 'remote_store.dart';
import 'sync_records.dart';

/// What a sync did.
class SyncReport {
  /// How many records changed here.
  int received = 0;

  /// How many records the account took in.
  int sent = 0;

  /// How many records had been changed on both sides.
  int conflicts = 0;

  /// The records of the account that this version cannot read, as `kind/id`.
  final Set<String> unreadable = <String>{};

  /// Pictures that a note names and the account does not have.
  int missingPictures = 0;
}

/// Brings this device and an account to the same state.
///
/// A sync pulls everything first, settles conflicts here, and then sends. Each
/// step is safe to stop after and safe to repeat, so a sync that failed is
/// simply run again. The rule is in `docs/sync-design.md`.
class SyncEngine {
  /// Creates the engine.
  SyncEngine({
    required this._repositories,
    required this._images,
    required this._settings,
    required this._clock,
    this.pageSize = 500,
    this.maxPushBytes = 500000,
  }) : records = SyncRecords(_repositories.changeLog, clock: _clock);

  final SembastRepositories _repositories;
  final NoteImageStore _images;
  final SettingsController _settings;
  final Clock _clock;

  /// The local half.
  final SyncRecords records;

  /// How many records are pulled at a time.
  final int pageSize;

  /// How much is sent at a time. A larger record goes alone.
  final int maxPushBytes;

  static const int _maxPushRecords = 200;

  /// How often a sync starts over when another device sends at the same time.
  static const int _rounds = 5;

  Future<SyncReport>? _running;

  /// Syncs with [remote]. A call during a sync returns that one's result.
  ///
  /// Throws what [remote] throws, a [SyncOtherAccountException] when the data
  /// here belongs to another account, and a [SyncNeedsUpdateException] when the
  /// account was used by a newer version of the app.
  Future<SyncReport> sync(RemoteStore remote) =>
      _running ??= _sync(remote).whenComplete(() => _running = null);

  /// Unties the data here from its account, so that the next sync can be with
  /// another one, which then receives all of it.
  Future<void> forgetAccount() => records.forgetAccount();

  Future<T> _alone<T>(Future<T> Function() action) => runAlone(_repositories, action);

  Future<SyncReport> _sync(RemoteStore remote) async {
    final report = SyncReport();
    await _alone(() => records.begin(remote.accountId));
    for (var round = 0; round < _rounds; round++) {
      await _pullAll(remote, report);
      if (await _pushAll(remote, report)) break;
    }
    await _fetchPictures(remote, report);
    await records.finished(_clock.now());
    return report;
  }

  Future<void> _pullAll(RemoteStore remote, SyncReport report) async {
    while (true) {
      final page = await remote.pull(cursor: await records.cursor(), limit: pageSize);
      await _take(page.changes, report, cursor: page.cursor);
      if (page.hasMore) continue;
      if (await _alone(() => records.settle(serverTime: page.serverTime))) return;
    }
  }

  Future<TakenChanges> _take(List<RemoteChange> changes, SyncReport report, {String? cursor}) =>
      _alone(() async {
        final hour = _settings.value.dayStartHour;
        await records.noteSettings(dayStartHour: hour);
        final taken = await records.take(changes, cursor: cursor);
        report
          ..received += taken.changed
          ..conflicts += taken.conflicts
          ..unreadable.addAll(taken.unreadable);
        final settings = taken.settings;
        // Changed by the user this very moment: the next sync sends it.
        if (settings != null && _settings.value.dayStartHour == hour) {
          await _settings.update((s) => s.copyWith(dayStartHour: settings.dayStartHour));
        }
        return taken;
      });

  /// Sends what waits. Returns whether the account took all of it.
  Future<bool> _pushAll(RemoteStore remote, SyncReport report) async {
    var complete = true;
    for (final batch in _batches(await records.pending())) {
      await _sendPictures(remote, batch);
      final refused = await remote.push(batch);
      final keys = <String>{for (final change in refused) '${change.kind}/${change.id}'};
      final accepted = batch
          .where((push) => !keys.contains('${push.change.kind}/${push.change.id}'))
          .toList();
      await records.confirm(accepted);
      report.sent += accepted.length;
      if (refused.isEmpty) continue;
      // Another device was faster. What it sent wins or loses here as if it had
      // been pulled; nothing that is unreadable is ever overwritten.
      final taken = await _take(refused, report);
      if (taken.unreadable.length < refused.length) complete = false;
    }
    return complete;
  }

  Iterable<List<RemotePush>> _batches(List<RemotePush> all) sync* {
    var batch = <RemotePush>[];
    var bytes = 0;
    for (final push in all) {
      final size = utf8.encode(jsonEncode(push.change.body)).length;
      if (batch.isNotEmpty && (batch.length >= _maxPushRecords || bytes + size > maxPushBytes)) {
        yield batch;
        batch = <RemotePush>[];
        bytes = 0;
      }
      batch.add(push);
      bytes += size;
    }
    if (batch.isNotEmpty) yield batch;
  }

  /// The pictures go before the notes that name them, so no device ever gets a
  /// note whose pictures are still on their way.
  Future<void> _sendPictures(RemoteStore remote, List<RemotePush> batch) async {
    final named = <String>{
      for (final push in batch)
        if (push.change.kind == SyncKind.note.store && push.change.body != null)
          ...Note.fromJson(push.change.body).document.imageIds.where(NoteImageStore.isValidId),
    };
    for (final id in await records.picturesToSend(named)) {
      final bytes = await _images.read(id);
      if (bytes == null) continue;
      await remote.putPicture(id, bytes);
      await records.pictureSent(id);
    }
  }

  Future<void> _fetchPictures(RemoteStore remote, SyncReport report) async {
    final wanted = await records.picturesWanted();
    if (wanted.isEmpty) return;
    final here = await _images.ids();
    for (final id in wanted) {
      if (!here.contains(id) && NoteImageStore.isValidId(id)) {
        final Uint8List? bytes = await remote.getPicture(id);
        if (bytes == null) {
          // The device that has it may send it yet: asked for again next time.
          report.missingPictures++;
          continue;
        }
        await _images.write(id, bytes);
      }
      await records.pictureArrived(id);
    }
  }
}
