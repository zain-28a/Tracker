import 'dart:convert';

import 'package:disciline/domain/export/export_bundle.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/export/import_merge.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

Matcher failsWith(ImportErrorCode code, {String? path}) => throwsA(
  isA<ImportException>().having((e) => e.code, 'code', code).having((e) => e.path, 'path', path),
);

Category category(String id, {int updatedDay = 1, String name = 'Health', DateTime? deletedAt}) =>
    Category(
      id: id,
      name: name,
      createdAt: fixtureInstant,
      updatedAt: DateTime.utc(2026, 12, updatedDay),
      deletedAt: deletedAt,
    );

void main() {
  final tracker = trackerWith(categoryId: 'c');
  final bundle = ExportBundle(
    exportedAt: DateTime.utc(2026, 12, 28, 16),
    categories: <Category>[category('c')],
    trackers: <Tracker>[tracker],
    entries: <Entry>[
      minutesOn(tracker, dec(1), 45),
      skipOn(tracker, dec(2)),
      minutesOn(tracker, dec(3), 5).copyWith(deletedAt: fixtureInstant),
    ],
    timers: <TimerState>[
      for (final id in <String>['t', 'u'])
        TimerState.start(
          id: 'timer $id',
          trackerId: id,
          fieldId: 'f',
          now: DateTime.utc(2026, 12, 28, 15),
          logicalDay: const LogicalDay(),
        ),
    ],
    taskTimers: <TaskTimer>[
      TaskTimer.start(
        id: 'k',
        taskId: 'task',
        now: DateTime.utc(2026, 12, 28, 15),
        logicalDay: const LogicalDay(),
      ),
    ],
    settings: const <String, Object?>{'dayStartHour': 4, 'languageCode': null},
  );

  test('export then import gives back an equal bundle', () {
    expect(ExportCodec.decode(ExportCodec.encode(bundle)), bundle);
  });

  test('the only timers of a version 2 file are read into the lists', () {
    final json = ExportCodec.toJson(bundle)..['schemaVersion'] = 2;
    json['timer'] = (json.remove('timers')! as List<Object?>).first;
    json['taskTimer'] = (json.remove('taskTimers')! as List<Object?>).first;
    final read = ExportCodec.decode(jsonEncode(json));
    expect(read.timers, <TimerState>[bundle.timers.first]);
    expect(read.taskTimers, bundle.taskTimers);
  });

  test('an empty bundle round-trips', () {
    final empty = ExportBundle(exportedAt: fixtureInstant);
    expect(ExportCodec.decode(ExportCodec.encode(empty)), empty);
  });

  test('the document is marked and versioned', () {
    final json = ExportCodec.toJson(bundle);
    expect(json['app'], 'disciline');
    expect(json['schemaVersion'], ExportCodec.schemaVersion);
  });

  group('a bad file is refused with a clear reason', () {
    String broken(void Function(JsonMap json) change) {
      final json = jsonDecode(ExportCodec.encode(bundle)) as JsonMap;
      change(json);
      return jsonEncode(json);
    }

    test('not JSON', () {
      expect(() => ExportCodec.decode('hello'), failsWith(ImportErrorCode.notJson));
    });
    test('some other JSON', () {
      expect(() => ExportCodec.decode('[]'), failsWith(ImportErrorCode.notAnExport));
      expect(() => ExportCodec.decode('{"app":"x"}'), failsWith(ImportErrorCode.notAnExport));
    });
    test('no version, or a newer one', () {
      expect(
        () => ExportCodec.decode(broken((j) => j.remove('schemaVersion'))),
        failsWith(ImportErrorCode.notAnExport, path: r'$.schemaVersion'),
      );
      expect(
        () => ExportCodec.decode(broken((j) => j['schemaVersion'] = 99)),
        failsWith(ImportErrorCode.newerVersion, path: r'$.schemaVersion'),
      );
    });
    test('a damaged record is named by its place', () {
      expect(
        () => ExportCodec.decode(
          broken((j) => ((j['entries']! as List<Object?>)[1]! as JsonMap)['day'] = 'soon'),
        ),
        failsWith(ImportErrorCode.invalidRecord, path: r'$.entries[1].day'),
      );
    });
    test('two records with one id', () {
      expect(
        () => ExportCodec.decode(
          broken((j) {
            final entries = j['entries']! as List<Object?>;
            entries.add(entries.first);
          }),
        ),
        failsWith(ImportErrorCode.duplicateId, path: r'$.entries[3].id'),
      );
    });
  });

  group('merge by id', () {
    test('adds the unknown, replaces the older, keeps the newer and the tie', () {
      final result = mergeById(
        <Category>[
          category('old', updatedDay: 1),
          category('new', updatedDay: 9),
          category('tie', updatedDay: 5),
          category('only-here'),
        ],
        <Category>[
          category('old', updatedDay: 2, name: 'Imported'),
          category('new', updatedDay: 2, name: 'Imported'),
          category('tie', updatedDay: 5, name: 'Imported'),
          category('added'),
        ],
      );
      expect(result.toWrite.map((c) => c.id), <String>['old', 'added']);
      expect((result.added, result.updated, result.kept), (1, 1, 2));
    });

    test('a newer delete carries over', () {
      final gone = category('c', updatedDay: 8, deletedAt: DateTime.utc(2026, 12, 8));
      expect(mergeById(<Category>[category('c')], <Category>[gone]).toWrite, <Category>[gone]);
    });
  });
}
