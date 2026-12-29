import '../../domain/agenda/agenda.dart';
import '../../domain/agenda/appointment.dart';
import '../repositories.dart';

/// The stored appointments: series and their exceptions.
///
/// The two belong together, so what needs both is read and written in one
/// transaction: [watch], [snapshot] and [saveTogether].
abstract interface class AgendaRepository {
  /// The series on their own: single reads, soft delete, "recently deleted".
  RecordRepository<AppointmentSeries> get series;

  /// The exceptions on their own. Export and import use this.
  RecordRepository<AppointmentException> get exceptions;

  /// Every live series and exception: now, and again after each change. One
  /// edit gives one new snapshot, never a half-made one.
  Stream<AgendaSnapshot> watch();

  /// One-off read of every live series and exception.
  Future<AgendaSnapshot> snapshot();

  /// The live exceptions of the series [seriesId].
  Future<List<AppointmentException>> exceptionsOf(String seriesId);

  /// Stores all of these records and removes the series and exceptions with
  /// the ids in [removed] for good, or, on failure, does nothing.
  Future<void> saveTogether({
    Iterable<AppointmentSeries> series,
    Iterable<AppointmentException> exceptions,
    Iterable<String> removed,
  });

  /// Removes for good what was deleted before [cutoff], and every exception
  /// of a series removed.
  Future<void> purgeDeletedBefore(DateTime cutoff);
}
