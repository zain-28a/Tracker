import 'dart:convert';

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/models/json.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'task_fixtures.dart';

Object? throughJson(Object? value) => jsonDecode(jsonEncode(value));

void main() {
  final full = Task(
    id: 'a',
    title: 'مراجعة فيزياء',
    note: 'chapter 3',
    listId: 'l',
    tags: const <String>['جامعة', 'exam'],
    priority: TaskPriority.high,
    workDate: TaskDate(dec(12), minutes: 17 * 60),
    deadline: TaskDate(dec(15)),
    estimate: const Duration(minutes: 90),
    subtasks: const <Subtask>[
      Subtask(id: 's1', title: 'read', isDone: true),
      Subtask(id: 's2', title: 'solve'),
    ],
    recurrence: Recurrence(
      unit: RecurrenceUnit.week,
      weekdays: const <int>{DateTime.sunday, DateTime.tuesday},
      until: LogicalDate(2027, 1, 31),
    ),
    occurrence: TaskOccurrence(seriesId: 'series', start: dec(1), date: dec(10), minutes: 1020),
    trackerId: 't',
    postponements: <Postponement>[
      Postponement(from: TaskDate(dec(10)), to: null, at: DateTime.utc(2026, 12, 11), day: dec(11)),
      Postponement(
        from: TaskDate(dec(11), minutes: 60),
        to: TaskDate(dec(12)),
        at: DateTime.utc(2026, 12, 11),
        day: dec(11),
      ),
    ],
    completion: completionOn(12, quality: 4),
    createdAt: fixtureInstant,
    updatedAt: fixtureInstant,
    deletedAt: DateTime.utc(2026, 12, 20),
  );

  test('a full and a bare task survive JSON', () {
    expect(Task.fromJson(throughJson(full.toJson())), full);
    expect(Task.fromJson(throughJson(taskOn(null).toJson())), taskOn(null));
  });

  test('lists, sessions and timers survive JSON', () {
    final list = TaskList(
      id: 'l',
      name: 'Study',
      color: 0xFF7C9EFF,
      sortOrder: 2,
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
    );
    expect(TaskList.fromJson(throughJson(list.toJson())), list);
    final session = sessionOf('a', 25).copyWith(entryId: 's');
    expect(TaskSession.fromJson(throughJson(session.toJson())), session);
    expect(session.ownsEntry, isTrue);
    final timer = TaskTimer.start(
      id: 'x',
      taskId: 'a',
      now: fixtureInstant,
      logicalDay: fiveAm,
    ).pause(fixtureInstant.add(const Duration(minutes: 3)));
    expect(TaskTimer.fromJson(throughJson(timer.toJson())), timer);
  });

  test('bad stored values are reported with their path', () {
    void rejects(Map<String, Object?> change, String path) => expect(
      () => Task.fromJson(<String, Object?>{...full.toJson(), ...change}, 'tasks[0]'),
      throwsA(isA<ModelFormatException>().having((e) => e.path, 'path', path)),
    );
    rejects(<String, Object?>{'priority': 'urgent'}, 'tasks[0].priority');
    rejects(<String, Object?>{
      'workDate': <String, Object?>{'date': '2026-12-12', 'minutes': 1440},
    }, 'tasks[0].workDate.minutes');
    rejects(<String, Object?>{
      'occurrence': <String, Object?>{...full.occurrence!.toJson(), 'minutes': -1},
    }, 'tasks[0].occurrence.minutes');
    rejects(<String, Object?>{
      'completion': <String, Object?>{...full.completion!.toJson(), 'quality': 6},
    }, 'tasks[0].completion.quality');
  });

  test('copyWith clears with null and keeps what is not passed', () {
    final cleared = full.copyWith(workDate: null, estimate: null, completion: null, listId: null);
    expect(
      (cleared.workDate, cleared.estimate, cleared.completion, cleared.listId),
      (null, null, null, null),
    );
    expect(cleared.deadline, full.deadline);
    expect(full.copyWith(), full);
  });

  group('TaskDate', () {
    test('a time before the day start belongs to the night that ends the day', () {
      final late = TaskDate(dec(10), minutes: 2 * 60);
      expect(late.startIn(fiveAm), DateTime(2026, 12, 11, 2));
      expect(TaskDate.fromInstant(DateTime(2026, 12, 11, 2), fiveAm), late);
      final evening = TaskDate(dec(10), minutes: 18 * 60 + 30);
      expect(evening.startIn(fiveAm), DateTime(2026, 12, 10, 18, 30));
      expect(TaskDate.fromInstant(DateTime(2026, 12, 10, 18, 30), fiveAm), evening);
    });

    test('without a time it covers the whole logical day', () {
      expect(TaskDate(dec(10)).startIn(fiveAm), DateTime(2026, 12, 10, 5));
      expect(TaskDate(dec(10)).endIn(fiveAm), DateTime(2026, 12, 11, 5));
    });
  });

  group('deadlines', () {
    final task = taskOn(9).copyWith(deadline: TaskDate(dec(10)));

    test('a dated deadline passes when its logical day ends', () {
      expect(task.isPastDeadline(DateTime(2026, 12, 11, 4, 59), fiveAm), isFalse);
      expect(task.isPastDeadline(DateTime(2026, 12, 11, 5), fiveAm), isTrue);
      expect(task.timeToDeadline(DateTime(2026, 12, 11, 3), fiveAm), const Duration(hours: 2));
      expect(taskOn(9).timeToDeadline(DateTime(2026, 12, 11), fiveAm), isNull);
    });

    test('a finished task is never past its deadline', () {
      final done = task.copyWith(completion: completionOn(12));
      expect(done.isPastDeadline(DateTime(2026, 12, 20), fiveAm), isFalse);
    });

    test('work planned after the deadline is noticed', () {
      expect(task.isPlannedPastDeadline(fiveAm), isFalse);
      expect(task.copyWith(workDate: TaskDate(dec(10))).isPlannedPastDeadline(fiveAm), isFalse);
      expect(
        task
            .copyWith(
              workDate: TaskDate(dec(10), minutes: 600),
              deadline: TaskDate(dec(10), minutes: 540),
            )
            .isPlannedPastDeadline(fiveAm),
        isTrue,
      );
    });
  });

  test('work on the day after a dated deadline is past it', () {
    final task = taskOn(11).copyWith(deadline: TaskDate(dec(10)));
    expect(task.isPlannedPastDeadline(fiveAm), isTrue);
    // 02:00 in the night after the 10th still belongs to the 10th.
    expect(
      task.copyWith(workDate: TaskDate(dec(10), minutes: 120)).isPlannedPastDeadline(fiveAm),
      isFalse,
    );
  });

  test('validation names every problem', () {
    expect(full.validate(), isEmpty);
    final bad = taskOn(null).copyWith(
      title: ' ',
      estimate: Duration.zero,
      subtasks: const <Subtask>[Subtask(id: 's', title: '')],
      recurrence: const Recurrence(unit: RecurrenceUnit.day),
    );
    expect(bad.validate(), TaskIssue.values.toSet());
  });

  test('tags are cleaned, matched without case, and ranked by use', () {
    expect(TaskTags.normalise(<String>[' #Home ', 'home', '', '#', 'جامعة']), <String>[
      'Home',
      'جامعة',
    ]);
    expect(TaskTags.without(<String>['Home', 'gym'], <String>['#HOME']), <String>['gym']);
    expect(
      TaskTags.inUse(<Task>[
        taskOn(1).copyWith(tags: <String>['gym']),
        taskOn(1).copyWith(tags: <String>['Home']),
        taskOn(1).copyWith(tags: <String>['home']),
        taskOn(1).copyWith(tags: <String>['gone'], deletedAt: fixtureInstant),
      ]),
      <String>['Home', 'gym'],
    );
  });

  test('a timer counts its runs, not its pauses, and never goes negative', () {
    DateTime at(int minute) => fixtureInstant.add(Duration(minutes: minute));
    var timer = TaskTimer.start(id: 'x', taskId: 'a', now: at(0), logicalDay: fiveAm);
    expect(timer.elapsed(at(-5)), Duration.zero);
    timer = timer.pause(at(10));
    expect(identical(timer.pause(at(12)), timer), isTrue);
    timer = timer.resume(at(30));
    expect(identical(timer.resume(at(31)), timer), isTrue);
    expect(timer.elapsed(at(35)), const Duration(minutes: 15));
    final paused = timer.pause(at(35)).finish(at(90));
    expect((paused.elapsed, paused.endedAt), (const Duration(minutes: 15), at(35)));
  });
}
