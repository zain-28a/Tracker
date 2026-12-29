import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import '../../domain/agenda/agenda.dart';
import '../../domain/agenda/appointment.dart';
import '../../domain/agenda/appointment_details.dart';
import '../../domain/agenda/occurrence.dart';
import '../../domain/agenda/series_editor.dart';
import '../../domain/ids.dart';
import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/recurrence/recurrence.dart';
import '../services/service_context.dart';
import '../services/undo_token.dart';
import 'agenda_repository.dart';
import 'serial_queue.dart';

/// Thrown when an appointment cannot be saved as it is.
class AppointmentValidationException implements Exception {
  /// Creates the error.
  const AppointmentValidationException(this.issues);

  /// What is wrong.
  final Set<AppointmentIssue> issues;

  @override
  String toString() =>
      'AppointmentValidationException: ${issues.map((issue) => issue.name).join(', ')}';
}

/// The use cases on appointments. Screens read occurrences here and make
/// every change here; nothing else has to know about series and exceptions.
class AppointmentService {
  /// Creates the service. [currentLogicalDay] is a function because the
  /// start hour of the day is a setting that can change while the app runs.
  AppointmentService({
    required this._repository,
    required this._clock,
    required this._ids,
    required this._currentLogicalDay,
  });

  final AgendaRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  final LogicalDay Function() _currentLogicalDay;
  late final SerialQueue _queue = SerialQueue.of(_repository);

  DateTime get _now => _clock.now().toUtc();

  /// The whole agenda: now, and again after each change. Ask it for as many
  /// ranges as needed; the timeline does this while it is scrolled.
  Stream<Agenda> watchAgenda() => _repository.watch().map(_agenda);

  /// What touches the logical days from [first] to [last], both included.
  Stream<List<AppointmentOccurrence>> watchDays(LogicalDate first, LogicalDate last) =>
      watchAgenda().map((agenda) => agenda.onDays(first, last));

  /// The reminders to give from [from] to [to] (exclusive), in order: what
  /// the notification scheduler plans from.
  Future<List<DueReminder>> remindersBetween(DateTime from, DateTime to) async =>
      _agenda(await _repository.snapshot()).remindersBetween(from, to);

  Agenda _agenda(AgendaSnapshot snapshot) => Agenda(snapshot, logicalDay: _currentLogicalDay());

  /// Adds an appointment. When [recurrence] does not fall on the date given,
  /// the first occurrence is the next date it does fall on.
  ///
  /// Throws [AppointmentValidationException].
  Future<AppointmentSeries> create(AppointmentDetails details, {Recurrence? recurrence}) {
    final clean = _checked(details);
    return _queue.run(() async {
      final now = _now;
      final series = AppointmentSeries(
        id: _ids.newId(),
        details: clean,
        recurrence: recurrence,
        createdAt: now,
        updatedAt: now,
      );
      final dates = series.dates.aligned() ?? _neverHappens();
      final aligned = series.withDates(dates, updatedAt: now);
      await _repository.saveTogether(series: <AppointmentSeries>[aligned]);
      return aligned;
    });
  }

  /// Gives [occurrence] the details [edited], for this one, this and the
  /// following ones, or all; see [SeriesEditor] for what spreads. Ask the
  /// user for [scope] when [SeriesEditor.scopesFor] offers more than one.
  ///
  /// Pass [recurrence] only when the user could change it; `null` stops the
  /// repeating. Throws [AppointmentValidationException], and
  /// [RecordNotFoundException] when the occurrence is gone.
  Future<UndoToken> edit(
    AppointmentOccurrence occurrence,
    AppointmentDetails edited, {
    required EditScope scope,
    Object? recurrence = unset,
  }) {
    final clean = _checked(edited);
    return _change(
      occurrence,
      (editor) =>
          editor.edit(occurrence.date, clean, scope: scope, recurrence: recurrence) ??
          _neverHappens(),
    );
  }

  /// Deletes [occurrence] alone, with the following ones, or the whole
  /// series.
  Future<UndoToken> delete(AppointmentOccurrence occurrence, {required EditScope scope}) =>
      _change(occurrence, (editor) => editor.delete(occurrence.date, scope: scope));

  /// Deletes the whole series [seriesId] by its id. Screens that hold an
  /// occurrence use [delete].
  Future<void> deleteSeries(String seriesId) =>
      _queue.run(() => _repository.series.softDelete(<String>[seriesId], _now));

  /// The deleted appointments, most recently deleted first.
  Stream<List<AppointmentSeries>> watchDeleted() => _repository.series.watchDeleted();

  /// Brings back the whole series [seriesId] from "recently deleted".
  Future<void> restore(String seriesId) =>
      _queue.run(() => _repository.series.restore(<String>[seriesId], _now));

  /// Removes for good what was deleted before [cutoff].
  Future<void> purgeDeletedBefore(DateTime cutoff) =>
      _queue.run(() => _repository.purgeDeletedBefore(cutoff));

  Future<UndoToken> _change(
    AppointmentOccurrence occurrence,
    AgendaPlan Function(SeriesEditor editor) decide,
  ) => _queue.run(() async {
    // The occurrence may be older than the stored series: decide on the
    // records as they are now.
    final series = await _repository.series.get(occurrence.series.id);
    if (series == null || series.isDeleted || !series.dates.includes(occurrence.date)) {
      throw RecordNotFoundException('appointment', occurrence.key);
    }
    final exceptions = await _repository.exceptionsOf(series.id);
    if (Agenda.exceptionsBySeries(exceptions)[series.id]?[occurrence.date]?.isCancelled ?? false) {
      throw RecordNotFoundException('appointment', occurrence.key);
    }
    final plan = decide(
      SeriesEditor(series: series, exceptions: exceptions, now: _now, newId: _ids.newId),
    );
    return _apply(plan);
  });

  /// Stores [plan] and returns the way back: records that existed return to
  /// what they were, stamped again so that sync sees the undo as the newest
  /// change. New ones, such as the second half of a split series, go for good:
  /// the user never made them and must not find them among the deleted things.
  Future<UndoToken> _apply(AgendaPlan plan) async {
    final seriesBefore = <AppointmentSeries, AppointmentSeries?>{
      for (final record in plan.series) record: await _repository.series.get(record.id),
    };
    final exceptionsBefore = <AppointmentException, AppointmentException?>{
      for (final record in plan.exceptions) record: await _repository.exceptions.get(record.id),
    };
    if (!plan.isEmpty) {
      await _repository.saveTogether(series: plan.series, exceptions: plan.exceptions);
    }
    return UndoToken(
      () => _queue.run(() {
        final now = _now;
        return _repository.saveTogether(
          series: <AppointmentSeries>[
            for (final before in seriesBefore.values) ?before?.copyWith(updatedAt: now),
          ],
          exceptions: <AppointmentException>[
            for (final before in exceptionsBefore.values) ?before?.copyWith(updatedAt: now),
          ],
          removed: <String>[
            for (final MapEntry(key: after, value: before) in seriesBefore.entries)
              if (before == null) after.id,
            for (final MapEntry(key: after, value: before) in exceptionsBefore.entries)
              if (before == null) after.id,
          ],
        );
      }),
    );
  }

  AppointmentDetails _checked(AppointmentDetails details) {
    final issues = details.validate();
    if (issues.isNotEmpty) throw AppointmentValidationException(issues);
    return details.copyWith(title: details.title.trim(), place: details.place.trim());
  }

  static Never _neverHappens() =>
      throw const AppointmentValidationException(<AppointmentIssue>{AppointmentIssue.neverHappens});
}
