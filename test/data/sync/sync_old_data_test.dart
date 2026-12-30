// Databases and exports of every former version sync whole.

import 'dart:convert';
import 'dart:io';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/notes/note_image_store.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/data/sync/change_log.dart';
import 'package:disciline/data/sync/sync_engine.dart';
import 'package:disciline/domain/sync/sync_kind.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_io.dart';

import '../../support/fake_remote_store.dart';
import '../../support/test_app.dart';
import 'sync_harness.dart';

void main() {
  for (final version in <int>[1, 2, 3]) {
    test('a database of version $version opens as it was and reaches another device', () async {
      final folder = await Directory.systemTemp.createTemp('sync');
      addTearDown(() => folder.delete(recursive: true));
      final path = '${folder.path}/disciline.db';
      await File('test/fixtures/version$version.db').copy(path);
      final clock = FixedClock(DateTime.utc(2026, 12, 10, 15));
      final account = FakeAccount(clock);

      // What it holds before this version touches it. Live timers of the first
      // versions move from their one key to that of what they time.
      final raw = await databaseFactoryIo.openDatabase(path, mode: DatabaseMode.readOnly);
      final before = <String, Object?>{
        for (final kind in SyncKind.values)
          for (final record in await ChangeLog.storeOf(kind).find(raw))
            '${kind.store}/${record.key == ChangeLog.oldTimerKey ? record.value[kind.idKey] : record.key}':
                jsonDecode(jsonEncode(record.value)),
      };
      await raw.close();
      expect(before, isNotEmpty);

      Future<(SembastRepositories, SyncEngine)> open() async {
        final repositories = SembastRepositories(
          await databaseFactoryIo.openDatabase(path),
          clock: clock,
        );
        final services = testServices(clock: clock, repositories: repositories);
        return (
          repositories,
          SyncEngine(
            repositories: repositories,
            images: MemoryNoteImageStore(),
            settings: services.settings,
            clock: clock,
          ),
        );
      }

      var (repositories, engine) = await open();
      final sent = await engine.sync(FakeRemoteStore(account));
      expect(sent.sent, before.length);
      final other = await Device.open(account);
      await other.sync();
      expect(await other.contents(), before);
      await repositories.close();

      // Opened again, it knows that all of it is there.
      (repositories, engine) = await open();
      final again = await engine.sync(FakeRemoteStore(account));
      expect(again.sent, 0);
      expect(again.received, 0);
      await repositories.close();
    });

    test('an export of version $version imports and reaches another device', () async {
      final account = FakeAccount(FixedClock(DateTime.utc(2026, 12, 10, 15)));
      final first = await Device.open(account, ids: 'a-');
      final second = await Device.open(account, ids: 'b-');
      final text = await File('test/fixtures/version$version.json').readAsString();
      await first.data.services.backupService.importJson(text);
      await first.sync();
      await second.sync();
      expect(await second.contents(), await first.contents());
      final exported =
          jsonDecode(await second.data.services.backupService.exportJson()) as Map<String, Object?>;
      final source = jsonDecode(text) as Map<String, Object?>;
      for (final key in <String>['trackers', 'entries', 'tasks', 'notes', 'weekReviews']) {
        Set<String> ids(Object? list) => <String>{
          for (final record in list as List<Object?>? ?? const <Object?>[])
            '${(record! as Map<String, Object?>)['id']}',
        };
        expect(ids(exported[key]), containsAll(ids(source[key])), reason: key);
      }
    });
  }
}
