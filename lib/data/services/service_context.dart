import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import '../../domain/ids.dart';
import '../repositories.dart';
import 'service_lanes.dart';

/// What every service needs: the data, the time, new ids and the current
/// logical-day rule.
class ServiceContext {
  /// Bundles the dependencies.
  const ServiceContext({
    required this.repositories,
    required this.clock,
    required this.ids,
    required this.currentLogicalDay,
  });

  /// The stored data.
  final Repositories repositories;

  /// The source of "now".
  final Clock clock;

  /// Makes ids for new records.
  final IdGenerator ids;

  /// Reads the logical-day rule. A function, because the day start hour is
  /// a setting the user can change while the app runs.
  final LogicalDay Function() currentLogicalDay;

  /// The logical-day rule in force.
  LogicalDay get logicalDay => currentLogicalDay();

  /// Runs [action] alone in [lane]; see [ServiceLane].
  Future<T> inLane<T>(ServiceLane lane, Future<T> Function() action) =>
      runInLane(repositories, lane, action);

  /// The present instant, in UTC, as records store it.
  DateTime now() => clock.now().toUtc();

  /// The logical date of the present moment.
  LogicalDate get today => logicalDay.today(clock);
}

/// Thrown when a service is asked to act on a record that does not exist or
/// has been deleted.
class RecordNotFoundException implements Exception {
  /// Creates the error for the record [id] of the given [kind].
  const RecordNotFoundException(this.kind, this.id);

  /// What was looked for: `tracker`, `entry` or `category`.
  final String kind;

  /// The id that was not found.
  final String id;

  @override
  String toString() => 'RecordNotFoundException: no $kind with id $id';
}
