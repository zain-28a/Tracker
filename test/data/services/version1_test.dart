// What the app of stage 1 left behind still opens: its database file, and its
// export. Both were written by that version itself; see test/fixtures.

import 'dart:io';

import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_io.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../../support/test_app.dart';

Future<void> _expectWhole(SembastRepositories repositories) async {
  final trackers = await repositories.trackers.all(includeDeleted: true);
  expect(trackers.map((t) => t.name), unorderedEquals(<String>['Study', 'نوم', 'Old', 'Gone']));
  final study = trackers.firstWhere((t) => t.name == 'Study');
  expect(study.history, hasLength(2), reason: 'the goal went from two hours to three');
  expect(trackers.firstWhere((t) => t.name == 'Old').isArchived, isTrue);
  expect(trackers.firstWhere((t) => t.name == 'Gone').isDeleted, isTrue);
  expect((await repositories.categories.all()).single.name, 'دراسة');
  final entries = await repositories.entries.all();
  expect(entries.where((e) => !e.isSkip), hasLength(18));
  expect(entries.where((e) => e.isSkip), hasLength(1));
  expect((await repositories.timers.all()).single.trackerId, study.id);
}

void main() {
  test('a database of version 1 opens as it is and takes tasks', () async {
    final folder = await Directory.systemTemp.createTemp('version1');
    addTearDown(() => folder.delete(recursive: true));
    final file = await File('test/fixtures/version1.db').copy('${folder.path}/disciline.db');
    final repositories = SembastRepositories(await databaseFactoryIo.openDatabase(file.path));
    await _expectWhole(repositories);
    final settings = await SettingsController.load(repositories.settings);
    expect(settings.value.languageCode, 'ar');
    expect(settings.value.dayStartHour, 4);

    final app = testServices(
      clock: FixedClock(DateTime.utc(2026, 12, 10, 12)),
      repositories: repositories,
    );
    final study = (await repositories.trackers.all()).firstWhere((t) => t.name == 'Study');
    expect(await app.timerService.finish(study.id), isNotNull);
    expect(await repositories.timers.all(), isEmpty);
    final task = await app.tasks.tasks.save(
      app.tasks.tasks.draft(title: 'Essay').copyWith(trackerId: study.id),
    );
    await app.tasks.timers.start(task.id);
    await repositories.close();

    final again = SembastRepositories(await databaseFactoryIo.openDatabase(file.path));
    expect((await again.tasks.tasks.all()).single.trackerId, study.id);
    expect((await again.tasks.timers.all()).single.taskId, task.id);
    await again.close();
  });

  test('an export of version 1 imports whole, also beside newer things', () async {
    final h = await DataHarness.open();
    await h.services.tasks.tasks.save(
      h.services.tasks.tasks.draft(title: 'Mine').copyWith(workDate: TaskDate(dec(10))),
    );
    final text = await File('test/fixtures/version1.json').readAsString();
    final summary = await h.services.backupService.importJson(text);
    expect(summary.orphanEntries, 0);
    expect(summary.settings!['languageCode'], 'ar');
    await _expectWhole(h.repositories);
    expect((await h.repositories.tasks.tasks.all()).single.title, 'Mine');
    final again = await h.services.backupService.importJson(text);
    expect(again.changedAnything, isFalse);
    await h.repositories.close();
  });
}
