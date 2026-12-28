import '../../domain/models/stored_record.dart';
import '../../domain/tasks/tasks.dart';
import '../services/service_context.dart';
import '../services/undo_token.dart';
import 'task_lane.dart';
import 'task_repositories.dart';

/// The use cases on task lists.
class TaskListService {
  /// Creates the service.
  const TaskListService(this._context, this._tasks);

  final ServiceContext _context;
  final TaskRepositories _tasks;

  /// Creates a list named [name] at the end. [color] is 0xAARRGGBB.
  Future<TaskList> create({required String name, required int color}) =>
      runInTaskLane(_tasks, () async {
        final others = await _tasks.lists.all();
        final last = others.fold<int>(-1, (max, l) => l.sortOrder > max ? l.sortOrder : max);
        final now = _context.now();
        final list = TaskList(
          id: _context.ids.newId(),
          name: name.trim(),
          color: color,
          sortOrder: last + 1,
          createdAt: now,
          updatedAt: now,
        );
        await _tasks.lists.save(list);
        return list;
      });

  /// Changes the name, the colour or both of the list [id].
  Future<TaskList> update(String id, {String? name, int? color}) => runInTaskLane(_tasks, () async {
    final list = await _tasks.lists.get(id);
    if (list == null || list.isDeleted) throw RecordNotFoundException('task list', id);
    final updated = list.copyWith(name: name?.trim(), color: color, updatedAt: _context.now());
    await _tasks.lists.save(updated);
    return updated;
  });

  /// Soft-deletes the list and returns the token that undoes it. Its tasks
  /// are kept: they still name it, and are shown without a list until it is
  /// restored.
  Future<UndoToken> delete(String id) => runInTaskLane(_tasks, () async {
    await _tasks.lists.softDelete(<String>[id], _context.now());
    return UndoToken(() => restore(id));
  });

  /// Restores a deleted list, its tasks with it.
  Future<void> restore(String id) =>
      runInTaskLane(_tasks, () => _tasks.lists.restore(<String>[id], _context.now()));

  /// Sets the order of the lists to [orderedIds].
  Future<void> reorder(List<String> orderedIds) =>
      runInTaskLane(_tasks, () => _tasks.lists.reorder(orderedIds, _context.now()));
}
