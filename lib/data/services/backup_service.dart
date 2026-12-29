import 'dart:typed_data';

import '../../core/time/logical_day.dart';
import '../../domain/agenda/appointment.dart';
import '../../domain/export/csv_export.dart';
import '../../domain/export/export_bundle.dart';
import '../../domain/export/export_codec.dart';
import '../../domain/export/import_merge.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/models/tracker.dart';
import '../../domain/notes/note.dart';
import '../../domain/notes/note_folder.dart';
import '../../domain/reports/week_review.dart';
import '../../domain/tasks/tasks.dart';
import '../agenda/serial_queue.dart';
import '../notes/note_image_store.dart';
import '../repositories.dart';
import '../tasks/task_lane.dart';
import 'service_context.dart';
import 'service_lanes.dart';

/// What an import did.
class ImportSummary {
  /// Creates a summary.
  const ImportSummary({
    required this.added,
    required this.updated,
    required this.kept,
    required this.orphanEntries,
    this.settings,
  });

  /// Records that were not on this device.
  final int added;

  /// Records that replaced an older copy on this device.
  final int updated;

  /// Records ignored because this device's copy is the same age or newer.
  final int kept;

  /// Entries left out because their tracker is neither in the file nor on
  /// this device.
  final int orphanEntries;

  /// The settings map found in the file, if any. It is **not** applied: the
  /// caller decides, with
  /// `settings.update((_) => AppSettings.fromMap(summary.settings!))`.
  final JsonMap? settings;

  /// Whether the import changed anything.
  bool get changedAnything => added + updated > 0;
}

/// Export and import of the user's data.
class BackupService {
  /// Creates the service.
  const BackupService(this._context, this._images);

  final ServiceContext _context;
  final NoteImageStore _images;

  /// Everything stored, deleted records included. Pass the current
  /// [settings] map (`AppSettings.toMap`) to include it.
  Future<ExportBundle> bundle({JsonMap? settings}) async {
    final repositories = _context.repositories;
    final notes = await repositories.notes.all(includeDeleted: true);
    return ExportBundle(
      exportedAt: _context.now(),
      categories: await repositories.categories.all(includeDeleted: true),
      trackers: await repositories.trackers.all(includeDeleted: true),
      entries: await repositories.entries.all(includeDeleted: true),
      taskLists: await repositories.tasks.lists.all(includeDeleted: true),
      tasks: await repositories.tasks.tasks.all(includeDeleted: true),
      taskSessions: await repositories.tasks.sessions.all(includeDeleted: true),
      appointments: await repositories.agenda.series.all(includeDeleted: true),
      appointmentExceptions: await repositories.agenda.exceptions.all(includeDeleted: true),
      noteFolders: await repositories.noteFolders.all(includeDeleted: true),
      notes: notes,
      weekReviews: await repositories.weekReviews.all(includeDeleted: true),
      timers: await repositories.timers.all(),
      taskTimers: await repositories.tasks.timers.all(),
      noteImages: await _imagesIn(notes),
      settings: settings,
    );
  }

  Future<Map<String, Uint8List>> _imagesIn(List<Note> notes) async {
    final images = <String, Uint8List>{};
    for (final id in <String>{for (final note in notes) ...note.document.imageIds}) {
      if (await _images.read(id) case final bytes?) images[id] = bytes;
    }
    return images;
  }

  /// Keeps the pictures of an import that are not here yet. They come before
  /// the notes that show them.
  Future<void> _takeImages(ExportBundle incoming) async {
    if (incoming.noteImages.isEmpty) return;
    final here = await _images.ids();
    final named = <String>{for (final note in incoming.notes) ...note.document.imageIds};
    for (final MapEntry(key: id, value: bytes) in incoming.noteImages.entries) {
      if (here.contains(id) || !named.contains(id) || !NoteImageStore.isValidId(id)) continue;
      await _images.write(id, bytes);
    }
  }

  /// The full export as JSON text. Importing it on an empty device restores
  /// everything.
  Future<String> exportJson({JsonMap? settings}) async =>
      ExportCodec.encode(await bundle(settings: settings));

  /// The live entries of live trackers as CSV bytes (UTF-8 with a byte
  /// order mark), in the column set of [CsvExport.columns].
  Future<List<int>> exportCsv() async {
    final repositories = _context.repositories;
    return CsvExport.encodeBytes(
      entries: await repositories.entries.all(),
      trackers: await repositories.trackers.all(),
      categories: await repositories.categories.all(),
    );
  }

  /// Reads a JSON export and merges it into storage by id, newest
  /// `updatedAt` winning (see `mergeById`). The file is checked in full
  /// first: on an [ImportException] nothing has been written. A live timer in
  /// the file goes on here when its tracker is in use, or its task open, after
  /// the merge, unless that is being timed here already or the timer has been
  /// finished meanwhile.
  ///
  /// A record that belongs to another one is left out when that one is
  /// neither in the file nor here: an entry without its tracker, a session
  /// without its task, a changed occurrence without its appointment.
  ///
  /// It runs with every other change held back, so a record saved while the
  /// file is being merged is never overwritten by the older copy the merge had
  /// read.
  Future<ImportSummary> importJson(String text) async {
    final incoming = ExportCodec.decode(text);
    return _alone(() => _mergeAll(incoming));
  }

  /// Runs [action] while no other use case writes: in every queue at once, in
  /// the order the services take them.
  Future<T> _alone<T>(Future<T> Function() action) {
    final repositories = _context.repositories;
    final queues = <Future<T> Function(Future<T> Function() inner)>[
      (inner) => runInTaskLane(repositories.tasks, inner),
      for (final lane in ServiceLane.values) (inner) => _context.inLane(lane, inner),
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

  Future<ImportSummary> _mergeAll(ExportBundle incoming) async {
    final repositories = _context.repositories;
    await _takeImages(incoming);

    final categories = await _merge(repositories.categories, incoming.categories);
    final trackers = await _merge(repositories.trackers, incoming.trackers);
    final placeable = await _placeable<Entry>(
      incoming.entries,
      (entry) => entry.trackerId,
      repositories.trackers,
    );
    final storedEntries = await repositories.entries.all(includeDeleted: true);
    final results = <MergeResult<StoredRecord>>[
      categories,
      trackers,
      await _merge<Entry>(repositories.entries, placeable),
      await _merge<TaskList>(repositories.tasks.lists, incoming.taskLists),
      await _merge<Task>(repositories.tasks.tasks, incoming.tasks),
      await _merge<TaskSession>(
        repositories.tasks.sessions,
        await _placeable<TaskSession>(
          incoming.taskSessions,
          (session) => session.taskId,
          repositories.tasks.tasks,
        ),
      ),
      ...await _mergeAgenda(incoming.appointments, incoming.appointmentExceptions),
      await _merge<NoteFolder>(repositories.noteFolders, incoming.noteFolders),
      await _merge<Note>(repositories.notes, incoming.notes),
      await _merge<WeekReview>(repositories.weekReviews, incoming.weekReviews),
    ];
    await _keepOnePerDay(stored: storedEntries, incoming: placeable);
    await _takeTimers(incoming);

    int sum(int Function(MergeResult<StoredRecord> result) count) =>
        results.fold(0, (total, result) => total + count(result));
    return ImportSummary(
      added: sum((result) => result.added),
      updated: sum((result) => result.updated),
      kept: sum((result) => result.kept),
      orphanEntries: incoming.entries.length - placeable.length,
      settings: incoming.settings,
    );
  }

  static Future<MergeResult<T>> _merge<T extends StoredRecord>(
    RecordRepository<T> repository,
    List<T> incoming,
  ) async {
    final result = mergeById(await repository.all(includeDeleted: true), incoming);
    if (result.toWrite.isNotEmpty) await repository.saveAll(result.toWrite);
    return result;
  }

  /// Merges series and exceptions in one transaction, so that the agenda
  /// never shows an occurrence without its change.
  Future<List<MergeResult<StoredRecord>>> _mergeAgenda(
    List<AppointmentSeries> series,
    List<AppointmentException> exceptions,
  ) async {
    final agenda = _context.repositories.agenda;
    final storedSeries = await agenda.series.all(includeDeleted: true);
    final known = <String>{
      for (final record in storedSeries) record.id,
      for (final record in series) record.id,
    };
    final mergedSeries = mergeById(storedSeries, series);
    final mergedExceptions = mergeById(
      await agenda.exceptions.all(includeDeleted: true),
      exceptions.where((exception) => known.contains(exception.seriesId)),
    );
    if (mergedSeries.toWrite.isNotEmpty || mergedExceptions.toWrite.isNotEmpty) {
      await agenda.saveTogether(series: mergedSeries.toWrite, exceptions: mergedExceptions.toWrite);
    }
    return <MergeResult<StoredRecord>>[mergedSeries, mergedExceptions];
  }

  /// The records of [incoming] whose owner is stored. The owners in the file
  /// have been merged by then.
  static Future<List<T>> _placeable<T extends StoredRecord>(
    List<T> incoming,
    String Function(T record) ownerOf,
    RecordRepository<StoredRecord> owners,
  ) async {
    final known = <String>{for (final owner in await owners.all(includeDeleted: true)) owner.id};
    return <T>[
      for (final record in incoming)
        if (known.contains(ownerOf(record))) record,
    ];
  }

  Future<void> _takeTimers(ExportBundle incoming) async {
    final repositories = _context.repositories;
    for (final timer in incoming.timers) {
      if (await repositories.timers.of(timer.trackerId) != null) continue;
      final finished = await repositories.entries.get(timer.id);
      if (finished != null && !finished.isDeleted) continue;
      final tracker = await repositories.trackers.get(timer.trackerId);
      if (tracker != null && timer.canGoOnIn(tracker)) await repositories.timers.save(timer);
    }
    for (final timer in incoming.taskTimers) {
      if (await repositories.tasks.timers.of(timer.taskId) != null) continue;
      final finished = await repositories.tasks.sessions.get(timer.id);
      if (finished != null && !finished.isDeleted) continue;
      final task = await repositories.tasks.tasks.get(timer.taskId);
      if (task != null && task.isOpen) await repositories.tasks.timers.save(timer);
    }
  }

  /// Two devices may each have logged the same day of a "once a day" tracker,
  /// under two ids. Both would count, so the side with the latest change keeps
  /// the day and the other moves to "recently deleted".
  Future<void> _keepOnePerDay({required List<Entry> stored, required List<Entry> incoming}) async {
    final repositories = _context.repositories;
    final once = <String>{
      for (final tracker in await repositories.trackers.all())
        if (tracker.entryMode == EntryMode.once) tracker.id,
    };
    Map<(String, LogicalDate), List<Entry>> onlyIn(List<Entry> side, List<Entry> other) {
      final shared = <String>{for (final entry in other) entry.id};
      final days = <(String, LogicalDate), List<Entry>>{};
      for (final entry in side) {
        if (entry.isDeleted || entry.isSkip || shared.contains(entry.id)) continue;
        if (!once.contains(entry.trackerId)) continue;
        (days[(entry.trackerId, entry.day)] ??= <Entry>[]).add(entry);
      }
      return days;
    }

    DateTime latest(List<Entry> entries) =>
        entries.map((e) => e.updatedAt).reduce((a, b) => b.isAfter(a) ? b : a);

    final here = onlyIn(stored, incoming);
    final there = onlyIn(incoming, stored);
    final losers = <String>[
      for (final MapEntry(key: day, value: ours) in here.entries)
        if (there[day] case final theirs?)
          for (final entry in latest(theirs).isAfter(latest(ours)) ? ours : theirs) entry.id,
    ];
    if (losers.isNotEmpty) await repositories.entries.softDelete(losers, _context.now());
  }
}
