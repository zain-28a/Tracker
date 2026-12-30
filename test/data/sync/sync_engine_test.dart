// Two devices and an account: what is changed on one arrives on the other, and
// what is changed on both is settled by the rule in docs/sync-design.md.

import 'dart:typed_data';

import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/data/sync/remote_store.dart';
import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/sync/sync_kind.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import '../../support/fake_remote_store.dart';
import 'sync_harness.dart';

void main() {
  late Pair pair;
  late Device a;
  late Device b;
  setUp(() async {
    pair = await Pair.open();
    a = pair.a;
    b = pair.b;
  });

  double hours(Entry entry) => (entry.values['f']! as DurationValue).duration.inMinutes / 60;

  group('plain changes', () {
    test('every kind of record arrives whole, and nothing is sent twice', () async {
      final services = a.data.services;
      await services.categoryService.create('Study');
      await a.data.addTracker();
      await a.data.logHours(2);
      await services.entryService.markDaySkipped('t', dec(9));
      await services.timerService.start('t');
      final list = await services.tasks.lists.create(name: 'Home', color: 1);
      final task = await services.tasks.tasks.save(
        services.tasks.tasks.draft(title: 'Essay').copyWith(listId: list.id),
      );
      await services.tasks.timers.start(task.id);
      a.data.clock.advance(const Duration(minutes: 5));
      await services.tasks.timers.finish(task.id);
      await services.tasks.timers.start(task.id);
      final series = await services.appointments.create(
        AppointmentDetails(
          title: 'Class',
          color: 1,
          time: TimedSpan(WallDateTime(dec(11), 540), WallDateTime(dec(11), 600)),
        ),
        recurrence: const Recurrence(unit: RecurrenceUnit.day),
      );
      await a.data.repositories.agenda.saveTogether(
        exceptions: <AppointmentException>[
          AppointmentException(
            id: 'x',
            seriesId: series.id,
            date: dec(12),
            createdAt: fixtureInstant,
            updatedAt: fixtureInstant,
          ),
        ],
      );
      final folder = await services.noteFolders.create('Ideas');
      await services.notes.save(services.notes.draft(folderId: folder.id).copyWith(title: 'One'));
      await services.weekReviews.write(dec(2), 'Good');
      await services.settings.update((s) => s.copyWith(dayStartHour: 4));

      final sent = await a.sync();
      expect(sent.sent, SyncKind.values.length + 1, reason: 'one of each kind, and two entries');
      final got = await b.sync();
      expect(got.received, sent.sent);
      expect(got.sent, 0);
      expect((await a.sync()).received, 0);
      await pair.expectSame();
      expect(await b.contents(), await a.contents());
      expect(
        <String>{for (final key in (await b.contents()).keys) key.split('/').first},
        <String>{for (final kind in SyncKind.values) kind.store},
      );
      expect(b.data.services.settings.value.dayStartHour, 4);
    });

    test('edits, deletes and restores follow, the purge too', () async {
      await a.data.addTracker();
      final entry = await a.data.logHours(2);
      await pair.settle();
      pair.goTo(10, 13);
      await b.data.services.entryService.delete(entry.id);
      await pair.settle();
      expect((await a.data.repositories.entries.get(entry.id))!.isDeleted, isTrue);
      await a.data.services.entryService.restore(entry.id);
      await pair.settle();
      expect((await b.data.repositories.entries.get(entry.id))!.isDeleted, isFalse);

      await b.data.services.trackerService.delete('t');
      await pair.settle();
      a.data.clock.advance(const Duration(days: 31));
      await a.data.services.purgeExpired();
      await pair.settle();
      expect(await b.contents(), isEmpty);
      expect(pair.account.contents.values, everyElement(isNull));
    });

    test('small pages give the same', () async {
      await a.data.addTracker();
      for (var i = 0; i < 25; i++) {
        await a.data.logHours(1);
      }
      await a.sync();
      final slow = Device.over(b.data, pair.account, pageSize: 3);
      await slow.sync();
      expect(await b.contents(), await a.contents());
      expect(slow.remote.calls.where((call) => call == 'pull').length, 9);
    });

    test('what was made and removed before a sync is never sent', () async {
      await a.data.addTracker();
      await a.data.services.timerService.start('t');
      await a.data.services.timerService.discard('t');
      await a.sync();
      expect(pair.account.contents.keys, <String>['trackers/t']);
    });

    test('a change made during the sync waits for the next one', () async {
      await a.data.addTracker();
      a.remote.beforePush = () => a.data.logHours(3);
      await a.sync();
      expect(await a.engine.records.hasPending(), isTrue);
      await pair.settle();
      expect(await b.data.repositories.entries.all(), hasLength(1));
    });

    test('a record edited while it is being sent is sent again', () async {
      await a.data.addTracker();
      final entry = await a.data.logHours(1);
      a.remote.beforePush = () => a.data.services.entryService.update(
        entry.id,
        values: const <String, FieldValue>{'f': DurationValue(Duration(hours: 5))},
      );
      await a.sync();
      expect(await a.engine.records.hasPending(), isTrue);
      await pair.settle();
      expect(hours((await b.data.repositories.entries.get(entry.id))!), 5);
    });
  });

  group('conflicts', () {
    late Entry entry;
    setUp(() async {
      await a.data.addTracker();
      entry = await a.data.logHours(2);
      await pair.settle();
    });

    Future<void> edit(Device device, int value) => device.data.services.entryService.update(
      entry.id,
      values: <String, FieldValue>{'f': DurationValue(Duration(hours: value))},
    );
    Future<double> read(Device device) async =>
        hours((await device.data.repositories.entries.get(entry.id))!);

    test('the later change wins, whoever syncs first, and the other is kept', () async {
      for (final first in <Device>[a, b]) {
        pair.goTo(10, first == a ? 13 : 15);
        await edit(a, 3);
        pair.goTo(10, first == a ? 14 : 16);
        await edit(b, 4);
        final second = first == a ? b : a;
        await first.sync();
        final report = await second.sync();
        expect(report.conflicts, 1);
        final loser = (await second.engine.records.losingCopies()).first;
        expect(loser.id, entry.id);
        expect(Entry.fromJson(loser.body).values['f'], const DurationValue(Duration(hours: 3)));
        await pair.settle();
        expect(await read(a), 4);
      }
    });

    test('an edit made after a deletion elsewhere brings the record back', () async {
      pair.goTo(10, 13);
      await a.data.services.entryService.delete(entry.id);
      pair.goTo(10, 14);
      await edit(b, 7);
      await pair.settle();
      expect(await read(a), 7);
      expect((await a.data.repositories.entries.get(entry.id))!.isDeleted, isFalse);
    });

    test('a clock that runs behind does not lose what was changed on top', () async {
      pair.goTo(10, 13);
      await edit(a, 3);
      await pair.settle();
      b.data.goTo(1);
      await edit(b, 9);
      await pair.settle();
      expect(await read(a), 9);
    });

    test('a clock that runs ahead wins only until it syncs', () async {
      b.data.clock.time = DateTime(2031);
      await edit(b, 9);
      await b.sync();
      pair.goTo(10, 13);
      // Apart from it, and later in truth.
      await edit(a, 3);
      await pair.settle();
      expect(await read(b), 3);
    });

    test('the same change on both sides is no conflict', () async {
      pair.goTo(10, 13);
      await edit(a, 3);
      await edit(b, 3);
      await a.sync();
      expect((await b.sync()).conflicts, 0);
      await pair.expectSame();
    });

    test('a device that is faster in the middle of a sync is not overwritten unseen', () async {
      pair.goTo(10, 13);
      await edit(a, 3);
      pair.goTo(10, 14);
      await edit(b, 4);
      a.remote.beforePush = () async => b.sync();
      final report = await a.sync();
      expect(report.conflicts, 1);
      expect(await read(a), 4);
      await pair.settle();
    });

    test('losing copies go after 30 days', () async {
      pair.goTo(10, 13);
      await edit(a, 3);
      await edit(b, 4);
      await a.sync();
      await b.sync();
      expect(await b.engine.records.losingCopies(), hasLength(1));
      b.data.clock.advance(const Duration(days: 31));
      await b.sync();
      expect(await b.engine.records.losingCopies(), isEmpty);
    });
  });

  group('scores', () {
    test('an entry keeps the rules it was logged under on either device', () async {
      await a.data.addTracker();
      await pair.settle();
      pair.goTo(11);
      final tracker = (await a.data.repositories.trackers.get('t'))!;
      await a.data.services.trackerService.save(tracker.copyWith(goal: const Goal.atLeast(3600)));
      final old = await b.data.logHours(2);
      final snapshot = old.snapshot;
      expect(snapshot!.goal, const Goal.atLeast(8 * 3600));
      await pair.settle();
      expect((await a.data.repositories.entries.get(old.id))!.snapshot, snapshot);
      expect((await b.data.repositories.trackers.get('t'))!.goal, const Goal.atLeast(3600));
      expect((await b.data.repositories.trackers.get('t'))!.history, hasLength(2));
    });

    test('a day logged on both devices of a once-a-day tracker is kept once', () async {
      await a.data.addTracker(entryMode: EntryMode.once);
      await pair.settle();
      await a.data.logHours(2);
      pair.goTo(10, 13);
      await b.data.logHours(5);
      await pair.settle();
      final live = await a.data.repositories.entries.all();
      expect(hours(live.single), 5);
      expect(await a.data.repositories.entries.all(includeDeleted: true), hasLength(2));
    });

    test('days that hold several entries from before "once a day" stay whole', () async {
      await a.data.addTracker();
      await a.data.logHours(1);
      await a.data.logHours(2);
      final tracker = (await a.data.repositories.trackers.get('t'))!;
      await a.data.services.trackerService.save(tracker.copyWith(entryMode: EntryMode.once));
      await pair.settle();
      expect(await b.data.repositories.entries.all(), hasLength(2));
    });
  });

  group('timers', () {
    setUp(() async {
      await a.data.addTracker();
      await pair.settle();
    });

    test('started here, paused and finished there', () async {
      await a.data.services.timerService.start('t');
      await pair.settle();
      pair.goTo(10, 12, 30);
      await b.data.services.timerService.pause('t');
      await pair.settle();
      expect((await a.data.repositories.timers.all()).single.isPaused, isTrue);
      await b.data.services.timerService.finish('t');
      await pair.settle();
      expect(await a.data.repositories.timers.all(), isEmpty);
      expect(hours((await a.data.repositories.entries.all()).single), 0.5);
    });

    test('finished on both devices apart counts once', () async {
      await a.data.services.timerService.start('t');
      await pair.settle();
      pair.goTo(10, 13);
      await a.data.services.timerService.finish('t');
      pair.goTo(10, 14);
      await b.data.services.timerService.finish('t');
      await pair.settle();
      expect(hours((await a.data.repositories.entries.all()).single), 2);
    });

    test('finished on one, paused later on the other, does not come back', () async {
      await a.data.services.timerService.start('t');
      await pair.settle();
      pair.goTo(10, 13);
      await a.data.services.timerService.finish('t');
      pair.goTo(10, 14);
      await b.data.services.timerService.pause('t');
      for (final first in <Device>[b, a]) {
        await first.sync();
      }
      await pair.settle();
      expect(await a.data.repositories.timers.all(), isEmpty);
      expect(await a.data.repositories.entries.all(), hasLength(1));
    });

    test('of two started apart the first one goes on', () async {
      for (final firstToSync in <Device>[a, b]) {
        pair.goTo(10, 13);
        final first = await a.data.services.timerService.start('t');
        pair.goTo(10, 14);
        await b.data.services.timerService.start('t');
        await firstToSync.sync();
        await pair.settle();
        expect((await b.data.repositories.timers.all()).single, first);
        await a.data.services.timerService.discard('t');
        await pair.settle();
      }
    });

    test('a new timer is not displaced by the finished one before it', () async {
      final old = await a.data.services.timerService.start('t');
      await pair.settle();
      pair.goTo(10, 13);
      await b.data.services.timerService.finish('t');
      final next = await b.data.services.timerService.start('t');
      pair.goTo(10, 14);
      await a.data.services.timerService.pause('t');
      await a.sync();
      await pair.settle();
      expect((await a.data.repositories.timers.all()).single.id, next.id);
      expect((await a.data.repositories.entries.all()).single.id, old.id);
    });
  });

  test('a repeating task completed on both devices goes on once', () async {
    final tasks = a.data.services.tasks.tasks;
    final task = await tasks.save(
      tasks
          .draft(title: 'Water')
          .copyWith(
            workDate: TaskDate(dec(10)),
            recurrence: const Recurrence(unit: RecurrenceUnit.day),
          ),
    );
    await pair.settle();
    await a.data.services.tasks.tasks.complete(<String>[task.id]);
    pair.goTo(11, 13);
    await b.data.services.tasks.tasks.complete(<String>[task.id]);
    await pair.settle();
    final open = (await a.data.repositories.tasks.tasks.all()).where((t) => t.isOpen);
    expect(open.single.workDate!.date, dec(12));
  });

  group('cleaning out', () {
    late Entry entry;
    setUp(() async {
      await a.data.addTracker();
      entry = await a.data.logHours(2);
      await pair.settle();
      await a.data.services.trackerService.delete('t');
      await pair.settle();
      // Brought back on b, which a has not heard of when it clears out.
      pair.goTo(11);
      await b.data.services.trackerService.restore('t');
      a.data.clock.advance(const Duration(days: 40));
    });

    Future<void> expectBack() async {
      await pair.settle();
      expect((await a.data.repositories.trackers.get('t'))!.isDeleted, isFalse);
      expect(await a.data.repositories.entries.get(entry.id), entry);
      expect(await b.data.repositories.entries.get(entry.id), entry);
    }

    test('never beats a tracker brought back elsewhere, sent before', () async {
      await b.sync();
      await a.data.services.purgeExpired();
      expect(await a.contents(), isEmpty);
      await a.sync();
      // Without any help from b.
      expect(await a.data.repositories.entries.get(entry.id), entry);
      await expectBack();
    });

    test('never beats a tracker brought back elsewhere, sent after', () async {
      await a.data.services.purgeExpired();
      await a.sync();
      expect(pair.account.contents.values, everyElement(isNull));
      await expectBack();
    });
  });

  group('first sign-in', () {
    test('two devices that both hold data end up with all of it', () async {
      await a.data.addTracker(id: 'x');
      await a.data.logHours(1, id: 'x');
      await b.data.addTracker(id: 'y');
      await b.data.logHours(2, id: 'y');
      await pair.settle();
      expect(await a.data.repositories.trackers.all(), hasLength(2));
      expect(await a.data.repositories.entries.all(), hasLength(2));
    });

    test('an old backup on a new device does not undo later changes', () async {
      await a.data.addTracker();
      final entry = await a.data.logHours(2);
      final backup = await a.data.services.backupService.exportJson();
      pair.goTo(20);
      await a.data.services.entryService.update(
        entry.id,
        values: const <String, FieldValue>{'f': DurationValue(Duration(hours: 6))},
      );
      await a.sync();
      pair.goTo(22);
      await b.data.services.backupService.importJson(backup);
      final report = await b.sync();
      expect(report.sent, 0);
      expect(hours((await b.data.repositories.entries.all()).single), 6);
      await pair.expectSame();
    });

    test('the settings of the account hold, and a later change travels', () async {
      await a.data.services.settings.update((s) => s.copyWith(dayStartHour: 3));
      await a.sync();
      late Device other;
      // Several, as the names of devices are random and must not matter.
      for (var i = 0; i < 8; i++) {
        other = await Device.open(
          pair.account,
          settings: const AppSettings(dayStartHour: 7, languageCode: 'ar'),
          ids: 'c-',
        );
        await other.sync();
        expect(other.data.services.settings.value.dayStartHour, 3);
      }
      expect(other.data.services.settings.value.languageCode, 'ar');
      await other.data.services.settings.update((s) => s.copyWith(dayStartHour: 6));
      await other.sync();
      await a.sync();
      expect(a.data.services.settings.value.dayStartHour, 6);
    });

    test('another account is refused until the first is forgotten', () async {
      await a.data.addTracker();
      await a.sync();
      final other = FakeRemoteStore(FakeAccount(pair.account.clock, id: 'other'));
      await expectLater(a.engine.sync(other), throwsA(isA<SyncOtherAccountException>()));
      expect(other.calls, isEmpty);
      await a.engine.forgetAccount();
      await a.engine.sync(other);
      expect(other.account.contents.keys, <String>['trackers/t']);
      // And back again, without a conflict.
      await a.engine.forgetAccount();
      expect((await a.sync()).conflicts, 0);
    });
  });

  group('import and export', () {
    test('a restored backup brings purged records back everywhere', () async {
      await a.data.addTracker();
      await a.data.logHours(2);
      final backup = await a.data.services.backupService.exportJson();
      await pair.settle();
      await a.data.services.trackerService.delete('t');
      pair.a.data.clock.advance(const Duration(days: 31));
      await a.data.services.purgeExpired();
      await pair.settle();
      expect(await b.contents(), isEmpty);
      await b.data.services.backupService.importJson(backup);
      await pair.settle();
      expect(await a.data.repositories.entries.all(), hasLength(1));
    });

    test('an export knows nothing of the sync', () async {
      await a.data.addTracker();
      final before = await a.data.services.backupService.exportJson();
      await a.sync();
      expect(await a.data.services.backupService.exportJson(), before);
      expect(ExportCodec.schemaVersion, 4);
    });
  });

  group('pictures', () {
    Future<void> writeNote(Device device, String image) async {
      await device.data.services.noteImages.write(image, Uint8List.fromList(<int>[1, 2, 3]));
      final notes = device.data.services.notes;
      await notes.save(
        notes.draft().copyWith(
          document: NoteDocument(<NoteBlock>[
            ImageBlock('b', imageId: image, width: 4, height: 3, share: 0.5),
          ]),
        ),
      );
    }

    test('go before their note and arrive with it', () async {
      await writeNote(a, 'picture');
      await a.sync();
      expect(a.remote.calls, <String>['pull', 'putPicture', 'push']);
      await b.sync();
      expect(await b.data.services.noteImages.read('picture'), <int>[1, 2, 3]);
      await b.sync();
      expect(b.remote.calls.where((call) => call == 'getPicture'), hasLength(1));
    });

    test('are asked for again after a failure, and when they were missing', () async {
      await writeNote(a, 'picture');
      await a.sync();
      b.remote.failure = (_, name) => name == 'getPicture' ? Failure.before : null;
      await expectLater(b.sync(), throwsA(isA<ConnectionLost>()));
      expect(await b.data.repositories.notes.all(), hasLength(1));
      b.remote.failure = null;
      final bytes = pair.account.pictures.remove('picture')!;
      expect((await b.sync()).missingPictures, 1);
      pair.account.pictures['picture'] = bytes;
      expect((await b.sync()).missingPictures, 0);
      expect(await b.data.services.noteImages.read('picture'), bytes);
    });
  });

  group('records this version cannot read', () {
    RemoteChange planted({int schema = ExportCodec.schemaVersion, String kind = 'trackers'}) =>
        RemoteChange(
          kind: kind,
          id: 'odd',
          version: '000001800000000-00000-z',
          schema: schema,
          body: const <String, Object?>{'id': 'odd', 'shape': 'unknown'},
        );

    test('of a newer app stop the sync before anything is changed', () async {
      await a.data.addTracker();
      for (final change in <RemoteChange>[planted(schema: 99), planted(kind: 'novelties')]) {
        final account = FakeAccount(pair.account.clock)..plant(change);
        await expectLater(
          Device.over(a.data, account).sync(),
          throwsA(isA<SyncNeedsUpdateException>()),
        );
        expect(account.contents, hasLength(1));
      }
      expect(await a.engine.records.cursor(), isNull);
    });

    test('that are damaged are passed over and left alone', () async {
      pair.account.plant(planted());
      await a.data.addTracker(id: 'odd');
      await a.data.addTracker();
      final report = await a.sync();
      expect(report.unreadable, <String>{'trackers/odd'});
      expect((pair.account.contents['trackers/odd']! as Map)['shape'], 'unknown');
      expect(pair.account.contents, contains('trackers/t'));
      expect(await a.data.repositories.trackers.get('odd'), isNotNull);
    });
  });

  test('a sync stopped at any call, before or after its effect, is made good', () async {
    Future<void> work(Device device, int seed) async {
      await device.data.addTracker(id: 't');
      await device.data.logHours(seed);
      await device.data.services.timerService.start('t');
      final notes = device.data.services.notes;
      await device.data.services.noteImages.write('p$seed', Uint8List.fromList(<int>[seed]));
      await notes.save(
        notes.draft().copyWith(
          document: NoteDocument(<NoteBlock>[
            ImageBlock('b', imageId: 'p$seed', width: 4, height: 3),
          ]),
        ),
      );
    }

    for (final how in Failure.values) {
      for (var at = 1; at <= 6; at++) {
        final pair = await Pair.open();
        await work(pair.a, 1);
        await work(pair.b, 2);
        await pair.a.sync();
        var failed = false;
        pair.b.remote.failure = (call, _) => call == at ? how : null;
        try {
          await pair.b.sync();
        } on ConnectionLost {
          failed = true;
        }
        pair.b.remote.failure = null;
        expect(failed, at <= pair.b.remote.calls.length);
        await pair.settle();
        expect(await pair.a.data.repositories.entries.all(), hasLength(2));
        expect(await pair.a.data.services.noteImages.ids(), <String>{'p1', 'p2'});
        expect(await pair.b.data.services.noteImages.ids(), <String>{'p1', 'p2'});
      }
    }
  });

  test('calls during a sync join it', () async {
    await a.data.addTracker();
    final first = a.sync();
    expect(identical(await a.sync(), await first), isTrue);
    expect(a.remote.calls.where((call) => call == 'push'), hasLength(1));
  });
}
