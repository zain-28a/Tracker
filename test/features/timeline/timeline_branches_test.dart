import 'dart:math' as math;

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/data/tasks/tasks_data.dart';
import 'package:disciline/domain/models/models.dart' show FieldType;
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/timeline/timeline_model.dart';
import 'package:disciline/ui/timeline/engine/branch_lanes.dart';
import 'package:disciline/ui/timeline/engine/timeline_index.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

/// Tasks of one tracker, postponed and edited through the services as the
/// screens do, and the branches the timeline makes of them.
void main() {
  const rule = LogicalDay();
  late DataHarness app;
  late String id;

  TaskDate on(int day, [int? hour]) => TaskDate(dec(day), minutes: hour == null ? null : hour * 60);

  TaskServiceCalls calls() => TaskServiceCalls(app);

  Future<TimelineIndex> index() async {
    final tasks = await app.services.repositories.tasks.tasks.watchAll().first;
    final now = app.clock.now();
    final model = TimelineModel.of(
      rule: rule,
      now: now,
      trackers: [trackerWith(type: FieldType.timeRange)],
      entries: const [],
      sessions: const [],
      lists: const [],
      tasks: tasks,
      appointments: const [],
    );
    return TimelineIndex(model.data, msOf(now), rule);
  }

  Future<BranchExtent?> branch() async =>
      (await index()).branches.where((b) => b.id == TaskItem.idOf(id)).firstOrNull;

  Future<void> expectBranch(DateTime from, DateTime to, {bool isOpen = false}) async {
    final found = await branch();
    expect(found, isNotNull);
    expect(DateTime.fromMillisecondsSinceEpoch(found!.fromMs.round()), from);
    expect(DateTime.fromMillisecondsSinceEpoch(found.toMs.round()), to);
    expect(found.isOpen, isOpen);
  }

  setUp(() async {
    app = await DataHarness.open();
    await app.addTracker();
    app.goTo(9, 9);
  });

  test('a branch never begins before its task was there', () async {
    id = await calls().add('Math', on(1));
    await expectBranch(DateTime(2026, 12, 9, 9), DateTime(2026, 12, 9, 9), isOpen: true);
    app.goTo(10);
    await calls().plan(id, 11);
    await calls().plan(id, 12);
    await calls().plan(id, 15);
    await expectBranch(DateTime(2026, 12, 9, 9), DateTime(2026, 12, 15, 17));
  });

  test('another time on the same day makes no branch', () async {
    id = await calls().add('Math', on(9, 13));
    app.goTo(9, 15);
    expect((await branch())!.isOpen, isTrue);
    await calls().move(id, on(9, 18));
    expect(await branch(), isNull);
    await calls().move(id, on(9));
    expect(await branch(), isNull);
    expect((await index()).points.values.single.postponements, 0);
  });

  test('it leaves where the task was, whether that and the new date have a time or not', () async {
    id = await calls().add('Math', on(10));
    await calls().move(id, on(12, 9));
    // The middle of the day, where the thread puts what has no time.
    await expectBranch(DateTime(2026, 12, 10, 17), DateTime(2026, 12, 12, 9));
    await calls().delete(id);
    id = await calls().add('Physics', on(10, 13));
    await calls().move(id, on(12));
    await expectBranch(DateTime(2026, 12, 10, 13), DateTime(2026, 12, 12, 17));
  });

  test('brought back, a task has no branch and starts afresh from there', () async {
    id = await calls().add('Math', on(12));
    await calls().plan(id, 14);
    await calls().plan(id, 12);
    expect(await branch(), isNull);
    await calls().plan(id, 10);
    expect(await branch(), isNull);
    await calls().plan(id, 11);
    await expectBranch(DateTime(2026, 12, 10, 17), DateTime(2026, 12, 11, 17));
  });

  test('a new deadline or title changes no branch', () async {
    id = await calls().add('Math', on(9));
    app.goTo(10);
    await calls().plan(id, 11);
    final before = await branch();
    await calls().edit(id, (t) => t.copyWith(deadline: on(14), title: 'Maths'));
    final after = await branch();
    expect((after!.fromMs, after.toMs), (before!.fromMs, before.toMs));
    expect(after.postponements, 1);
  });

  test('out of the plan there is no branch; planned again it goes on', () async {
    id = await calls().add('Math', on(9, 13));
    app.goTo(10);
    await calls().unplan(id);
    expect(await branch(), isNull);
    await calls().plan(id, 12);
    await expectBranch(DateTime(2026, 12, 9, 13), DateTime(2026, 12, 12, 17));
  });

  test('finished it ends there, reopened it runs on, deleted it is gone', () async {
    id = await calls().add('Math', on(9, 13));
    app.goTo(10);
    await calls().move(id, on(11, 9));
    app.goTo(12);
    await expectBranch(DateTime(2026, 12, 9, 13), DateTime(2026, 12, 12, 12), isOpen: true);
    await app.services.tasks.tasks.complete([id]);
    await expectBranch(DateTime(2026, 12, 9, 13), DateTime(2026, 12, 12, 12));
    app.goTo(13);
    await app.services.tasks.tasks.reopen([id]);
    await expectBranch(DateTime(2026, 12, 9, 13), DateTime(2026, 12, 13, 12), isOpen: true);
    await calls().delete(id);
    expect(await branch(), isNull);
  });

  test('whatever is done to many tasks, every branch has its bounds and its own lane', () async {
    for (var seed = 0; seed < 12; seed++) {
      final random = math.Random(seed);
      final tasks = app.services.tasks.tasks;
      final ids = <String>[];
      for (var day = 9; day < 20; day++) {
        app.goTo(day, 8 + random.nextInt(12));
        TaskDate date() => on(
          math.max(1, day - 3 + random.nextInt(9)),
          random.nextBool() ? null : 7 + random.nextInt(15),
        );
        for (var i = 0; i < 4; i++) {
          if (ids.length < 6) ids.add(await calls().add('Task ${ids.length}', date()));
          final one = ids[random.nextInt(ids.length)];
          switch (random.nextInt(8)) {
            case 0:
              await tasks.complete([one]);
            case 1:
              await tasks.reopen([one]);
            case 2:
              await calls().unplan(one);
            case 3:
              await calls().edit(one, (t) => t.copyWith(workDate: date(), deadline: date()));
            case 4:
              final undone = await tasks.reschedule(one, date());
              await undone.undo.undo();
            default:
              await tasks.reschedule(one, date());
          }
        }
        final shown = await index();
        final now = msOf(app.clock.now());
        for (final b in shown.branches) {
          final point = shown.points[b.id]!;
          final reason = 'seed $seed, day $day, ${point.title}';
          expect(b.fromMs, greaterThanOrEqualTo(msOf(point.since!)), reason: reason);
          expect(b.fromMs, lessThanOrEqualTo(b.toMs), reason: reason);
          expect(b.toMs, b.isOpen ? now : shown.anchors[b.id], reason: reason);
          if (!b.isOpen) expect(point.postponements, greaterThan(0), reason: reason);
        }
        final lanes = shown.lanes(4, easyLanes: 3);
        for (final a in shown.branches) {
          for (final b in shown.branches) {
            if (identical(a, b) || !a.overlaps(b)) continue;
            final lane = lanes.laneOf[a.id];
            if (lane != null) expect(lane, isNot(lanes.laneOf[b.id]), reason: 'seed $seed');
          }
          if (a.isOpen) {
            expect(lanes.laneOf.containsKey(a.id) || lanes.folded.contains(a.id), isTrue);
          }
        }
      }
      for (final one in ids) {
        await calls().delete(one);
      }
    }
  });
}

/// The task actions of the screens, in short.
class TaskServiceCalls {
  /// Calls the services of [app].
  const TaskServiceCalls(this.app);

  /// The services and their clock.
  final DataHarness app;

  TaskService get _tasks => app.services.tasks.tasks;

  /// Creates a task of the one tracker, planned for [date].
  Future<String> add(String title, TaskDate date) async {
    final draft = _tasks.draft(title: title);
    return (await _tasks.save(draft.copyWith(workDate: date, trackerId: 't'))).id;
  }

  /// Puts a task on another day, as the postpone button does.
  Future<void> plan(String id, int day) => _tasks.planFor([id], dec(day));

  /// Drags a task.
  Future<void> move(String id, TaskDate to) => _tasks.reschedule(id, to);

  /// Takes a task out of the plan.
  Future<void> unplan(String id) => _tasks.unplan([id]);

  /// Deletes a task.
  Future<void> delete(String id) => _tasks.delete([id]);

  /// Saves a task as the editor does.
  Future<void> edit(String id, Task Function(Task task) change) async =>
      _tasks.save(change((await app.services.repositories.tasks.tasks.get(id))!));
}
