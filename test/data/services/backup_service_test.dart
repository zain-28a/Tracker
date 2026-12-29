import 'package:disciline/domain/export/csv_export.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';

void main() {
  late DataHarness from;
  late DataHarness to;

  setUp(() async {
    from = await DataHarness.open();
    to = await DataHarness.open();
    final category = await from.services.categoryService.create('صحة');
    final tracker = await from.addTracker();
    await from.services.trackerService.save(tracker.copyWith(categoryId: category.id));
    await from.logHours(2);
    final gone = await from.logHours(3);
    await from.services.entryService.delete(gone.id);
    await from.services.timerService.start('t');
  });
  tearDown(() async {
    await from.repositories.close();
    await to.repositories.close();
  });

  test('export, then import on an empty device, gives equal data', () async {
    final settings = from.services.settings.value.toMap();
    final text = await from.services.backupService.exportJson(settings: settings);
    final summary = await to.services.backupService.importJson(text);
    expect((summary.added, summary.updated, summary.kept), (4, 0, 0));
    expect(summary.settings, settings);
    expect(
      await to.services.backupService.bundle(settings: settings),
      await from.services.backupService.bundle(settings: settings),
    );
  });

  test('importing the same file twice changes nothing', () async {
    final text = await from.services.backupService.exportJson();
    await to.services.backupService.importJson(text);
    final again = await to.services.backupService.importJson(text);
    expect(again.changedAnything, isFalse);
    expect(again.kept, 4);
  });

  test('the newer copy wins, here or in the file', () async {
    final text = await from.services.backupService.exportJson();
    final tracker = (await from.repositories.trackers.get('t'))!;
    from.goTo(11);
    await from.services.trackerService.save(tracker.copyWith(name: 'Newer here'));
    await from.services.backupService.importJson(text);
    expect((await from.repositories.trackers.get('t'))!.name, 'Newer here');

    await to.services.backupService.importJson(text);
    await to.services.backupService.importJson(await from.services.backupService.exportJson());
    expect((await to.repositories.trackers.get('t'))!.name, 'Newer here');
  });

  test('a bad file writes nothing', () async {
    final text = await from.services.backupService.exportJson();
    await expectLater(
      to.services.backupService.importJson(text.replaceFirst('"day": "2026', '"day": "x')),
      throwsA(isA<ImportException>()),
    );
    expect(await to.repositories.trackers.all(includeDeleted: true), isEmpty);
  });

  test('entries whose tracker is nowhere are left out and counted', () async {
    final bundle = await from.services.backupService.bundle();
    final text = ExportCodec.encode(bundle).replaceFirst('"trackerId": "t"', '"trackerId": "x"');
    final summary = await to.services.backupService.importJson(text);
    expect(summary.orphanEntries, 1);
    expect(await to.repositories.entries.all(includeDeleted: true), hasLength(1));
  });

  test('a timer is not taken for a tracker deleted here, nor over its own', () async {
    final text = await from.services.backupService.exportJson();
    from.goTo(11);
    await from.services.trackerService.delete('t');
    await from.services.backupService.importJson(text);
    expect(await from.repositories.timers.all(), isEmpty);

    to.goTo(9);
    await to.addTracker(id: 'mine');
    final mine = await to.services.timerService.start('mine');
    await to.services.backupService.importJson(text);
    expect(await to.repositories.timers.of('mine'), mine);
    final taken = await to.repositories.timers.of('t');
    expect(taken, isNotNull, reason: 'timers of other trackers go on beside it');

    await to.services.timerService.pause('t');
    await to.services.backupService.importJson(text);
    expect((await to.repositories.timers.of('t'))!.isPaused, isTrue);

    // Finished here meanwhile: the file does not start it again.
    await to.services.timerService.finish('t');
    await to.services.backupService.importJson(text);
    expect(await to.repositories.timers.of('t'), isNull);
  });

  test('CSV holds live entries only', () async {
    final text = String.fromCharCodes(await from.services.backupService.exportCsv());
    final lines = text.trim().split('\r\n');
    expect(lines, hasLength(2));
    expect(lines.first, endsWith(CsvExport.columns.join(',')));
    expect(lines.last, contains(',7200,'));
  });

  group('two devices that logged the same day', () {
    Future<Entry> log(DataHarness on, String id, int hours) => on.services.entryService.log(
      id: id,
      trackerId: 'once',
      values: <String, FieldValue>{'f': DurationValue(Duration(hours: hours))},
    );
    Future<List<String>> live(DataHarness on) async => <String>[
      for (final entry in await on.repositories.entries.forTracker('once')) entry.id,
    ];

    Future<void> logOnBoth(EntryMode mode) async {
      await from.addTracker(id: 'once', entryMode: mode);
      await to.addTracker(id: 'once', entryMode: mode);
      await log(from, 'older', 7);
      to.clock.advance(const Duration(minutes: 5));
      await log(to, 'newer', 8);
    }

    test('"once a day" keeps the latest, whichever side it is on', () async {
      await logOnBoth(EntryMode.once);
      final older = await from.services.backupService.exportJson();
      final newer = await to.services.backupService.exportJson();
      await from.services.backupService.importJson(newer);
      await to.services.backupService.importJson(older);
      expect(await live(from), <String>['newer']);
      expect(await live(to), <String>['newer']);
      expect((await from.repositories.entries.get('older'))!.isDeleted, isTrue);
    });

    test('"many a day" keeps both', () async {
      await logOnBoth(EntryMode.many);
      await from.services.backupService.importJson(await to.services.backupService.exportJson());
      expect(await live(from), unorderedEquals(<String>['older', 'newer']));
    });

    test('a day that held several entries before "once" comes back whole', () async {
      final tracker = await from.addTracker(id: 'once');
      await log(from, 'a', 1);
      await log(from, 'b', 2);
      await from.services.trackerService.save(tracker.copyWith(entryMode: EntryMode.once));
      await to.services.backupService.importJson(await from.services.backupService.exportJson());
      expect(await live(to), unorderedEquals(<String>['a', 'b']));
    });
  });

  test('an edit made during an import is not overwritten by it', () async {
    final entry = await from.logHours(1);
    from.clock.advance(const Duration(minutes: 1));
    Map<String, FieldValue> hours(int n) => <String, FieldValue>{
      'f': DurationValue(Duration(hours: n)),
    };
    await from.services.entryService.update(entry.id, values: hours(2));
    final text = await from.services.backupService.exportJson();
    await from.repositories.entries.save(entry);
    from.clock.advance(const Duration(minutes: 1));
    await Future.wait(<Future<void>>[
      from.services.backupService.importJson(text),
      from.services.entryService.update(entry.id, values: hours(3)),
    ]);
    expect((await from.repositories.entries.get(entry.id))!.values, hours(3));
  });
}
