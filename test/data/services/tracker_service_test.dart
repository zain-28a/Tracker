import 'package:disciline/data/services/services.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

void main() {
  late DataHarness h;
  late TrackerService service;

  setUp(() async {
    h = await DataHarness.open();
    service = h.services.trackerService;
  });
  tearDown(() => h.repositories.close());

  Future<TrackerScorer> scorer([String id = 't']) async => TrackerScorer(
    tracker: (await h.repositories.trackers.get(id))!,
    entries: await h.repositories.entries.forTracker(id),
  );

  test('a new tracker goes last and is scored from today', () async {
    await h.addTracker(id: 'a');
    final b = await h.addTracker(id: 'b');
    expect(b.sortOrder, 1);
    expect(b.history.single.effectiveFrom, dec(10));
    expect(b.createdAt, h.clock.now().toUtc());
  });

  test('a tracker with problems is refused and not stored', () async {
    await expectLater(service.save(service.draft()), throwsA(isA<TrackerValidationException>()));
    expect(await h.repositories.trackers.all(), isEmpty);
  });

  test('raising the goal from 8 to 10 leaves old days as they were', () async {
    final tracker = await h.addTracker();
    await h.logHours(8);
    h.goTo(11);
    await h.logHours(8);
    h.goTo(12);
    await h.logHours(8);
    await service.save(tracker.copyWith(goal: const Goal.atLeast(10 * 3600)));

    final scores = await scorer();
    expect(scores.on(dec(10)).score, 1);
    expect(scores.on(dec(11)).score, 1);
    expect(scores.on(dec(12)).score, 0.8, reason: 'the new goal applies from today');
    final old = await h.repositories.entries.inRange(dec(10), dec(10));
    expect(old.single.snapshot!.goal, const Goal.atLeast(8 * 3600));
  });

  test('an edit that scoring does not read adds no revision', () async {
    final tracker = await h.addTracker();
    h.goTo(15);
    final renamed = await service.save(tracker.copyWith(name: 'New name', color: 1));
    expect(renamed.history, tracker.history);
    final twice = await service.save(renamed.copyWith(goal: const Goal.atLeast(60)));
    final again = await service.save(twice.copyWith(goal: const Goal.atLeast(120)));
    expect(again.history.map((r) => r.effectiveFrom), <LogicalDate>[dec(10), dec(15)]);
  });

  test('duplicate has new ids, no entries and its own history', () async {
    final source = await h.addTracker();
    await h.logHours(1);
    h.goTo(12);
    final copy = await service.duplicate('t', name: 'Copy');
    expect(copy.id, isNot(source.id));
    expect(copy.name, 'Copy');
    expect(copy.primaryFieldId, copy.fields.single.id);
    expect(copy.primaryFieldId, isNot(source.primaryFieldId));
    expect(copy.goal, source.goal);
    expect(copy.sortOrder, 1);
    expect(copy.history.single.effectiveFrom, dec(12));
    expect(await h.repositories.entries.forTracker(copy.id), isEmpty);
  });

  test('archived days are not missed days, and unarchiving resumes today', () async {
    await h.addTracker();
    await h.logHours(8);
    h.goTo(11);
    await service.archive('t');
    expect(await h.repositories.trackers.watchActive().first, isEmpty);
    h.goTo(20);
    await service.unarchive('t');
    await h.logHours(8);
    final scores = await scorer();
    expect(scores.on(dec(15)).state, DayState.untracked);
    expect(scores.streak(dec(20)).current, 2);
  });

  test('delete, undo, and undo again', () async {
    await h.addTracker();
    await h.logHours(1);
    final token = await service.delete('t');
    expect(await h.repositories.trackers.watchActive().first, isEmpty);
    await token.undo();
    await token.undo();
    expect(token.isUsed, isTrue);
    expect((await h.repositories.trackers.watchActive().first).single.id, 't');
    expect(await h.repositories.entries.forTracker('t'), hasLength(1));
  });

  test('acting on a deleted tracker is refused', () async {
    await h.addTracker();
    await service.delete('t');
    await expectLater(service.archive('t'), throwsA(isA<RecordNotFoundException>()));
    await expectLater(h.logHours(1), throwsA(isA<RecordNotFoundException>()));
  });

  test('after 30 days a deleted tracker goes for good, with its entries', () async {
    await h.addTracker();
    await h.logHours(1);
    await service.delete('t');
    h.clock.advance(const Duration(days: 30));
    await service.purgeExpired();
    expect(await h.repositories.trackers.get('t'), isNotNull, reason: 'exactly 30 days is kept');
    h.clock.advance(const Duration(minutes: 1));
    await service.purgeExpired();
    expect(await h.repositories.trackers.get('t'), isNull);
    expect(await h.repositories.entries.all(includeDeleted: true), isEmpty);
  });

  test('reorder', () async {
    await h.addTracker(id: 'a');
    await h.addTracker(id: 'b');
    await service.reorder(<String>['b', 'a']);
    expect((await h.repositories.trackers.watchActive().first).map((t) => t.id), <String>[
      'b',
      'a',
    ]);
  });

  test('categories: create, rename, delete with undo, reorder', () async {
    final categories = h.services.categoryService;
    final health = await categories.create(' Health ');
    final work = await categories.create('Work');
    expect((health.name, work.sortOrder), ('Health', 1));
    await categories.rename(work.id, 'Study');
    await categories.reorder(<String>[work.id, health.id]);
    Future<List<String>> names() async =>
        (await h.repositories.categories.watchAll().first).map((c) => c.name).toList();
    expect(await names(), <String>['Study', 'Health']);
    final token = await categories.delete(work.id);
    expect(await names(), <String>['Health']);
    await expectLater(categories.rename(work.id, 'x'), throwsA(isA<RecordNotFoundException>()));
    await token.undo();
    expect(await names(), <String>['Study', 'Health']);
  });
}
