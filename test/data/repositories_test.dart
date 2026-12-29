import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import '../support/domain_fixtures.dart';

void main() {
  late SembastRepositories repos;
  final t1 = DateTime.utc(2026, 12, 5);
  final t2 = DateTime.utc(2026, 12, 6);

  setUp(() async => repos = await SembastRepositories.inMemory());
  tearDown(() => repos.close());

  Tracker tracker(String id, {int order = 0}) => trackerWith(id: id).copyWith(sortOrder: order);
  Future<List<String>> activeIds() async =>
      (await repos.trackers.watchActive().first).map((t) => t.id).toList();

  test('saves and reads back an equal record', () async {
    await repos.trackers.save(tracker('a'));
    expect(await repos.trackers.get('a'), tracker('a'));
    expect(await repos.trackers.get('nope'), isNull);
  });

  test('soft delete hides, keeps in the deleted list, and restore brings back', () async {
    await repos.trackers.saveAll(<Tracker>[tracker('a'), tracker('b', order: 1)]);
    await repos.trackers.softDelete(<String>['a', 'nope'], t1);
    expect(await activeIds(), <String>['b']);
    final gone = (await repos.trackers.watchDeleted().first).single;
    expect((gone.id, gone.deletedAt, gone.updatedAt), ('a', t1, t1));
    expect(await repos.trackers.all(), hasLength(1));
    expect(await repos.trackers.all(includeDeleted: true), hasLength(2));

    await repos.trackers.restore(<String>['a'], t2);
    expect(await activeIds(), <String>['a', 'b']);
    final back = (await repos.trackers.get('a'))!;
    expect((back.deletedAt, back.updatedAt), (null, t2));
    expect(await repos.trackers.watchDeleted().first, isEmpty);
  });

  test('deleting again keeps the first stamp; restoring a live record changes nothing', () async {
    await repos.trackers.save(tracker('a'));
    await repos.trackers.restore(<String>['a'], t2);
    expect((await repos.trackers.get('a'))!.updatedAt, fixtureInstant);
    await repos.trackers.softDelete(<String>['a'], t1);
    await repos.trackers.softDelete(<String>['a'], t2);
    expect((await repos.trackers.get('a'))!.deletedAt, t1);
  });

  test('the deleted list shows the latest delete first', () async {
    await repos.trackers.saveAll(<Tracker>[tracker('a'), tracker('b')]);
    await repos.trackers.softDelete(<String>['a'], t1);
    await repos.trackers.softDelete(<String>['b'], t2);
    expect((await repos.trackers.watchDeleted().first).map((t) => t.id), <String>['b', 'a']);
  });

  test('purge removes only what was deleted before the cutoff', () async {
    await repos.trackers.saveAll(<Tracker>[tracker('a'), tracker('b'), tracker('c')]);
    await repos.trackers.softDelete(<String>['a'], t1);
    await repos.trackers.softDelete(<String>['b'], t2);
    expect(await repos.trackers.purgeDeletedBefore(t2), <String>['a']);
    expect((await repos.trackers.all(includeDeleted: true)).map((t) => t.id), <String>['b', 'c']);
  });

  test('reorder sets the order; unlisted trackers follow, unmoved ones are not touched', () async {
    await repos.trackers.saveAll(<Tracker>[
      for (final (i, id) in <String>['a', 'b', 'c', 'd'].indexed) tracker(id, order: i),
    ]);
    await repos.trackers.reorder(<String>['c', 'b', 'nope'], t1);
    expect(await activeIds(), <String>['c', 'b', 'a', 'd']);
    expect((await repos.trackers.get('c'))!.updatedAt, t1);
    expect((await repos.trackers.get('b'))!.updatedAt, fixtureInstant);
  });

  test('archived trackers leave the active list but stay in watchAll', () async {
    await repos.trackers.saveAll(<Tracker>[tracker('a'), tracker('b').copyWith(archivedAt: t1)]);
    expect(await activeIds(), <String>['a']);
    expect((await repos.trackers.watchArchived().first).single.id, 'b');
    expect(await repos.trackers.watchAll().first, hasLength(2));
  });

  test('streams emit now and after every change', () async {
    final lengths = <int>[];
    final sub = repos.trackers.watchActive().listen((list) => lengths.add(list.length));
    await pumpEventQueue();
    await repos.trackers.save(tracker('a'));
    await pumpEventQueue();
    await repos.trackers.softDelete(<String>['a'], t1);
    await pumpEventQueue();
    expect(lengths, <int>[0, 1, 0]);
    await sub.cancel();
  });

  test('a stored record that no longer decodes is skipped, not fatal', () async {
    await repos.trackers.save(tracker('a'));
    await stringMapStoreFactory.store('trackers').record('bad').put(
      repos.database,
      <String, Object?>{'id': 'bad'},
    );
    expect(await activeIds(), <String>['a']);
    expect(await repos.trackers.get('bad'), isNull);
    expect(await repos.trackers.watch('bad').first, isNull);
  });

  group('entries', () {
    final a = tracker('a');
    final b = tracker('b');
    setUp(
      () => repos.entries.saveAll(<Entry>[
        minutesOn(a, dec(1), 1),
        minutesOn(b, dec(2), 2),
        minutesOn(a, dec(3), 3),
        minutesOn(a, dec(4), 4).copyWith(deletedAt: t1),
      ]),
    );
    List<int> days(List<Entry> entries) => entries.map((e) => e.day.day).toList();

    test('by day, by range and by tracker, live ones only, oldest first', () async {
      expect(days(await repos.entries.watchDay(dec(2)).first), <int>[2]);
      expect(days(await repos.entries.watchRange(dec(1), dec(4)).first), <int>[1, 2, 3]);
      expect(days(await repos.entries.inRange(dec(2), dec(3), trackerId: 'a')), <int>[3]);
      expect(days(await repos.entries.watchTracker('a').first), <int>[1, 3]);
      expect(days(await repos.entries.forTracker('a', includeDeleted: true)), <int>[1, 3, 4]);
    });

    test('a range crosses a year end', () async {
      await repos.entries.save(minutesOn(a, LogicalDate(2027, 1, 1), 1));
      expect(await repos.entries.inRange(dec(31), LogicalDate(2027, 1, 2)), hasLength(1));
    });

    test('purging a tracker’s entries takes the deleted ones too', () async {
      await repos.entries.purgeForTrackers(<String>['a']);
      expect(days(await repos.entries.all(includeDeleted: true)), <int>[2]);
    });
  });

  TimerState timer(String id, String tracker, {DateTime? start}) => TimerState.start(
    id: id,
    trackerId: tracker,
    fieldId: 'f',
    now: start ?? t1,
    logicalDay: const LogicalDay(),
  );

  test('one timer for each tracker: save replaces its own, clear removes only it', () async {
    final seen = <String>[];
    final sub = repos.timers.watchAll().listen(
      (all) => seen.add(all.map((state) => state.id).join(' ')),
    );
    await pumpEventQueue();
    await repos.timers.save(timer('late', 'b', start: t2));
    await pumpEventQueue();
    await repos.timers.save(timer('1', 'a'));
    await pumpEventQueue();
    await repos.timers.save(timer('2', 'a'));
    await pumpEventQueue();
    expect(await repos.timers.of('a'), timer('2', 'a'));
    expect(await repos.timers.of('c'), isNull);
    await repos.timers.clear('a');
    await pumpEventQueue();
    expect(seen, <String>['', 'late', '1 late', '2 late', 'late']);
    await sub.cancel();
  });

  test('the only timer of an older version goes on and moves to its own place', () async {
    final trackers = stringMapStoreFactory.store('timer');
    final tasks = stringMapStoreFactory.store('taskTimer');
    final task = TaskTimer.start(id: 'k', taskId: 'task', now: t1, logicalDay: const LogicalDay());
    await trackers.record('live').put(repos.database, timer('1', 'a').toJson());
    await tasks.record('live').put(repos.database, task.toJson());
    expect(await repos.timers.all(), <TimerState>[timer('1', 'a')]);
    expect(await repos.tasks.timers.of('task'), task);

    // Another tracker's timer does not touch it.
    await repos.timers.save(timer('2', 'b', start: t2));
    expect((await repos.timers.all()).map((t) => t.id), <String>['1', '2']);
    await repos.timers.save(timer('1', 'a').pause(t2));
    expect((await repos.timers.all()).map((t) => t.isPaused), <bool>[true, false]);
    expect(await trackers.findKeys(repos.database), unorderedEquals(<String>['a', 'b']));
    await repos.tasks.timers.clear('task');
    expect(await tasks.count(repos.database), 0);
  });

  test('settings survive a restart', () async {
    expect(await repos.settings.read(), isNull);
    final before = await SettingsController.load(repos.settings);
    await before.update((s) => s.copyWith(dayStartHour: 4, languageCode: 'ar'));
    final after = await SettingsController.load(repos.settings);
    expect(after.value, const AppSettings(dayStartHour: 4, languageCode: 'ar'));
  });

  test('data and a running timer survive closing and reopening the database', () async {
    final factory = newDatabaseFactoryMemory();
    final first = SembastRepositories(await factory.openDatabase('x.db'));
    final running = TimerState.start(
      id: 'timer',
      trackerId: 'a',
      fieldId: 'f',
      now: t1,
      logicalDay: const LogicalDay(),
    );
    await first.trackers.save(tracker('a'));
    await first.timers.save(running);
    await first.close();
    final second = SembastRepositories(await factory.openDatabase('x.db'));
    expect(await second.trackers.get('a'), tracker('a'));
    expect((await second.timers.of('a'))!.elapsed(t2), const Duration(days: 1));
    await second.close();
  });
}
