// Repeating tasks through the services: the series must neither lose a date
// nor hold one twice, whatever the user takes back.

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'task_harness.dart';

void main() {
  late TaskHarness h;
  setUp(() async => h = await TaskHarness.open());
  tearDown(() => h.close());

  const daily = Recurrence(unit: RecurrenceUnit.day);
  Future<Task> repeating(int day, {Recurrence rule = daily, int? minutes}) => h.add(
    'a',
    edit: (t) => t.copyWith(
      recurrence: rule,
      workDate: TaskDate(dec(day), minutes: minutes),
    ),
  );
  Future<Task> finish(String id) async => (await h.tasks.complete(<String>[id])).created.single;
  Future<List<LogicalDate>> openDays() async =>
      <LogicalDate>[for (final task in await h.stored.watchOpen().first) task.workDate!.date]
        ..sort();

  test('a monthly task on the 31st visits every month end and comes back to the 31st', () async {
    await repeating(31, rule: const Recurrence(unit: RecurrenceUnit.month));
    h.base.clock.time = DateTime(2026, 12, 31, 12);
    var id = 'a';
    final days = <String>[];
    for (var i = 0; i < 4; i++) {
      final next = await finish(id);
      id = next.id;
      days.add('${next.workDate!.date}');
      final due = next.workDate!.date;
      // Finished in the night after its day, before 05:00.
      h.base.clock.time = DateTime(due.year, due.month, due.day + 1, 4, 59);
    }
    expect(days, <String>['2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30']);
  });

  test('a series ends with its count and with its last date', () async {
    await repeating(10, rule: daily.copyWith(count: 2));
    final second = await finish('a');
    expect((await h.tasks.complete(<String>[second.id])).created, isEmpty);
    await h.add(
      'u',
      day: 10,
      edit: (t) => t.copyWith(recurrence: daily.copyWith(until: dec(10))),
    );
    expect((await h.tasks.complete(<String>['u'])).created, isEmpty);
  });

  test('finishing at 04:59 and at 05:00 asks for different days', () async {
    await repeating(10);
    h.base.goTo(11, 4, 59);
    final next = await finish('a');
    expect(next.workDate!.date, dec(11));
    h.base.goTo(12, 5);
    expect((await finish(next.id)).workDate!.date, dec(13));
  });

  test('finishing an old occurrence again does not repeat a later finished one', () async {
    await repeating(10, rule: daily.copyWith(until: dec(11)));
    final last = await finish('a');
    await h.tasks.complete(<String>[last.id]);
    await h.tasks.reopen(<String>['a']);
    expect((await h.tasks.complete(<String>['a'])).created, isEmpty);
  });

  test('a series that was ended is not revived by an earlier occurrence', () async {
    await repeating(10);
    final next = await finish('a');
    await h.tasks.delete(<String>[next.id], endSeries: true);
    await h.tasks.reopen(<String>['a']);
    expect((await h.tasks.complete(<String>['a'])).created, isEmpty);
  });

  test('reopening an older occurrence leaves the present one alone', () async {
    await repeating(10);
    final second = await finish('a');
    h.base.goTo(11);
    final third = await finish(second.id);
    h.base.goTo(12);
    await h.tasks.reopen(<String>['a']);
    expect(await h.liveIds(), <String>{'a', second.id, third.id});
    expect(await openDays(), <Object>[dec(10), dec(12)]);
    expect((await h.tasks.complete(<String>['a'])).created, isEmpty);
  });

  test('undoing a reopening after finishing again does not double the next one', () async {
    await repeating(10);
    await finish('a');
    final reopened = await h.tasks.reopen(<String>['a']);
    await finish('a');
    await reopened.undo.undo();
    expect(await openDays(), <Object>[dec(11)]);
  });

  test('restoring a dropped occurrence takes its unused successor away', () async {
    await repeating(10);
    await h.tasks.delete(<String>['a']);
    expect(await openDays(), <Object>[dec(11)]);
    await h.tasks.restore(<String>['a']);
    expect(await openDays(), <Object>[dec(10)]);
  });

  test('restoring a finished occurrence leaves the open one alone', () async {
    await repeating(10);
    final next = await finish('a');
    await h.tasks.delete(<String>['a']);
    await h.tasks.restore(<String>['a']);
    expect(await h.liveIds(), <String>{'a', next.id});
  });

  test('ending the series from a finished occurrence drops the open one, undone as one', () async {
    await repeating(10);
    final next = await finish('a');
    final change = await h.tasks.delete(<String>['a'], endSeries: true);
    expect(await h.liveIds(), isEmpty);
    await change.undo.undo();
    expect(await h.liveIds(), <String>{'a', next.id});
  });

  test('finishing two open occurrences together creates one next, in either order', () async {
    for (final reversed in <bool>[false, true]) {
      final h2 = await TaskHarness.open();
      await h2.add('a', day: 7, edit: (t) => t.copyWith(recurrence: daily));
      final next = (await h2.tasks.delete(<String>['a'])).created.single;
      await h2.tasks.tag(<String>[next.id], add: <String>['used']);
      h2.wait(1);
      await h2.tasks.restore(<String>['a']);
      final ids = <String>['a', next.id];
      final change = await h2.tasks.complete(reversed ? ids.reversed : ids);
      expect(change.created.map((t) => t.workDate!.date), <Object>[dec(11)]);
      await h2.close();
    }
  });

  group('moving the whole series', () {
    test('takes the new time along', () async {
      final task = await repeating(10, minutes: 540);
      await h.tasks.save(
        task.copyWith(workDate: TaskDate(dec(12), minutes: 1080)),
        moveSeries: true,
      );
      expect((await finish('a')).workDate, TaskDate(dec(13), minutes: 1080));
    });

    test('does not lengthen a counted one', () async {
      await repeating(10, rule: daily.copyWith(count: 3));
      final second = await finish('a');
      await h.tasks.save(second.copyWith(workDate: TaskDate(dec(14))), moveSeries: true);
      final third = await finish(second.id);
      expect(third.workDate!.date, dec(15));
      expect((await h.tasks.complete(<String>[third.id])).created, isEmpty);
    });

    test('changes no date when the date is the same', () async {
      await repeating(31, rule: const Recurrence(unit: RecurrenceUnit.month));
      h.base.clock.time = DateTime(2027, 1, 31, 12);
      final february = await finish('a');
      expect(february.workDate!.date, LogicalDate(2027, 2, 28));
      await h.tasks.save(february.copyWith(note: 'n'), moveSeries: true);
      expect((await finish(february.id)).workDate!.date, LogicalDate(2027, 3, 31));
    });
  });

  test('taking a timed occurrence out of the plan keeps the time of the series', () async {
    await repeating(10, minutes: 540);
    await h.tasks.unplan(<String>['a']);
    expect((await finish('a')).workDate, TaskDate(dec(11), minutes: 540));
  });

  test('dragging to another hour moves this occurrence, editing the time all later', () async {
    await repeating(10, minutes: 540);
    await h.tasks.reschedule('a', TaskDate(dec(10), minutes: 900));
    final next = await finish('a');
    expect(next.workDate, TaskDate(dec(11), minutes: 540));
    await h.tasks.save(next.copyWith(workDate: TaskDate(dec(11), minutes: 600)));
    expect((await finish(next.id)).workDate, TaskDate(dec(12), minutes: 600));
  });

  test('a deadline the user removed does not come back', () async {
    final task = await h.add(
      'a',
      edit: (t) => t.copyWith(deadline: TaskDate(dec(10)), recurrence: daily),
    );
    await h.tasks.save(task.copyWith(deadline: null, workDate: TaskDate(dec(10))));
    final next = await finish('a');
    expect((next.workDate, next.deadline), (TaskDate(dec(11)), null));
  });
}
