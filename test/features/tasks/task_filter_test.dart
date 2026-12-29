import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/tasks/logic/task_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/tasks/task_fixtures.dart';
import '../../support/domain_fixtures.dart';

void main() {
  final task = taskOn(10).copyWith(
    title: 'مراجعة الفيزياء',
    listId: 'uni',
    tags: <String>['Exam', 'week'],
    priority: TaskPriority.high,
    subtasks: const <Subtask>[Subtask(id: 's', title: 'Chapter 4')],
  );
  const lists = <String>{'uni', 'home'};

  test('every condition must hold', () {
    bool allows(TaskFilter filter) => filter.allows(task, lists);
    expect(allows(const TaskFilter()), isTrue);
    expect(allows(const TaskFilter(listId: 'uni')), isTrue);
    expect(allows(const TaskFilter(listId: 'home')), isFalse);
    expect(allows(const TaskFilter(tags: <String>{'exam', 'week'})), isTrue);
    expect(allows(const TaskFilter(tags: <String>{'exam', 'other'})), isFalse);
    expect(allows(const TaskFilter(priorities: <TaskPriority>{TaskPriority.high})), isTrue);
    expect(allows(const TaskFilter(priorities: <TaskPriority>{TaskPriority.none})), isFalse);
    expect(allows(const TaskFilter(query: 'الفيزيا chapter')), isTrue);
    expect(allows(const TaskFilter(query: 'chemistry')), isFalse);
  });

  test('a task of a deleted list counts as in none', () {
    const none = TaskFilter(listId: TaskFilter.noList);
    expect(none.allows(task, lists), isFalse);
    expect(none.allows(task, const <String>{'home'}), isTrue);
  });

  test('open tasks fall into parts by their work date', () {
    TaskBucket bucket(int? day) => TaskBucket.of(taskOn(day), dec(10));
    expect(bucket(9), TaskBucket.leftOver);
    expect(bucket(10), TaskBucket.today);
    expect(bucket(11), TaskBucket.tomorrow);
    expect(bucket(17), TaskBucket.soon);
    expect(bucket(18), TaskBucket.later);
    expect(bucket(null), TaskBucket.unplanned);
  });
}
