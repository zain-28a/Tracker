import '../../domain/models/entry.dart';
import '../../domain/models/goal.dart';
import '../../domain/models/field.dart';
import '../../domain/models/scoring_config.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/models/tracker.dart';
import '../../domain/models/tracker_validation.dart';
import 'service_context.dart';
import 'service_lanes.dart';
import 'undo_token.dart';

/// Thrown by [TrackerService.save] when the tracker cannot be saved.
class TrackerValidationException implements Exception {
  /// Creates the error.
  const TrackerValidationException(this.issues);

  /// Everything wrong with the tracker.
  final Set<TrackerIssue> issues;

  @override
  String toString() => 'TrackerValidationException: ${issues.map((i) => i.name).join(', ')}';
}

/// The use cases on trackers: create, edit, duplicate, archive, delete with
/// undo, reorder, and the clean-up of old deletes.
class TrackerService {
  /// Creates the service.
  const TrackerService(this._context);

  final ServiceContext _context;

  /// How long deleted records are kept before [purgeExpired] removes them.
  static const Duration retention = Duration(days: 30);

  /// A blank, unsaved tracker with a fresh id, for the editor to fill in.
  /// Nothing is stored until [save].
  Tracker draft({String name = '', String icon = '', int color = 0xFFFFFFFF}) {
    final now = _context.now();
    return Tracker(
      id: _context.ids.newId(),
      name: name,
      icon: icon,
      color: color,
      fields: const <FieldDefinition>[],
      primaryFieldId: '',
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Saves a new or an edited tracker and returns it as stored.
  ///
  /// * A new tracker goes to the end of the list and starts its revision
  ///   history today: earlier days are not scheduled.
  /// * When an edit changes what scoring reads (goal, schedule, primary
  ///   field or its unit), a revision effective **today** is recorded and
  ///   today's entries take the new rules as their snapshot. Earlier days
  ///   keep the rules they were logged under.
  /// * `createdAt`, `sortOrder`, `archivedAt`, `deletedAt` and `history` of
  ///   an existing tracker are kept from storage, whatever [tracker] holds.
  ///
  /// Throws a [TrackerValidationException] when `tracker.validate()` finds
  /// problems.
  Future<Tracker> save(Tracker tracker) =>
      _context.inLane(ServiceLane.trackers, () => _save(tracker));

  /// Gives the tracker with [id] another goal from tomorrow on. Today keeps
  /// the one it began with, also for what is still logged today.
  Future<UndoToken> setGoalFromTomorrow(String id, Goal goal) => _context.inLane(
    ServiceLane.trackers,
    () async {
      final before = await _require(id);
      final now = _context.now();
      final next = before.copyWith(goal: goal, updatedAt: now);
      final issues = next.validate();
      if (issues.isNotEmpty) throw TrackerValidationException(issues);
      final trackers = _context.repositories.trackers;
      await trackers.save(
        before.isArchived
            ? next
            : next.copyWith(
                history: _withRevision(
                  before.history,
                  ConfigRevision(
                    effectiveFrom: _context.today.next,
                    config: next.currentConfig(dayStartHour: _context.logicalDay.startHour),
                  ),
                ),
              ),
      );
      return UndoToken(
        () => _context.inLane(ServiceLane.trackers, () async {
          final current = await _require(id);
          // Someone changed it again since: that change stands.
          if (current.goal != goal) return;
          await trackers.save(
            current.copyWith(goal: before.goal, history: before.history, updatedAt: _context.now()),
          );
        }),
      );
    },
  );

  Future<Tracker> _save(Tracker tracker) async {
    final issues = tracker.validate();
    if (issues.isNotEmpty) throw TrackerValidationException(issues);
    final repo = _context.repositories.trackers;
    final now = _context.now();
    final today = _context.today;
    final config = tracker.currentConfig(dayStartHour: _context.logicalDay.startHour);
    final stored = await repo.get(tracker.id);

    if (stored == null) {
      final others = await repo.all();
      final last = others.fold<int>(-1, (max, t) => t.sortOrder > max ? t.sortOrder : max);
      final created = tracker.copyWith(
        sortOrder: last + 1,
        history: <ConfigRevision>[ConfigRevision(effectiveFrom: today, config: config)],
        createdAt: now,
        updatedAt: now,
        archivedAt: null,
        deletedAt: null,
      );
      await repo.save(created);
      return created;
    }

    final changed = !stored.isArchived && _lastConfig(stored) != config;
    final updated = tracker.copyWith(
      sortOrder: stored.sortOrder,
      archivedAt: stored.archivedAt,
      deletedAt: stored.deletedAt,
      createdAt: stored.createdAt,
      updatedAt: now,
      history: changed
          ? _withRevision(stored.history, ConfigRevision(effectiveFrom: today, config: config))
          : stored.history,
    );
    await repo.save(updated);
    if (changed) {
      final entries = _context.repositories.entries;
      await _context.inLane(ServiceLane.entries, () async {
        final todays = await entries.inRange(today, today, trackerId: stored.id);
        await entries.saveAll(<Entry>[
          for (final entry in todays)
            if (!entry.isSkip) entry.copyWith(snapshot: config, updatedAt: now),
        ]);
      });
    }
    return updated;
  }

  /// Copies the tracker [id] under [name] (the caller supplies the localised
  /// name, such as "Reading (copy)"). The copy has new ids for itself and
  /// its fields, no entries, and a history that starts today. It is placed
  /// at the end of the list and is never archived.
  Future<Tracker> duplicate(String id, {required String name}) =>
      _context.inLane(ServiceLane.trackers, () => _duplicate(id, name));

  Future<Tracker> _duplicate(String id, String name) async {
    final source = await _require(id);
    final fieldIds = <String, String>{
      for (final field in source.fields) field.id: _context.ids.newId(),
    };
    final copy = source.copyWith(
      id: _context.ids.newId(),
      name: name,
      fields: <FieldDefinition>[
        for (final field in source.fields) field.copyWith(id: fieldIds[field.id]),
      ],
      primaryFieldId: fieldIds[source.primaryFieldId] ?? '',
      history: const <ConfigRevision>[],
      // Two trackers that fill themselves from one source would count it twice.
      autoFill: null,
    );
    return _save(copy);
  }

  /// Archives the tracker: it leaves the active list and is no longer
  /// scheduled from today on; its past stays. A timer running for it is
  /// discarded. Archiving an archived tracker changes nothing.
  Future<void> archive(String id) => _context.inLane(ServiceLane.trackers, () => _archive(id));

  Future<void> _archive(String id) async {
    final tracker = await _require(id);
    if (tracker.isArchived) return;
    final now = _context.now();
    await _context.repositories.trackers.save(
      tracker.copyWith(
        archivedAt: now,
        updatedAt: now,
        history: _withRevision(
          tracker.history,
          ConfigRevision.paused(effectiveFrom: _context.today),
        ),
      ),
    );
    await _discardTimerOf(id);
  }

  /// Brings an archived tracker back into use, scheduled again from today.
  /// The days it spent archived stay unscheduled.
  Future<void> unarchive(String id) => _context.inLane(ServiceLane.trackers, () => _unarchive(id));

  Future<void> _unarchive(String id) async {
    final tracker = await _require(id);
    if (!tracker.isArchived) return;
    final now = _context.now();
    final config = tracker.currentConfig(dayStartHour: _context.logicalDay.startHour);
    await _context.repositories.trackers.save(
      tracker.copyWith(
        archivedAt: null,
        updatedAt: now,
        history: _withRevision(
          tracker.history,
          ConfigRevision(effectiveFrom: _context.today, config: config),
        ),
      ),
    );
  }

  /// Soft-deletes the tracker and returns the token that undoes it. Its
  /// entries are left in place and come back with it. A timer running for
  /// it is discarded (undo does not bring the timer back).
  Future<UndoToken> delete(String id) async {
    await _context.inLane(ServiceLane.trackers, () async {
      await _context.repositories.trackers.softDelete(<String>[id], _context.now());
      await _discardTimerOf(id);
    });
    return UndoToken(() => restore(id));
  }

  /// Restores a deleted tracker, from the undo toast or the "recently
  /// deleted" list.
  Future<void> restore(String id) => _context.inLane(
    ServiceLane.trackers,
    () => _context.repositories.trackers.restore(<String>[id], _context.now()),
  );

  /// Sets the order of the trackers to [orderedIds].
  Future<void> reorder(List<String> orderedIds) => _context.inLane(
    ServiceLane.trackers,
    () => _context.repositories.trackers.reorder(orderedIds, _context.now()),
  );

  /// Removes for good everything deleted more than [retention] ago:
  /// trackers together with all their entries, single entries, and
  /// categories. Run once at start-up.
  Future<void> purgeExpired() async {
    final cutoff = _context.now().subtract(retention);
    final repositories = _context.repositories;
    final trackers = await repositories.trackers.purgeDeletedBefore(cutoff);
    await repositories.entries.purgeForTrackers(trackers);
    await repositories.entries.purgeDeletedBefore(cutoff);
    await repositories.categories.purgeDeletedBefore(cutoff);
  }

  Future<Tracker> _require(String id) async {
    final tracker = await _context.repositories.trackers.get(id);
    if (tracker == null || tracker.isDeleted) throw RecordNotFoundException('tracker', id);
    return tracker;
  }

  Future<void> _discardTimerOf(String trackerId) =>
      _context.inLane(ServiceLane.timer, () => _context.repositories.timers.clear(trackerId));

  static ScoringConfig? _lastConfig(Tracker tracker) =>
      tracker.history.isEmpty ? null : tracker.history.last.config;

  /// [history] with [revision] added; a revision already recorded for the
  /// same day is replaced, so a day never holds two.
  static List<ConfigRevision> _withRevision(
    List<ConfigRevision> history,
    ConfigRevision revision,
  ) => <ConfigRevision>[
    for (final existing in history)
      if (existing.effectiveFrom.isBefore(revision.effectiveFrom)) existing,
    revision,
  ];
}
