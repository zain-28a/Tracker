import '../../domain/export/csv_export.dart';
import '../../domain/export/export_bundle.dart';
import '../../domain/export/export_codec.dart';
import '../../domain/export/import_merge.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/json.dart';
import '../../domain/models/stored_record.dart';
import 'service_context.dart';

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
  const BackupService(this._context);

  final ServiceContext _context;

  /// Everything stored, deleted records included. Pass the current
  /// [settings] map (`AppSettings.toMap`) to include it.
  Future<ExportBundle> bundle({JsonMap? settings}) async {
    final repositories = _context.repositories;
    return ExportBundle(
      exportedAt: _context.now(),
      categories: await repositories.categories.all(includeDeleted: true),
      trackers: await repositories.trackers.all(includeDeleted: true),
      entries: await repositories.entries.all(includeDeleted: true),
      timer: await repositories.timer.get(),
      settings: settings,
    );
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
  /// first: on an [ImportException] nothing has been written. The file's
  /// live timer is taken only when this device has none and its tracker is
  /// in use here after the merge.
  Future<ImportSummary> importJson(String text) async {
    final incoming = ExportCodec.decode(text);
    final repositories = _context.repositories;

    final categories = mergeById(
      await repositories.categories.all(includeDeleted: true),
      incoming.categories,
    );
    final storedTrackers = await repositories.trackers.all(includeDeleted: true);
    final trackers = mergeById(storedTrackers, incoming.trackers);
    final knownTrackers = <String>{
      for (final tracker in storedTrackers) tracker.id,
      for (final tracker in incoming.trackers) tracker.id,
    };
    final placeable = <Entry>[
      for (final entry in incoming.entries)
        if (knownTrackers.contains(entry.trackerId)) entry,
    ];
    final entries = mergeById(await repositories.entries.all(includeDeleted: true), placeable);

    await repositories.categories.saveAll(categories.toWrite);
    await repositories.trackers.saveAll(trackers.toWrite);
    await repositories.entries.saveAll(entries.toWrite);
    final timer = incoming.timer;
    if (timer != null && await repositories.timer.get() == null) {
      final tracker = await repositories.trackers.get(timer.trackerId);
      final usable =
          tracker != null &&
          !tracker.isDeleted &&
          !tracker.isArchived &&
          (tracker.field(timer.fieldId)?.type.isTimed ?? false);
      if (usable) await repositories.timer.save(timer);
    }

    return ImportSummary(
      added: categories.added + trackers.added + entries.added,
      updated: categories.updated + trackers.updated + entries.updated,
      kept: categories.kept + trackers.kept + entries.kept,
      orphanEntries: incoming.entries.length - placeable.length,
      settings: incoming.settings,
    );
  }
}
