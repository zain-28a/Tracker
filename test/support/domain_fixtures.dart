// Builders for domain and data tests: short ways to make trackers, entries
// and predictable ids.

import 'package:disciline/domain/ids.dart';
import 'package:disciline/domain/models/models.dart';

/// Ids that count up: `id-1`, `id-2`, ...
class SequentialIds implements IdGenerator {
  /// Creates a generator whose ids begin with [prefix], one for each device.
  SequentialIds([this.prefix = '']);

  /// What the ids begin with.
  final String prefix;
  int _next = 0;

  @override
  String newId() => '${prefix}id-${++_next}';
}

/// A fixed instant used as "created" in fixtures.
final DateTime fixtureInstant = DateTime.utc(2026, 12, 1, 12);

/// Shorthand for a logical date in December 2026.
LogicalDate dec(int day) => LogicalDate(2026, 12, day);

/// Two hours, in seconds: the owner's phone limit.
const double twoHours = 2 * 3600;

/// A tracker with one primary field of [type] (id `f`), scheduled from
/// [from] with [goal] and [schedule].
Tracker trackerWith({
  String id = 't',
  FieldType type = FieldType.duration,
  Goal goal = const Goal.atLeast(3600),
  Schedule? schedule,
  LogicalDate? from,
  String? categoryId,
  EntryMode entryMode = EntryMode.many,
  List<ConfigRevision>? history,
}) {
  final field = FieldDefinition(id: 'f', name: 'Value', type: type, ratingMax: 10);
  final config = ScoringConfig(
    primaryFieldId: 'f',
    primaryFieldType: type,
    goal: goal,
    schedule: schedule,
  );
  return Tracker(
    id: id,
    name: 'Tracker $id',
    icon: 'book',
    color: 0xFF7C9EFF,
    categoryId: categoryId,
    fields: <FieldDefinition>[field],
    primaryFieldId: 'f',
    entryMode: entryMode,
    goal: goal,
    schedule: schedule,
    history:
        history ?? <ConfigRevision>[ConfigRevision(effectiveFrom: from ?? dec(1), config: config)],
    createdAt: fixtureInstant,
    updatedAt: fixtureInstant,
  );
}

int _entryCount = 0;

/// A log entry of [value] for [tracker] on [day], with the tracker's current
/// rules as its snapshot unless [snapshot] is given.
Entry logOn(
  Tracker tracker,
  LogicalDate day,
  FieldValue value, {
  ScoringConfig? snapshot,
  DateTime? loggedAt,
  String? id,
}) {
  final at = loggedAt ?? DateTime.utc(day.year, day.month, day.day, 12, 0, _entryCount);
  return Entry(
    id: id ?? 'e-${++_entryCount}',
    trackerId: tracker.id,
    day: day,
    loggedAt: at,
    values: <String, FieldValue>{tracker.primaryFieldId: value},
    snapshot: snapshot ?? tracker.currentConfig(dayStartHour: 5),
    createdAt: at,
    updatedAt: at,
  );
}

/// A duration entry of [minutes] minutes.
Entry minutesOn(Tracker tracker, LogicalDate day, int minutes, {ScoringConfig? snapshot}) =>
    logOn(tracker, day, DurationValue(Duration(minutes: minutes)), snapshot: snapshot);

/// A skipped-day marker.
Entry skipOn(Tracker tracker, LogicalDate day) {
  final at = DateTime.utc(day.year, day.month, day.day, 12);
  return Entry(
    id: 'e-${++_entryCount}',
    trackerId: tracker.id,
    kind: EntryKind.skip,
    day: day,
    loggedAt: at,
    createdAt: at,
    updatedAt: at,
  );
}
