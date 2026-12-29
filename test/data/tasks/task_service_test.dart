import 'package:disciline/data/services/services.dart';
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

  Task daily(Task task) => task.copyWith(recurrence: const Recurrence(unit: RecurrenceUnit.day));

  group('save', () {
    test('stores a clean new task', () async {
      final saved = await h.tasks.save(
        h.tasks.draft(title: ' Gym ').copyWith(tags: <String>['#Health', 'health']),
      );
      expect((saved.title, saved.tags.single), ('Gym', 'Health'));
      expect(await h.stored.get(saved.id), saved);
    });

    test('refuses a task that is not valid', () async {
      await expectLater(
        h.tasks.save(h.tasks.draft()),
        throwsA(
          isA<TaskValidationException>().having((e) => e.issues, 'issues', <TaskIssue>{
            TaskIssue.missingTitle,
          }),
        ),
      );
      expect(await h.stored.all(), isEmpty);
    });

    test('an edit cannot touch the bookkeeping, and a later date is a postponement', () async {
      final task = await h.add('a', day: 10);
      await h.tasks.planFor(<String>['a'], dec(11));
      final saved = await h.tasks.save(task.copyWith(workDate: TaskDate(dec(13)), note: 'n'));
      expect(saved.note, 'n');
      expect(saved.postponements.map((p) => (p.from.date, p.to!.date)), <Object>[
        (dec(10), dec(11)),
        (dec(11), dec(13)),
      ]);
    });

    test('editing a finished task keeps it finished and records no slip', () async {
      final task = await h.add('a', day: 10);
      await h.tasks.complete(<String>['a']);
      final saved = await h.tasks.save(task.copyWith(workDate: TaskDate(dec(12))));
      expect(saved.isDone, isTrue);
      expect(saved.postponements, isEmpty);
    });

    test('a date edit moves one occurrence, or the series when asked', () async {
      final task = await h.add('a', day: 10, edit: daily);
      expect(task.occurrence!.start, dec(10));
      final one = await h.tasks.save(task.copyWith(workDate: TaskDate(dec(12))));
      expect(one.occurrence!.start, dec(10));
      final all = await h.tasks.save(one, moveSeries: true);
      expect(all.occurrence!.start, dec(12));
    });
  });

  group('complete', () {
    test('records when, which day and how well; again changes nothing', () async {
      await h.add('a', day: 10);
      h.base.goTo(11, 2);
      final change = await h.tasks.complete(<String>['a'], quality: 4);
      final completion = (await h.read('a')).completion!;
      expect((completion.day, completion.quality), (dec(10), 4));
      expect(change.changed.single, await h.read('a'));
      expect((await h.tasks.complete(<String>['a'])).isEmpty, isTrue);
      await expectLater(h.tasks.complete(<String>['a'], quality: 6), throwsRangeError);
    });

    test('can be dated back to when it was really done', () async {
      await h.add('a', day: 9);
      await h.tasks.complete(<String>['a'], at: DateTime(2026, 12, 9, 20));
      expect(TaskAdherence.ofDay(await h.stored.all(), dec(9)).value, 1);
    });

    test('creates the next occurrence; undo takes both back', () async {
      final before = await h.add('a', day: 10, edit: daily);
      final change = await h.tasks.complete(<String>['a']);
      final next = change.created.single;
      expect(next.workDate!.date, dec(11));
      expect(await h.liveIds(), <String>{'a', next.id});
      await change.undo.undo();
      expect(await h.liveIds(), <String>{'a'});
      expect((await h.read('a')).completion, isNull);
      expect((await h.read('a')).occurrence, before.occurrence);
    });

    test('a double tap creates one next occurrence', () async {
      await h.add('a', day: 10, edit: daily);
      final changes = await Future.wait(<Future<TaskChange>>[
        h.tasks.complete(<String>['a']),
        h.tasks.complete(<String>['a']),
      ]);
      expect(changes.map((c) => c.created.length), <int>[1, 0]);
      expect(await h.liveIds(), hasLength(2));
    });

    test('undo keeps a next occurrence the user has already changed', () async {
      await h.add('a', day: 10, edit: daily);
      final change = await h.tasks.complete(<String>['a']);
      h.wait(1);
      await h.tasks.tag(<String>[change.created.single.id], add: <String>['x']);
      await change.undo.undo();
      expect(await h.liveIds(), hasLength(2));
      // The series still has a later open task, so none is added.
      expect((await h.tasks.complete(<String>['a'])).created, isEmpty);
    });

    test('undo keeps an edit made to another field in the meantime', () async {
      final task = await h.add('a', day: 10);
      final change = await h.tasks.complete(<String>['a']);
      await h.tasks.save(task.copyWith(title: 'Renamed'));
      await change.undo.undo();
      final now = await h.read('a');
      expect((now.title, now.isDone), ('Renamed', false));
    });
  });

  group('reopen', () {
    test('takes the unused next occurrence away, and undo brings it back', () async {
      await h.add('a', day: 10, edit: daily);
      final next = (await h.tasks.complete(<String>['a'])).created.single;
      h.base.goTo(11);
      final change = await h.tasks.reopen(<String>['a']);
      expect(await h.liveIds(), <String>{'a'});
      await change.undo.undo();
      expect(await h.stored.get(next.id), next);
      expect((await h.read('a')).isDone, isTrue);
    });

    test('keeps a next occurrence that has time on it', () async {
      await h.add('a', day: 10, edit: daily);
      final next = (await h.tasks.complete(<String>['a'])).created.single;
      await h.timers.start(next.id);
      h.wait(5);
      await h.timers.finish(next.id);
      await h.tasks.reopen(<String>['a']);
      expect(await h.liveIds(), <String>{'a', next.id});
    });
  });

  test('rating a finished task, clearing it, and undo', () async {
    await h.add('a');
    expect((await h.tasks.rate('a', 3)).isEmpty, isTrue);
    await h.tasks.complete(<String>['a'], quality: 2);
    final change = await h.tasks.rate('a', 5);
    expect((await h.read('a')).completion!.quality, 5);
    await change.undo.undo();
    expect((await h.read('a')).completion!.quality, 2);
    await h.tasks.rate('a', null);
    expect((await h.read('a')).completion!.quality, isNull);
  });

  test('a step is ticked and unticked', () async {
    final step = h.tasks.newSubtask(' read ');
    await h.add('a', edit: (task) => task.copyWith(subtasks: <Subtask>[step]));
    final change = await h.tasks.setSubtaskDone('a', step.id, isDone: true);
    expect((await h.read('a')).doneSubtaskCount, 1);
    expect((await h.tasks.setSubtaskDone('a', step.id, isDone: true)).isEmpty, isTrue);
    await change.undo.undo();
    expect((await h.read('a')).subtasks.single, step);
  });

  group('bulk', () {
    test('acts on what it can, in one step with one undo', () async {
      await h.add('a', day: 10, edit: (t) => t.copyWith(workDate: TaskDate(dec(10), minutes: 600)));
      await h.add('b');
      await h.add('done');
      await h.tasks.complete(<String>['done']);
      final change = await h.tasks.planFor(<String>['a', 'b', 'b', 'done', 'nope'], dec(12));
      expect(change.changed.map((t) => t.id), <String>['a', 'b']);
      expect((await h.read('a')).workDate, TaskDate(dec(12), minutes: 600));
      expect((await h.read('a')).postponementCount, 1);
      expect((await h.read('b')).postponementCount, 0);
      await change.undo.undo();
      expect((await h.read('a')).workDate, TaskDate(dec(10), minutes: 600));
      expect((await h.read('a')).postponementCount, 0);
      expect((await h.read('b')).workDate, isNull);
    });

    test('move, tag, unplan and reschedule are undone too', () async {
      final list = await h.services.lists.create(name: 'Home', color: 0xFFFFFFFF);
      final before = await h.add('a', day: 10, edit: (t) => t.copyWith(tags: <String>['x']));
      final changes = <TaskChange>[
        await h.tasks.moveToList(<String>['a'], list.id),
        await h.tasks.tag(<String>['a'], add: <String>['#y'], remove: <String>['X']),
        await h.tasks.unplan(<String>['a']),
        await h.tasks.reschedule('a', TaskDate(dec(14), minutes: 30)),
      ];
      final now = await h.read('a');
      expect(
        (now.listId, now.tags.single, now.workDate),
        (list.id, 'y', TaskDate(dec(14), minutes: 30)),
      );
      for (final change in changes.reversed) {
        await change.undo.undo();
      }
      expect((await h.read('a')).copyWith(updatedAt: before.updatedAt), before);
      await expectLater(
        h.tasks.moveToList(<String>['a'], 'nope'),
        throwsA(isA<RecordNotFoundException>()),
      );
    });

    test('delete hides, undo and restore bring back', () async {
      await h.add('a');
      await h.add('b');
      final change = await h.tasks.delete(<String>['a', 'b']);
      expect(await h.liveIds(), isEmpty);
      await change.undo.undo();
      expect(await h.liveIds(), <String>{'a', 'b'});
      await h.tasks.delete(<String>['a']);
      await h.tasks.restore(<String>['a']);
      expect(await h.liveIds(), <String>{'a', 'b'});
    });
  });

  group('deleting a repeating task', () {
    test('drops this occurrence; the next is today at the earliest', () async {
      await h.add('a', day: 7, edit: daily);
      final change = await h.tasks.delete(<String>['a']);
      expect(change.created.single.workDate!.date, dec(10));
      await change.undo.undo();
      expect(await h.liveIds(), <String>{'a'});
    });

    test('ends the series when asked', () async {
      await h.add('a', day: 7, edit: daily);
      expect((await h.tasks.delete(<String>['a'], endSeries: true)).created, isEmpty);
      expect(await h.liveIds(), isEmpty);
    });
  });

  group('triage', () {
    test('carries out mixed answers as one step', () async {
      for (final id in <String>['today', 'later', 'drop', 'silent']) {
        await h.add(id, day: 9);
      }
      await h.add('repeat', day: 9, edit: daily);
      await h.add('planned', day: 10);
      final change = await h.tasks.triage(<String, TriageDecision>{
        'today': const TriageToday(),
        'later': TriagePostpone(dec(15)),
        'drop': const TriageDelete(),
        'repeat': const TriageDelete(),
        'planned': const TriageDelete(),
      });
      expect(change.changed, hasLength(4));
      expect((await h.read('today')).workDate!.date, dec(10));
      expect((await h.read('today')).postponementCount, 1);
      expect((await h.read('later')).workDate!.date, dec(15));
      expect((await h.read('drop')).isDeleted, isTrue);
      expect(change.created.single.workDate!.date, dec(10));
      expect((await h.read('planned')).isDeleted, isFalse);
      expect((await h.stored.watchLeftOver(dec(10)).first).single.id, 'silent');

      await change.undo.undo();
      expect(await h.stored.watchLeftOver(dec(10)).first, hasLength(5));
      expect((await h.read('today')).postponements, isEmpty);
    });

    test('refuses to postpone to today or earlier', () async {
      await h.add('a', day: 9);
      await expectLater(
        h.tasks.triage(<String, TriageDecision>{'a': TriagePostpone(dec(10))}),
        throwsArgumentError,
      );
    });
  });

  test('old deletes are purged with their sessions', () async {
    await h.add('a');
    await h.timers.start('a');
    h.wait(5);
    await h.timers.finish('a');
    await h.tasks.delete(<String>['a']);
    h.base.clock.advance(const Duration(days: 29));
    await h.tasks.purgeExpired();
    expect(await h.stored.get('a'), isNotNull);
    h.base.clock.advance(const Duration(days: 2));
    await h.tasks.purgeExpired();
    expect(await h.stored.get('a'), isNull);
    expect(await h.services.repositories.sessions.all(includeDeleted: true), isEmpty);
  });
}
