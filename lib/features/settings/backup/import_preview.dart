import '../../../core/settings/app_settings.dart';
import '../../../data/repositories.dart';
import '../../../domain/export/export_bundle.dart';
import '../../../domain/export/export_codec.dart';
import '../../../domain/export/import_merge.dart';
import '../../../domain/models/models.dart';
import '../../../domain/tasks/tasks.dart';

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

/// The kinds of record beside trackers, categories and entries, in the order
/// the summary lists them.
enum PlanningKind {
  /// Tasks.
  tasks,

  /// Task lists.
  taskLists,

  /// The time spent on tasks.
  taskSessions,

  /// Appointments, repeating ones once each.
  appointments,

  /// Single changed dates of repeating appointments.
  appointmentChanges,

  /// Notes.
  notes,

  /// Note folders.
  noteFolders,

  /// Reviews of weeks.
  weekReviews,
}

/// What importing a file would do, worked out before anything is written.
class ImportPreview {
  const ImportPreview._({
    required this.text,
    required this.exportedAt,
    required this.trackers,
    required this.categories,
    required this.entries,
    required this.planning,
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
    final planning = await _planning(bundle, repositories);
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
      planning: planning,
      orphanEntries: bundle.entries.length - placeable.length,
      bringsTimer:
          await repositories.timer.get() == null &&
          await repositories.tasks.timer.get() == null &&
          (_timerFits(bundle.timer, storedTrackers, bundle.trackers) ||
              await _taskTimerFits(bundle, repositories)),
      settings: settings == current ? null : settings,
      deviceIsEmpty:
          storedTrackers.isEmpty &&
          storedEntries.isEmpty &&
          (await repositories.tasks.tasks.all(includeDeleted: true)).isEmpty &&
          (await repositories.agenda.series.all(includeDeleted: true)).isEmpty &&
          (await repositories.notes.all(includeDeleted: true)).isEmpty,
    );
  }

  static Future<Map<PlanningKind, KindPreview>> _planning(
    ExportBundle bundle,
    Repositories repositories,
  ) async {
    Future<KindPreview> compare<T extends StoredRecord>(
      RecordRepository<T> repository,
      List<T> incoming,
    ) async => KindPreview.of(await repository.all(includeDeleted: true), incoming);

    // What the import leaves out, because its task or appointment is nowhere.
    final tasks = <String>{
      for (final task in bundle.tasks) task.id,
      for (final task in await repositories.tasks.tasks.all(includeDeleted: true)) task.id,
    };
    final series = <String>{
      for (final record in bundle.appointments) record.id,
      for (final record in await repositories.agenda.series.all(includeDeleted: true)) record.id,
    };
    return <PlanningKind, KindPreview>{
      PlanningKind.tasks: await compare(repositories.tasks.tasks, bundle.tasks),
      PlanningKind.taskLists: await compare(repositories.tasks.lists, bundle.taskLists),
      PlanningKind.taskSessions: await compare(
        repositories.tasks.sessions,
        bundle.taskSessions.where((session) => tasks.contains(session.taskId)).toList(),
      ),
      PlanningKind.appointments: await compare(repositories.agenda.series, bundle.appointments),
      PlanningKind.appointmentChanges: await compare(
        repositories.agenda.exceptions,
        bundle.appointmentExceptions.where((change) => series.contains(change.seriesId)).toList(),
      ),
      PlanningKind.notes: await compare(repositories.notes, bundle.notes),
      PlanningKind.noteFolders: await compare(repositories.noteFolders, bundle.noteFolders),
      PlanningKind.weekReviews: await compare(repositories.weekReviews, bundle.weekReviews),
    };
  }

  /// Whether the file's task timer can go on here: its task is open after the
  /// merge.
  static Future<bool> _taskTimerFits(ExportBundle bundle, Repositories repositories) async {
    final timer = bundle.taskTimer;
    if (timer == null) return false;
    final here = await repositories.tasks.tasks.get(timer.taskId);
    final merged = mergeById(<Task>[?here], bundle.tasks.where((task) => task.id == timer.taskId));
    return (merged.toWrite.firstOrNull ?? here)?.isOpen ?? false;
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

  /// Everything about tasks, appointments and notes.
  final Map<PlanningKind, KindPreview> planning;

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
  int get archived => _sum((kind) => kind.archived);

  /// Records that stay as they are here.
  int get kept => _sum((kind) => kind.kept);

  /// Whether anything in use here gets deleted.
  bool get deletesAnything => _sum((kind) => kind.deleted) > 0;

  /// Whether the merge would change any data.
  bool get hasChanges => _kinds.any((kind) => kind.hasVisibleChange) || archived > 0 || bringsTimer;

  Iterable<KindPreview> get _kinds => <KindPreview>[
    trackers,
    categories,
    entries,
    ...planning.values,
  ];

  int _sum(int Function(KindPreview kind) count) =>
      _kinds.fold(0, (total, kind) => total + count(kind));
}
