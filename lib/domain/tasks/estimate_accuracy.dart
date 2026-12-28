import '../models/stored_record.dart';
import 'task.dart';
import 'task_session.dart';

/// How the time tasks take compares with the time they were given.
class EstimateAccuracy {
  /// Creates the figures.
  const EstimateAccuracy({required this.ratio, required this.taskCount});

  /// The median of actual over estimated time: 1 is spot on, 1.5 means
  /// tasks take half as long again as estimated, 0.8 means less time than
  /// thought.
  final double ratio;

  /// How many finished tasks the median is taken over.
  final int taskCount;

  /// The time spent on each task, keyed by task id. Deleted sessions are
  /// left out; a task without sessions has no key.
  static Map<String, Duration> actualByTask(Iterable<TaskSession> sessions) {
    final totals = <String, Duration>{};
    for (final session in sessions) {
      if (session.isDeleted) continue;
      totals[session.taskId] = (totals[session.taskId] ?? Duration.zero) + session.elapsed;
    }
    return totals;
  }

  /// The accuracy over the finished tasks of [tasks] that have both an
  /// estimate and time spent, or `null` when there is none.
  static EstimateAccuracy? of(Iterable<Task> tasks, Iterable<TaskSession> sessions) {
    final actual = actualByTask(sessions);
    final ratios = <double>[];
    for (final task in tasks) {
      final estimated = task.estimate?.inSeconds ?? 0;
      final spent = actual[task.id]?.inSeconds ?? 0;
      if (!task.isDone || task.isDeleted || estimated <= 0 || spent <= 0) continue;
      ratios.add(spent / estimated);
    }
    if (ratios.isEmpty) return null;
    ratios.sort();
    final middle = ratios.length ~/ 2;
    final median = ratios.length.isOdd ? ratios[middle] : (ratios[middle - 1] + ratios[middle]) / 2;
    return EstimateAccuracy(ratio: median, taskCount: ratios.length);
  }
}
