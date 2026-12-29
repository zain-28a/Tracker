import 'package:disciline/data/services/services.dart';
import 'package:disciline/data/tasks/tasks_data.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'task_harness.dart';

void main() {
  late TaskHarness h;
  setUp(() async => h = await TaskHarness.open());
  tearDown(() => h.close());

  Task linked(Task task) => task.copyWith(trackerId: 't');
  Future<List<Entry>> logged() => h.base.repositories.entries.forTracker('t');
  Future<TaskSession?> work(String id, int minutes) async {
    await h.timers.start(id);
    h.wait(minutes);
    return h.timers.finish(id);
  }

  test('sessions add up to the actual time, pauses left out', () async {
    await h.add('a');
    await h.timers.start('a');
    h.wait(10);
    await h.timers.pause('a');
    h.wait(60);
    await h.timers.resume('a');
    h.wait(5);
    final session = (await h.timers.finish('a'))!;
    expect((session.elapsed, session.entryId), (const Duration(minutes: 15), null));
    await work('a', 20);
    final sessions = await h.services.repositories.sessions.watchTask('a').first;
    expect(EstimateAccuracy.actualByTask(sessions)['a'], const Duration(minutes: 35));
    expect(await h.services.repositories.timers.all(), isEmpty);
  });

  test('tasks and trackers are timed side by side', () async {
    await h.base.addTracker();
    await h.add('a', edit: linked);
    await h.add('b');
    await h.timers.start('a');
    h.wait(10);
    await h.timers.start('b');
    await h.base.services.timerService.start('t');
    await h.timers.pause('a');
    expect((await h.timers.start('a')).isRunning, isTrue);
    expect(await h.services.repositories.timers.all(), hasLength(2));
    h.wait(20);
    // The shared twenty minutes count in full for each.
    expect((await h.timers.finish('a'))!.elapsed, const Duration(minutes: 30));
    expect((await h.timers.finish('b'))!.elapsed, const Duration(minutes: 20));
    await h.base.services.timerService.finish('t');
    expect(
      (await logged()).map((entry) => (entry.values['f']! as DurationValue).duration.inMinutes),
      unorderedEquals(<int>[30, 20]),
    );
    await h.timers.start('b');
    await h.timers.discard('b');
    expect(await h.services.repositories.sessions.all(), hasLength(2));
  });

  test('finishing several tasks at once finishes the timer of each', () async {
    await h.add('a');
    await h.add('b');
    await h.add('c');
    for (final id in <String>['a', 'b', 'c']) {
      await h.timers.start(id);
    }
    h.wait(10);
    await h.tasks.complete(<String>['a', 'c']);
    expect((await h.services.repositories.timers.all()).single.taskId, 'b');
    expect(await h.services.repositories.sessions.all(), hasLength(2));
  });

  test('only an open task can be timed', () async {
    await h.add('a');
    await h.tasks.complete(<String>['a']);
    await expectLater(h.timers.start('a'), throwsA(isA<RecordNotFoundException>()));
    await expectLater(h.timers.start('nope'), throwsA(isA<RecordNotFoundException>()));
  });

  test('a timer stopped at once leaves nothing', () async {
    await h.add('a');
    expect(await work('a', 0), isNull);
    expect(await h.services.repositories.sessions.all(), isEmpty);
    expect(await h.services.repositories.timers.all(), isEmpty);
    expect(await h.timers.finish('a'), isNull);
  });

  test('a linked task logs each session, for the day it started in', () async {
    await h.base.addTracker();
    await h.add('a', edit: linked);
    h.base.goTo(11, 4, 50);
    final session = (await work('a', 20))!;
    h.base.goTo(11, 12);
    await work('a', 30);
    final entries = await logged();
    expect(entries.map((e) => (e.day, e.values['f'])), <Object>[
      (dec(10), const DurationValue(Duration(minutes: 20))),
      (dec(11), const DurationValue(Duration(minutes: 30))),
    ]);
    expect(entries.first.id, session.entryId);
    expect(session.ownsEntry, isTrue);
  });

  test('a once-a-day tracker gathers the sessions of the day in one entry', () async {
    await h.base.addTracker(entryMode: EntryMode.once);
    await h.add('a', edit: linked);
    await h.add('b', edit: linked);
    await work('a', 20);
    h.wait(10);
    final second = (await work('b', 30))!;
    expect((await logged()).single.values['f'], const DurationValue(Duration(minutes: 50)));
    expect(second.entryId, (await logged()).single.id);
    expect(second.ownsEntry, isFalse);
  });

  test('two ranges join into one with the same total', () {
    final nine = DateTime.utc(2026, 12, 10, 9);
    TimeRangeValue range(int from, int to) => TimeRangeValue(
      start: nine.add(Duration(minutes: from)),
      end: nine.add(Duration(minutes: to)),
    );
    final joined = TaskTimerService.addSession(range(0, 20), range(60, 90)) as TimeRangeValue;
    expect((joined.start, joined.end), (nine, nine.add(const Duration(minutes: 90))));
    expect(joined.duration, const Duration(minutes: 50));
    expect(TaskTimerService.addSession(null, joined), joined);
  });

  test('a finish that was cut short is completed without logging twice', () async {
    await h.base.addTracker(entryMode: EntryMode.once);
    await h.add('a', edit: linked);
    await h.timers.start('a');
    h.wait(20);
    await h.timers.pause('a');
    final timer = (await h.services.repositories.timers.of('a'))!;
    await h.timers.finish('a');
    // As if the app had been killed just before the timer was cleared.
    await h.services.repositories.timers.save(timer);
    h.wait(60);
    await h.timers.finish('a');
    expect((await logged()).single.values['f'], const DurationValue(Duration(minutes: 20)));
    expect(await h.services.repositories.sessions.all(), hasLength(1));
  });

  test('without a usable tracker the session is still kept', () async {
    await h.base.addTracker();
    await h.add('a', edit: linked);
    await h.base.services.trackerService.archive('t');
    expect((await work('a', 10))!.entryId, isNull);
    expect(await logged(), isEmpty);
  });

  test('finishing or deleting a task finishes its timer, and only its own', () async {
    await h.add('a');
    await h.add('b');
    await h.timers.start('a');
    h.wait(10);
    await h.tasks.complete(<String>['b']);
    expect(await h.services.repositories.timers.all(), hasLength(1));
    await h.tasks.delete(<String>['a']);
    expect(await h.services.repositories.timers.all(), isEmpty);
    final session = (await h.services.repositories.sessions.all()).single;
    expect(session.elapsed, const Duration(minutes: 10));
  });

  test('deleting a session takes its entry along, and undo brings both back', () async {
    await h.base.addTracker();
    await h.add('a', edit: linked);
    final session = (await work('a', 10))!;
    final undo = await h.timers.deleteSession(session.id);
    expect(await logged(), isEmpty);
    expect(await h.services.repositories.sessions.all(), isEmpty);
    await undo.undo();
    expect(await logged(), hasLength(1));
    expect(await h.services.repositories.sessions.all(), hasLength(1));
  });
}
