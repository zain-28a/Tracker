import '../agenda/serial_queue.dart';
import '../repositories.dart';
import '../tasks/task_lane.dart';
import 'service_lanes.dart';

/// Runs [action] while no other use case writes: in every queue at once, in the
/// order the services take them. What a use case has read is then never
/// replaced before it writes. [action] must not call a service, nor wait for
/// anything slow.
Future<T> runAlone<T>(Repositories repositories, Future<T> Function() action) {
  final queues = <Future<T> Function(Future<T> Function() inner)>[
    (inner) => runInTaskLane(repositories.tasks, inner),
    for (final lane in ServiceLane.values) (inner) => runInLane(repositories, lane, inner),
    SerialQueue.of(repositories.agenda).run,
    SerialQueue.of(repositories.noteFolders).run,
    SerialQueue.of(repositories.notes).run,
    SerialQueue.of(repositories.weekReviews).run,
  ];
  return queues.reversed.fold(
    action,
    (inner, enter) =>
        () => enter(inner),
  )();
}
