import '../../core/time/logical_day.dart';
import '../../domain/health/sleep_fill.dart';
import '../../domain/ids.dart';
import '../../domain/models/auto_fill.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/field_value.dart';
import '../../domain/models/scoring_config.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/models/tracker.dart';
import 'service_context.dart';
import 'service_lanes.dart';
import 'undo_token.dart';

/// The use cases on entries: log with a snapshot, edit, delete with undo,
/// and mark a day skipped.
class EntryService {
  /// Creates the service.
  const EntryService(this._context);

  final ServiceContext _context;

  /// Logs [values] (keyed by field id) for the tracker [trackerId] and
  /// returns the stored entry.
  ///
  /// * [at] is the instant the entry is about; it defaults to now.
  /// * [day] is the logical day it counts for; it defaults to the logical
  ///   day of [at]. Pass it to log for an earlier day.
  /// * The entry takes a **snapshot** of the scoring rules: for today, the
  ///   tracker's rules as they are now; for an earlier day, the rules that
  ///   day already has (its entries' snapshot, else the tracker's revision
  ///   for that day), so back-filling never applies a newer goal to the past.
  /// * A tracker in "once a day" mode keeps one entry per day: logging again
  ///   updates it, the new values replacing the old ones field by field.
  /// * [id] is only for the timer, which reuses its own; leave it out.
  /// * Logging on a day marked skipped removes the mark.
  ///
  /// Throws an [EntryValidationException] when a value does not fit its
  /// field, and a [RecordNotFoundException] when the tracker is gone.
  Future<Entry> log({
    required String trackerId,
    required Map<String, FieldValue> values,
    DateTime? at,
    LogicalDate? day,
    String? id,
  }) => _context.inLane(
    ServiceLane.entries,
    () => _log(trackerId: trackerId, values: values, at: at, day: day, id: id),
  );

  Future<Entry> _log({
    required String trackerId,
    required Map<String, FieldValue> values,
    required DateTime? at,
    required LogicalDate? day,
    required String? id,
  }) async {
    final tracker = await _requireTracker(trackerId);
    validateEntryValues(tracker, values);
    final entries = _context.repositories.entries;
    final now = _context.now();
    final loggedAt = (at ?? now).toUtc();
    final onDay = day ?? _context.logicalDay.dateOf(loggedAt);
    final sameDay = await entries.inRange(onDay, onDay, trackerId: trackerId);
    final logs = <Entry>[
      for (final entry in sameDay)
        if (!entry.isSkip) entry,
    ];

    final skips = <String>[
      for (final entry in sameDay)
        if (entry.isSkip) entry.id,
    ];
    if (skips.isNotEmpty) await entries.softDelete(skips, now);

    final snapshot = _snapshotFor(tracker, onDay, logs);
    if (tracker.entryMode == EntryMode.once && logs.isNotEmpty) {
      final existing = logs.last;
      final merged = existing
          .withValues(<String, FieldValue>{...existing.values, ...values})
          .copyWith(loggedAt: loggedAt, snapshot: snapshot, updatedAt: now);
      await entries.save(merged);
      return merged;
    }
    final entry = Entry(
      id: id ?? _context.ids.newId(),
      trackerId: trackerId,
      day: onDay,
      loggedAt: loggedAt,
      values: Map<String, FieldValue>.unmodifiable(values),
      snapshot: snapshot,
      createdAt: now,
      updatedAt: now,
    );
    await entries.save(entry);
    return entry;
  }

  /// Replaces the values of the entry [entryId] with [values], and its
  /// instant with [at] when given. The entry keeps its day and its snapshot.
  ///
  /// Old entries stay editable after the tracker changed: values of fields
  /// the tracker no longer has are kept as they are, and a value that was
  /// not touched is not checked again (its option may be gone by now).
  Future<Entry> update(String entryId, {required Map<String, FieldValue> values, DateTime? at}) =>
      _context.inLane(ServiceLane.entries, () => _update(entryId, values, at));

  Future<Entry> _update(String entryId, Map<String, FieldValue> values, DateTime? at) async {
    final entries = _context.repositories.entries;
    final entry = await entries.get(entryId);
    if (entry == null || entry.isDeleted) throw RecordNotFoundException('entry', entryId);
    final tracker = await _requireTracker(entry.trackerId);
    validateEntryValues(tracker, <String, FieldValue>{
      for (final e in values.entries)
        if (entry.values[e.key] != e.value) e.key: e.value,
    });
    final updated = entry
        .withValues(
          Map<String, FieldValue>.unmodifiable(<String, FieldValue>{
            for (final e in entry.values.entries)
              if (tracker.field(e.key) == null) e.key: e.value,
            ...values,
          }),
        )
        .copyWith(loggedAt: at?.toUtc(), updatedAt: _context.now());
    await entries.save(updated);
    return updated;
  }

  /// Fills [days] of the tracker [trackerId] with what [source] measured and
  /// returns how many entries changed. Running it again changes nothing.
  ///
  /// Each day has one such entry, under an id that is the same on every
  /// device. What the user did comes first:
  /// * a day with an entry of theirs for the field, and one they skipped, are
  ///   left alone; an automatic entry that was there before theirs goes;
  /// * so is a night they logged themselves on a neighbouring day;
  /// * an automatic entry they changed is theirs, and one they deleted stays
  ///   deleted.
  ///
  /// Does nothing when the tracker is gone, archived or no longer linked to
  /// [source]. A day that is not in [days] is not touched.
  Future<int> fill(String trackerId, AutoFillSource source, Map<LogicalDate, FillAmount> days) =>
      _context.inLane(ServiceLane.entries, () => _fill(trackerId, source, days));

  Future<int> _fill(
    String trackerId,
    AutoFillSource source,
    Map<LogicalDate, FillAmount> days,
  ) async {
    final tracker = await _context.repositories.trackers.get(trackerId);
    final field = tracker?.fieldFor(source);
    if (tracker == null || tracker.isDeleted || tracker.isArchived || field == null) return 0;
    if (tracker.autoFill != source || days.isEmpty) return 0;
    final entries = _context.repositories.entries;
    final now = _context.now();
    final dates = days.keys.toList()..sort();
    final around = await entries.inRange(
      dates.first.previous,
      dates.last.next,
      trackerId: trackerId,
    );
    final toSave = <Entry>[];
    final toDelete = <String>[];
    for (final day in dates) {
      final amount = days[day]!;
      final value = amount.valueFor(field.type);
      if (value == null) continue;
      final id = filledEntryId(trackerId, '$day');
      final stored = await entries.get(id);
      final onDay = around.where((entry) => entry.day == day);
      if (onDay.any((entry) => entry.isSkip)) continue;
      final others = onDay.where(
        (entry) =>
            entry.id != id &&
            (tracker.entryMode == EntryMode.once || entry.values.containsKey(field.id)),
      );
      final sameNight = around.where(
        (entry) => entry.filled == null && _overlap(entry.values[field.id], value),
      );
      if (others.isNotEmpty || sameNight.any((entry) => entry.id != id)) {
        if (stored != null && !stored.isDeleted && stored.filled != null) toDelete.add(id);
        continue;
      }
      if (stored != null && (stored.isDeleted || stored.filled == null)) continue;
      final old = stored?.values[field.id];
      if (old == value) continue;
      // The time in apps only grows during a day. A second phone with less of
      // it must not take it back.
      if (source == AutoFillSource.screenTime && old is DurationValue && value is DurationValue) {
        if (old.duration >= value.duration) continue;
      }
      final end = _context.logicalDay.endOf(day).subtract(const Duration(seconds: 1)).toUtc();
      final at = (amount.end ?? (now.isBefore(end) ? now : end)).toUtc();
      final filled = AutoFilled(source, field.id);
      toSave.add(
        stored?.copyWith(
              values: Map<String, FieldValue>.unmodifiable(<String, FieldValue>{
                ...stored.values,
                field.id: value,
              }),
              loggedAt: at,
              filled: filled,
              updatedAt: now,
            ) ??
            Entry(
              id: id,
              trackerId: trackerId,
              day: day,
              loggedAt: at,
              values: Map<String, FieldValue>.unmodifiable(<String, FieldValue>{field.id: value}),
              snapshot: _snapshotFor(tracker, day, const <Entry>[]),
              filled: filled,
              createdAt: now,
              updatedAt: now,
            ),
      );
    }
    if (toDelete.isNotEmpty) await entries.softDelete(toDelete, now);
    if (toSave.isNotEmpty) await entries.saveAll(toSave);
    return toDelete.length + toSave.length;
  }

  static bool _overlap(FieldValue? a, FieldValue b) =>
      a is TimeRangeValue &&
      b is TimeRangeValue &&
      a.start.isBefore(b.end) &&
      b.start.isBefore(a.end);

  /// Soft-deletes the entry and returns the token that undoes it.
  Future<UndoToken> delete(String entryId) async {
    await _context.inLane(
      ServiceLane.entries,
      () => _context.repositories.entries.softDelete(<String>[entryId], _context.now()),
    );
    return UndoToken(() => restore(entryId));
  }

  /// Restores a deleted entry. In a "once a day" tracker, an entry logged
  /// for the same day in the meantime moves to "recently deleted", so the
  /// day still holds one.
  Future<void> restore(String entryId) => _context.inLane(ServiceLane.entries, () async {
    final entries = _context.repositories.entries;
    final entry = await entries.get(entryId);
    if (entry == null || !entry.isDeleted) return;
    final tracker = await _context.repositories.trackers.get(entry.trackerId);
    if (!entry.isSkip && tracker?.entryMode == EntryMode.once) {
      final sameDay = await entries.inRange(entry.day, entry.day, trackerId: entry.trackerId);
      await entries.softDelete(<String>[
        for (final other in sameDay)
          if (!other.isSkip) other.id,
      ], _context.now());
    }
    await entries.restore(<String>[entryId], _context.now());
  });

  /// Puts an entry back exactly as it was in [before]: values, instant, day
  /// and snapshot, whatever the tracker's rules are now. This undoes a log
  /// that replaced the entry of a "once a day" tracker, which gave it the
  /// rules of the moment. Only `updatedAt` moves on, so that a sync sees the
  /// change. In such a tracker the day keeps this entry alone.
  Future<void> revert(Entry before) => _context.inLane(ServiceLane.entries, () async {
    final entries = _context.repositories.entries;
    final now = _context.now();
    final tracker = await _context.repositories.trackers.get(before.trackerId);
    if (!before.isSkip && tracker?.entryMode == EntryMode.once) {
      final sameDay = await entries.inRange(before.day, before.day, trackerId: before.trackerId);
      final others = <String>[
        for (final other in sameDay)
          if (!other.isSkip && other.id != before.id) other.id,
      ];
      if (others.isNotEmpty) await entries.softDelete(others, now);
    }
    await entries.save(before.copyWith(updatedAt: now));
  });

  /// Marks [day] skipped for the tracker: the day leaves every average and
  /// a streak passes over it. Anything logged that day is kept but not
  /// scored while the mark stands. Returns the marker (the existing one if
  /// the day was already skipped).
  Future<Entry> markDaySkipped(String trackerId, LogicalDate day) =>
      _context.inLane(ServiceLane.entries, () => _markDaySkipped(trackerId, day));

  Future<Entry> _markDaySkipped(String trackerId, LogicalDate day) async {
    await _requireTracker(trackerId);
    final entries = _context.repositories.entries;
    for (final entry in await entries.inRange(day, day, trackerId: trackerId)) {
      if (entry.isSkip) return entry;
    }
    final now = _context.now();
    final marker = Entry(
      id: _context.ids.newId(),
      trackerId: trackerId,
      kind: EntryKind.skip,
      day: day,
      loggedAt: now,
      createdAt: now,
      updatedAt: now,
    );
    await entries.save(marker);
    return marker;
  }

  /// Removes the skipped mark of [day] for the tracker, if there is one.
  Future<void> unmarkDaySkipped(String trackerId, LogicalDate day) =>
      _context.inLane(ServiceLane.entries, () async {
        final entries = _context.repositories.entries;
        final markers = <String>[
          for (final entry in await entries.inRange(day, day, trackerId: trackerId))
            if (entry.isSkip) entry.id,
        ];
        if (markers.isNotEmpty) await entries.softDelete(markers, _context.now());
      });

  ScoringConfig _snapshotFor(Tracker tracker, LogicalDate day, List<Entry> logsOfDay) {
    final current = tracker.currentConfig(dayStartHour: _context.logicalDay.startHour);
    if (!day.isBefore(_context.today)) {
      // A goal that starts tomorrow does not score today.
      final waits =
          tracker.history.isNotEmpty && tracker.history.last.effectiveFrom.isAfter(_context.today);
      final now = waits ? tracker.configOn(day) : null;
      final reads =
          now != null &&
          now.primaryFieldId == current.primaryFieldId &&
          now.primaryFieldType == current.primaryFieldType;
      return reads ? now : current;
    }
    Entry? latest;
    for (final entry in logsOfDay) {
      if (entry.snapshot == null) continue;
      if (latest == null || entry.loggedAt.isAfter(latest.loggedAt)) latest = entry;
    }
    final past = latest?.snapshot ?? tracker.configOn(day);
    // The rules of the past apply only while they still describe the same
    // field; otherwise the values being logged could not be read back.
    if (past == null ||
        past.primaryFieldId != current.primaryFieldId ||
        past.primaryFieldType != current.primaryFieldType) {
      return current;
    }
    return past;
  }

  Future<Tracker> _requireTracker(String id) async {
    final tracker = await _context.repositories.trackers.get(id);
    if (tracker == null || tracker.isDeleted) throw RecordNotFoundException('tracker', id);
    return tracker;
  }
}
