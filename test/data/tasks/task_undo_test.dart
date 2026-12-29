// One undo must put every task back exactly as it was, and nothing else.

import 'package:disciline/data/tasks/tasks_data.dart';
import 'package:disciline/domain/models/stored_record.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'task_harness.dart';

void main() {
  late TaskHarness h;
  setUp(() async => h = await TaskHarness.open());
  tearDown(() => h.close());

  const daily = Recurrence(unit: RecurrenceUnit.day);

  /// Everything stored, deleted tasks included. `updatedAt` is left out: an
  /// undo is a change of its own, which sync has to see.
  Future<Map<String, Task>> everything() async => <String, Task>{
    for (final task in await h.stored.all(includeDeleted: true))
      task.id: task.copyWith(updatedAt: fixtureInstant),
  };

  Future<List<String>> mixed() async {
    final list = await h.services.lists.create(name: 'Home', color: 0xFFFFFFFF);
    await h.add('plain');
    await h.add('late', day: 7, edit: (t) => t.copyWith(tags: <String>['X', 'y']));
    await h.add('timed', edit: (t) => t.copyWith(workDate: TaskDate(dec(9), minutes: 60)));
    await h.tasks.planFor(<String>['timed'], dec(12));
    await h.add(
      'repeat',
      day: 8,
      edit: (t) => t.copyWith(recurrence: daily, listId: list.id),
    );
    await h.add('done', day: 9);
    await h.tasks.complete(<String>['done'], quality: 3);
    await h.add('gone', day: 9);
    await h.tasks.delete(<String>['gone']);
    h.wait(5);
    return <String>['plain', 'late', 'timed', 'repeat', 'done', 'gone', 'unknown', 'late'];
  }

  test('every bulk action is undone exactly', () async {
    final ids = await mixed();
    final list = await h.services.lists.create(name: 'Work', color: 0xFFFFFFFF);
    final before = await everything();
    final actions = <String, Future<TaskChange> Function()>{
      'complete': () => h.tasks.complete(ids, quality: 5),
      'reopen': () => h.tasks.reopen(ids),
      'plan': () => h.tasks.planFor(ids, dec(20)),
      'unplan': () => h.tasks.unplan(ids),
      'move': () => h.tasks.moveToList(ids, list.id),
      'tag': () => h.tasks.tag(ids, add: <String>['new'], remove: <String>['x']),
      'delete': () => h.tasks.delete(ids),
      'end': () => h.tasks.delete(ids, endSeries: true),
      'triage': () => h.tasks.triage(<String, TriageDecision>{
        'late': const TriageToday(),
        'repeat': const TriageDelete(),
      }),
    };
    for (final action in actions.entries) {
      final change = await action.value();
      expect(change.isEmpty, isFalse, reason: action.key);
      expect(await everything(), isNot(before), reason: action.key);
      h.wait(1);
      await change.undo.undo();
      await change.undo.undo();
      expect(await everything(), before, reason: action.key);
    }
  });

  test('undoing a triage does not bring back a task deleted since', () async {
    await h.add('a', day: 9);
    final change = await h.tasks.triage(<String, TriageDecision>{'a': const TriageToday()});
    await h.tasks.delete(<String>['a']);
    await change.undo.undo();
    expect((await h.read('a')).isDeleted, isTrue);
    expect((await h.read('a')).workDate, TaskDate(dec(9)));
  });

  test('a selection cleared right after the call does not empty the action', () async {
    await h.add('a', day: 9);
    await h.add('b', day: 9);
    final list = await h.services.lists.create(name: 'Home', color: 0xFFFFFFFF);
    Future<int> run(Future<TaskChange> Function(Set<String> ids) action) async {
      final selection = <String>{'a', 'b'};
      final pending = action(selection);
      selection.clear();
      return (await pending).changed.length;
    }

    final tags = <String>{'x'};
    final tagged = h.tasks.tag(<String>['a'], add: tags);
    tags.clear();
    expect((await tagged).changed.single.tags, <String>['x']);
    expect(await run((ids) => h.tasks.moveToList(ids, list.id)), 2);
    final decisions = <String, TriageDecision>{'a': const TriageToday(), 'b': const TriageToday()};
    final triaged = h.tasks.triage(decisions);
    decisions.clear();
    expect((await triaged).changed, hasLength(2));
    expect(await run((ids) => h.tasks.delete(ids)), 2);
    final selection = <String>{'a', 'b'};
    final restored = h.tasks.restore(selection);
    selection.clear();
    await restored;
    expect(await h.liveIds(), <String>{'a', 'b'});
    expect(await run((ids) => h.tasks.complete(ids)), 2);
  });

  group('the 05:00 boundary', () {
    test('a task of the evening is asked about from 05:00, not from midnight', () async {
      await h.add('a', edit: (t) => t.copyWith(workDate: TaskDate(dec(10), minutes: 120)));
      const answer = <String, TriageDecision>{'a': TriageToday()};
      h.base.goTo(11, 4, 59);
      expect((await h.tasks.triage(answer)).isEmpty, isTrue);
      expect((await h.read('a')).workDate!.date, dec(10));
      h.base.goTo(11, 5);
      final moved = (await h.tasks.triage(answer)).changed.single;
      expect(moved.workDate, TaskDate(dec(11), minutes: 120));
      expect((moved.postponements.single.day, moved.postponementCount), (dec(11), 1));
      expect((await h.tasks.triage(answer)).isEmpty, isTrue);
    });

    test('postponing at 02:00 counts from the day that is ending', () async {
      await h.add('a', day: 9);
      h.base.goTo(11, 2);
      await expectLater(
        h.tasks.triage(<String, TriageDecision>{'a': TriagePostpone(dec(10))}),
        throwsArgumentError,
      );
      await h.tasks.triage(<String, TriageDecision>{'a': TriagePostpone(dec(11))});
      final task = await h.read('a');
      expect(task.postponements.single.day, dec(10));
      expect(TaskAdherence.ofDay(<Task>[task], dec(9)).value, 0);
    });
  });

  test('a restored task escapes the purge, and the clock starts again', () async {
    await h.add('a');
    await h.tasks.delete(<String>['a']);
    h.base.clock.advance(const Duration(days: 29));
    await h.tasks.restore(<String>['a']);
    await h.tasks.delete(<String>['a']);
    h.base.clock.advance(const Duration(days: 29));
    await h.tasks.purgeExpired();
    expect(await h.stored.get('a'), isNotNull);
    h.base.clock.advance(const Duration(days: 1, minutes: 1));
    final change = h.tasks.purgeExpired();
    await change;
    expect(await h.stored.get('a'), isNull);
  });

  group('a restore taken back', () {
    const daily = Recurrence(unit: RecurrenceUnit.day);

    test('gives a repeating task its next occurrence back', () async {
      await h.add('a', day: 10, edit: (task) => task.copyWith(recurrence: daily));
      await h.tasks.delete(<String>['a']);
      final next = (await h.liveIds()).single;
      final undo = await h.tasks.restore(<String>['a']);
      expect(await h.liveIds(), <String>{'a'});
      await undo.undo();
      expect(await h.liveIds(), <String>{next});
      expect((await h.read('a')).isDeleted, isTrue);
    });

    test('does not bring a series back that was ended', () async {
      await h.add('a', day: 10, edit: (task) => task.copyWith(recurrence: daily));
      await h.tasks.delete(<String>['a'], endSeries: true);
      final deletedAt = (await h.read('a')).deletedAt;
      h.wait(60);
      final undo = await h.tasks.restore(<String>['a']);
      await undo.undo();
      expect(await h.liveIds(), isEmpty);
      expect((await h.read('a')).deletedAt, deletedAt, reason: 'its 30 days do not start anew');
    });
  });
}
