import 'dart:async';

import 'package:sembast/sembast.dart';

import '../../domain/agenda/agenda.dart';
import '../../domain/agenda/appointment.dart';
import '../sembast/sembast_records.dart';
import 'agenda_repository.dart';

/// [AgendaRepository] on sembast, in the stores `appointments` and
/// `appointmentExceptions` of the app's database.
class SembastAgendaRepository implements AgendaRepository {
  /// Uses the open [database].
  SembastAgendaRepository(this.database)
    : series = SembastRecords<AppointmentSeries>(
        database,
        'appointments',
        AppointmentSeries.fromJson,
      ),
      exceptions = SembastRecords<AppointmentException>(
        database,
        'appointmentExceptions',
        AppointmentException.fromJson,
      );

  /// The open database.
  final Database database;

  @override
  final SembastRecords<AppointmentSeries> series;

  @override
  final SembastRecords<AppointmentException> exceptions;

  static final Finder _live = Finder(filter: SembastRecords.live);

  @override
  Future<AgendaSnapshot> snapshot() => database.transaction(
    (txn) async => AgendaSnapshot(
      series: series.decodeAll(await series.store.find(txn, finder: _live)),
      exceptions: exceptions.decodeAll(await exceptions.store.find(txn, finder: _live)),
    ),
  );

  @override
  Stream<AgendaSnapshot> watch() {
    late final StreamController<AgendaSnapshot> controller;
    final subscriptions = <StreamSubscription<void>>[];
    AgendaSnapshot? last;
    var reading = false;
    var stale = false;

    // The two stores report separately. Each report only asks for a fresh
    // read of both, so a listener never sees one half of an edit.
    Future<void> refresh() async {
      stale = true;
      if (reading) return;
      reading = true;
      try {
        while (stale && !controller.isClosed) {
          stale = false;
          final next = await snapshot();
          if (controller.isClosed || next == last) continue;
          last = next;
          controller.add(next);
        }
      } on Object catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      } finally {
        reading = false;
      }
    }

    controller = StreamController<AgendaSnapshot>(
      onListen: () {
        for (final store in [series.store, exceptions.store]) {
          subscriptions.add(
            store
                .query(finder: _live)
                .onSnapshots(database)
                .listen((_) => unawaited(refresh()), onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  Future<List<AppointmentException>> exceptionsOf(String seriesId) => exceptions.find(
    Filter.and(<Filter>[SembastRecords.live, Filter.equals('seriesId', seriesId)]),
  );

  @override
  Future<void> saveTogether({
    Iterable<AppointmentSeries> series = const <AppointmentSeries>[],
    Iterable<AppointmentException> exceptions = const <AppointmentException>[],
    Iterable<String> removed = const <String>[],
  }) => database.transaction((txn) async {
    for (final record in series) {
      await this.series.store.record(record.id).put(txn, record.toJson());
    }
    for (final record in exceptions) {
      await this.exceptions.store.record(record.id).put(txn, record.toJson());
    }
    for (final id in removed) {
      await this.series.store.record(id).delete(txn);
      await this.exceptions.store.record(id).delete(txn);
    }
  });

  @override
  Future<void> purgeDeletedBefore(DateTime cutoff) async {
    final purged = await series.purgeDeletedBefore(cutoff);
    await exceptions.purgeDeletedBefore(cutoff);
    if (purged.isEmpty) return;
    await exceptions.store.delete(
      database,
      finder: Finder(filter: Filter.inList('seriesId', purged)),
    );
  }
}
