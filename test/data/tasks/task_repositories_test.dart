import 'package:disciline/data/tasks/tasks_data.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'task_harness.dart';

void main() {
  late TaskHarness h;
  late TaskRepositories repos;
  setUp(() async {
    h = await TaskHarness.open();
    repos = h.services.repositories;
  });
  tearDown(() => h.close());

  Set<String> ids(List<Task> tasks) => tasks.map((t) => t.id).toSet();

  test('each stream holds its own tasks', () async {
    await h.add('old', day: 8);
    await h.add('today', day: 10);
    await h.add('ticked', day: 10);
    await h.add('free');
    await h.add('gone', day: 8);
    await h.tasks.complete(<String>['ticked']);
    await h.tasks.delete(<String>['gone']);
    expect(ids(await repos.tasks.watchAll().first), <String>{'old', 'today', 'ticked', 'free'});
    expect(ids(await repos.tasks.watchOpen().first), <String>{'old', 'today', 'free'});
    expect(ids(await repos.tasks.watchPlan(dec(10)).first), <String>{'today', 'ticked'});
    expect(ids(await repos.tasks.watchLeftOver(dec(10)).first), <String>{'old'});
    expect(ids(await repos.tasks.watchDeleted().first), <String>{'gone'});
  });

  test('a watched task follows its changes', () async {
    await h.add('a');
    final titles = repos.tasks.watch('a').map((task) => task?.isDone);
    final seen = expectLater(titles, emitsInOrder(<bool>[false, true]));
    await pumpEventQueue();
    await h.tasks.complete(<String>['a']);
    await seen;
    expect(await repos.tasks.watch('nope').first, isNull);
  });

  test('sessions are read by range', () async {
    await h.add('a');
    for (final day in <int>[9, 10, 12]) {
      h.base.goTo(day);
      await h.timers.start('a');
      h.wait(1);
      await h.timers.finish('a');
    }
    final range = await repos.sessions.watchRange(dec(9), dec(10)).first;
    expect(range.map((s) => s.day), <Object>[dec(9), dec(10)]);
  });

  test('lists: create, edit, reorder, delete with undo', () async {
    final lists = h.services.lists;
    final a = await lists.create(name: ' Home ', color: 1);
    final b = await lists.create(name: 'Work', color: 2);
    await h.add('task', edit: (t) => t.copyWith(listId: a.id));
    expect((a.name, a.sortOrder, b.sortOrder), ('Home', 0, 1));
    expect((await lists.update(b.id, color: 3)).color, 3);
    await lists.reorder(<String>[b.id, a.id]);
    Future<List<String>> names() async =>
        (await repos.lists.watchAll().first).map((l) => l.name).toList();
    expect(await names(), <String>['Work', 'Home']);
    final undo = await lists.delete(a.id);
    expect(await names(), <String>['Work']);
    expect((await h.read('task')).listId, a.id);
    await undo.undo();
    expect(await names(), <String>['Work', 'Home']);
  });
}
