// What the released 1.1.0 left behind still opens: its database file, and its
// export. The export's version number 3 was also used by a trial of the notes
// with pictures, whose files open as well.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_io.dart' show databaseFactoryIo;

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../../support/test_app.dart';

Future<void> _expectWhole(SembastRepositories repositories) async {
  final source =
      jsonDecode(await File('test/fixtures/version3.json').readAsString()) as Map<String, Object?>;
  void same(String key, Iterable<JsonMap> stored, [String id = 'id']) {
    final written = <Object?, Object?>{
      for (final record in source[key]! as List<Object?>) (record! as JsonMap)[id]: record,
    };
    expect(
      <Object?, Object?>{for (final json in stored) json[id]: jsonDecode(jsonEncode(json))},
      written,
      reason: key,
    );
    expect(written, isNotEmpty, reason: key);
  }

  final tasks = repositories.tasks;
  same('trackers', (await repositories.trackers.all()).map((r) => r.toJson()));
  same('entries', (await repositories.entries.all()).map((r) => r.toJson()));
  same('tasks', (await tasks.tasks.all()).map((r) => r.toJson()));
  same('notes', (await repositories.notes.all()).map((r) => r.toJson()));
  same('weekReviews', (await repositories.weekReviews.all()).map((r) => r.toJson()));
  same('timers', (await repositories.timers.all()).map((r) => r.toJson()));
  same('taskTimers', (await tasks.timers.all()).map((r) => r.toJson()));
}

void main() {
  test('a database of the released version opens as it is and goes on', () async {
    final folder = await Directory.systemTemp.createTemp('version3');
    addTearDown(() => folder.delete(recursive: true));
    final file = await File('test/fixtures/version3.db').copy('${folder.path}/disciline.db');
    final repositories = SembastRepositories(await databaseFactoryIo.openDatabase(file.path));
    await _expectWhole(repositories);
    expect((await repositories.writtenReports.all()).single.first, LogicalDate(2026, 11, 29));
    final settings = await SettingsController.load(repositories.settings);
    expect(settings.value.languageCode, 'ar');
    expect(settings.value.introSeen, isTrue);
    expect(settings.value.celebratedStreaks, <String, int>{'study': dec(9).key});

    final app = testServices(
      clock: FixedClock(DateTime.utc(2026, 12, 10, 15)),
      repositories: repositories,
    );
    await app.purgeExpired();
    await _expectWhole(repositories);
    expect(await app.reports.open(ReportKind.week, dec(2)), isNotNull);
    expect(await app.timerService.finish('sport'), isNotNull);
    expect((await repositories.timers.all()).single.trackerId, 'study');
    await repositories.close();
  });

  test('an export of the released version imports whole', () async {
    final h = await DataHarness.open();
    final text = await File('test/fixtures/version3.json').readAsString();
    expect((jsonDecode(text) as JsonMap)['schemaVersion'], 3);
    final summary = await h.services.backupService.importJson(text);
    expect(summary.settings!['dayStartHour'], 4);
    await _expectWhole(h.repositories);
    expect((await h.services.backupService.importJson(text)).changedAnything, isFalse);

    // And from here, as version 4, onto another device.
    final other = await DataHarness.open();
    final again = await h.services.backupService.exportJson();
    expect((jsonDecode(again) as JsonMap)['schemaVersion'], 4);
    await other.services.backupService.importJson(again);
    await _expectWhole(other.repositories);
    await h.repositories.close();
    await other.repositories.close();
  });

  test('a file of version 3 with pictures and a single timer opens too', () async {
    final h = await DataHarness.open();
    await h.addTracker();
    await h.services.timerService.start('t');
    final task = await h.services.tasks.tasks.save(h.services.tasks.tasks.draft(title: 'Essay'));
    await h.services.tasks.timers.start(task.id);
    final picture = Uint8List.fromList(<int>[1, 2, 3]);
    await h.services.noteImages.write('picture', picture);
    const ink = <String, Object?>{'v': 1, 'w': 400.0};
    await h.services.notes.save(
      h.services.notes.draft().copyWith(
        document: NoteDocument(<NoteBlock>[
          ImageBlock('b', imageId: 'picture', width: 4, height: 3, share: 0.5),
        ]),
        inkOver: ink,
      ),
    );

    // As that build wrote it: no reviews, and the timers under their old names.
    final json = ExportCodec.toJson(await h.services.backupService.bundle())
      ..['schemaVersion'] = 3
      ..remove('weekReviews');
    json['timer'] = (json.remove('timers')! as List<Object?>).single;
    json['taskTimer'] = (json.remove('taskTimers')! as List<Object?>).single;

    final other = await DataHarness.open();
    await other.services.backupService.importJson(jsonEncode(json));
    expect(await other.services.noteImages.read('picture'), picture);
    final note = (await other.repositories.notes.all()).single;
    expect(note.inkOver, ink);
    expect((note.document.blocks.single as ImageBlock).share, 0.5);
    expect((await other.repositories.timers.all()).single.trackerId, 't');
    expect((await other.repositories.tasks.timers.all()).single.taskId, task.id);
    await h.repositories.close();
    await other.repositories.close();
  });
}
