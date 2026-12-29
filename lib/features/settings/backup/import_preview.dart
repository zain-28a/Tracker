import '../../../core/settings/app_settings.dart';
import '../../../data/repositories.dart';
import '../../../domain/export/export_bundle.dart';
import '../../../domain/export/export_codec.dart';
import '../../../domain/export/import_merge.dart';
import '../../../domain/models/models.dart';

/// What merging the records of one kind would do.
class KindPreview {
  /// Creates a preview.
  const KindPreview({
    this.added = 0,
    this.updated = 0,
    this.deleted = 0,
    this.archived = 0,
    this.kept = 0,
  });

  /// Compares the [incoming] records with the [stored] ones by the rule the
  /// import itself uses (`mergeById`).
  static KindPreview of<T extends StoredRecord>(List<T> stored, List<T> incoming) {
    final merge = mergeById(stored, incoming);
    final current = <String, T>{for (final record in stored) record.id: record};
    var added = 0;
    var updated = 0;
    var deleted = 0;
    var archived = 0;
    for (final record in merge.toWrite) {
      final here = current[record.id];
      final isLiveHere = here != null && !here.isDeleted;
      if (record.isDeleted) {
        // An unmarked skipped day is a deleted record too, but not one the
        // user would look for among the deleted things.
        final isSkip = record is Entry && record.isSkip;
        if (isLiveHere) {
          isSkip ? updated++ : deleted++;
        } else if (!isSkip) {
          archived++;
        }
      } else {
        here == null ? added++ : updated++;
      }
    }
    return KindPreview(
      added: added,
      updated: updated,
      deleted: deleted,
      archived: archived,
      kept: merge.kept,
    );
  }

  /// Records this device does not have.
  final int added;

  /// Records whose copy here is older, brought back ones included.
  final int updated;

  /// Records in use here that were deleted later elsewhere.
  final int deleted;

  /// Records that arrive already deleted: they only join the "recently
  /// deleted" list.
  final int archived;

  /// Records that are the same or newer here.
  final int kept;

  /// Whether the user would see anything of this kind change.
  bool get hasVisibleChange => added + updated + deleted > 0;
}

/// What importing a file would do, worked out before anything is written.
class ImportPreview {
  const ImportPreview._({
    required this.text,
    required this.exportedAt,
    required this.trackers,
    required this.categories,
    required this.entries,
    required this.orphanEntries,
    required this.bringsTimer,
    required this.settings,
    required this.deviceIsEmpty,
  });

  /// Reads the export in [text] and compares it with what is stored.
  ///
  /// Only reads. Throws an `ImportException` when the file cannot be used.
  static Future<ImportPreview> read(
    String text,
    Repositories repositories, {
    required AppSettings current,
  }) async {
    final ExportBundle bundle = ExportCodec.decode(text);
    final storedTrackers = await repositories.trackers.all(includeDeleted: true);
    final storedEntries = await repositories.entries.all(includeDeleted: true);
    final storedCategories = await repositories.categories.all(includeDeleted: true);

    final known = <String>{
      for (final tracker in storedTrackers) tracker.id,
      for (final tracker in bundle.trackers) tracker.id,
    };
    final placeable = <Entry>[
      for (final entry in bundle.entries)
        if (known.contains(entry.trackerId)) entry,
    ];
    final settings = switch (bundle.settings) {
      null => null,
      final map => AppSettings.fromMap(map),
    };
    return ImportPreview._(
      text: text,
      exportedAt: bundle.exportedAt,
      trackers: KindPreview.of(storedTrackers, bundle.trackers),
      categories: KindPreview.of(storedCategories, bundle.categories),
      entries: KindPreview.of(storedEntries, placeable),
      orphanEntries: bundle.entries.length - placeable.length,
      bringsTimer:
          await repositories.timer.get() == null &&
          _timerFits(bundle.timer, storedTrackers, bundle.trackers),
      settings: settings == current ? null : settings,
      deviceIsEmpty: storedTrackers.isEmpty && storedEntries.isEmpty,
    );
  }

  /// Whether the file's timer can go on here: its tracker is in use after the
  /// merge and still has the field the timer fills.
  static bool _timerFits(TimerState? timer, List<Tracker> stored, List<Tracker> incoming) {
    if (timer == null) return false;
    bool isTimers(Tracker tracker) => tracker.id == timer.trackerId;
    final here = stored.where(isTimers).toList();
    final merged = mergeById(here, incoming.where(isTimers)).toWrite;
    final tracker = merged.firstOrNull ?? here.firstOrNull;
    return tracker != null &&
        !tracker.isDeleted &&
        !tracker.isArchived &&
        (tracker.field(timer.fieldId)?.type.isTimed ?? false);
  }

  /// The file's text, to import once the user agrees.
  final String text;

  /// When the file was made.
  final DateTime exportedAt;

  /// The trackers.
  final KindPreview trackers;

  /// The categories.
  final KindPreview categories;

  /// The entries, those of [orphanEntries] left out.
  final KindPreview entries;

  /// Entries that cannot be placed because nobody has their tracker.
  final int orphanEntries;

  /// Whether a timer running in the file goes on here.
  final bool bringsTimer;

  /// The settings in the file, or `null` when there are none or they are the
  /// ones in use.
  final AppSettings? settings;

  /// Whether this device holds no data yet, as after a new installation.
  final bool deviceIsEmpty;

  /// Records that arrive already deleted.
  int get archived => trackers.archived + categories.archived + entries.archived;

  /// Records that stay as they are here.
  int get kept => trackers.kept + categories.kept + entries.kept;

  /// Whether anything in use here gets deleted.
  bool get deletesAnything => trackers.deleted + categories.deleted + entries.deleted > 0;

  /// Whether the merge would change any data.
  bool get hasChanges =>
      trackers.hasVisibleChange ||
      categories.hasVisibleChange ||
      entries.hasVisibleChange ||
      archived > 0 ||
      bringsTimer;
}
