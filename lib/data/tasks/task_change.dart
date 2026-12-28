import '../../domain/tasks/tasks.dart';
import '../services/undo_token.dart';

/// What a use case did, on one task or on many: one step, undone as one.
class TaskChange {
  /// Creates the result.
  const TaskChange({required this.changed, required this.created, required this.undo});

  /// The tasks as they are now. Tasks the action did not apply to (already
  /// done, deleted, unknown) are not here, so its length is the number to
  /// show in the toast.
  final List<Task> changed;

  /// The next occurrences that were created for repeating tasks.
  final List<Task> created;

  /// Takes the whole step back. It reverts only what the action changed, so
  /// an edit made to another field in the meantime is kept. Time logged by a
  /// timer that the action finished stays logged.
  final UndoToken undo;

  /// Whether nothing was changed: there is nothing to announce or undo.
  bool get isEmpty => changed.isEmpty;
}
