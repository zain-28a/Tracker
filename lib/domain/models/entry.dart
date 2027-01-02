import '../../core/time/logical_day.dart';
import 'auto_fill.dart';
import 'field.dart';
import 'field_value.dart';
import 'json.dart';
import 'scoring_config.dart';
import 'stored_record.dart';
import 'tracker.dart';

/// What an entry records.
enum EntryKind {
  /// Values for the tracker's fields.
  log,

  /// A marker that the day was skipped on purpose: it leaves every average
  /// and does not break a streak. It holds no values.
  skip,
}

/// One logged record of a tracker, or a skipped-day marker.
class Entry implements StoredRecord {
  /// Creates an entry. Screens log through `EntryService`, which fills in
  /// the id, the day, the dates and the snapshot.
  const Entry({
    required this.id,
    required this.trackerId,
    required this.day,
    required this.loggedAt,
    required this.createdAt,
    required this.updatedAt,
    this.kind = EntryKind.log,
    this.values = const <String, FieldValue>{},
    this.snapshot,
    this.filled,
    this.deletedAt,
  });

  /// Reads an entry written by [toJson].
  factory Entry.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    final snapshot = json.optObject('snapshot');
    return Entry(
      id: json.string('id'),
      trackerId: json.string('trackerId'),
      kind: json.has('kind') ? json.enumValue('kind', EntryKind.values) : EntryKind.log,
      day: json.date('day'),
      loggedAt: json.instant('loggedAt'),
      values: <String, FieldValue>{
        for (final e in json.entries('values').entries)
          e.key: FieldValue.fromJson(JsonReader.of(e.value, '$path.values.${e.key}')),
      },
      snapshot: snapshot == null ? null : ScoringConfig.fromJson(snapshot),
      filled: AutoFilled.fromJson(json.optObject('filled')),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The tracker the entry belongs to.
  final String trackerId;

  /// A log of values, or a skipped-day marker.
  final EntryKind kind;

  /// The logical day the entry counts for. Fixed when it is logged, so a
  /// later change of the day start hour does not move it.
  final LogicalDate day;

  /// The instant the entry is about: when it was logged, or the moment the
  /// user chose when logging for an earlier time.
  final DateTime loggedAt;

  /// The values, keyed by field id. A field left empty has no key.
  final Map<String, FieldValue> values;

  /// The scoring rules at the time of logging. Past days are scored from
  /// this, never from the tracker's present configuration.
  final ScoringConfig? snapshot;

  /// Which value was filled in by itself, or `null` when the user logged it
  /// or has changed it since.
  final AutoFilled? filled;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether this is a skipped-day marker.
  bool get isSkip => kind == EntryKind.skip;

  /// The value of the field the snapshot calls primary, or `null`.
  FieldValue? get primaryValue => snapshot == null ? null : values[snapshot!.primaryFieldId];

  /// A copy with some values replaced. Pass `deletedAt: null` to restore.
  Entry copyWith({
    String? id,
    LogicalDate? day,
    DateTime? loggedAt,
    Map<String, FieldValue>? values,
    Object? snapshot = unset,
    Object? filled = unset,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => Entry(
    id: id ?? this.id,
    trackerId: trackerId,
    kind: kind,
    day: day ?? this.day,
    loggedAt: loggedAt ?? this.loggedAt,
    values: values ?? this.values,
    snapshot: identical(snapshot, unset) ? this.snapshot : snapshot as ScoringConfig?,
    filled: identical(filled, unset) ? this.filled : filled as AutoFilled?,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  /// A copy with [next] as its values. The mark of a value that was filled in
  /// by itself stays only while that value does.
  Entry withValues(Map<String, FieldValue> next) => copyWith(
    values: next,
    filled: filled != null && next[filled!.fieldId] == values[filled!.fieldId] ? filled : null,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'trackerId': trackerId,
    'kind': kind.name,
    'day': day.toString(),
    'loggedAt': instantToJson(loggedAt),
    'values': <String, Object?>{for (final e in values.entries) e.key: e.value.toJson()},
    if (snapshot != null) 'snapshot': snapshot!.toJson(),
    if (filled != null) 'filled': filled!.toJson(),
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is Entry &&
      other.id == id &&
      other.trackerId == trackerId &&
      other.kind == kind &&
      other.day == day &&
      sameInstant(other.loggedAt, loggedAt) &&
      _sameValues(other.values, values) &&
      other.snapshot == snapshot &&
      other.filled == filled &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, trackerId, day, instantHash(updatedAt));

  static bool _sameValues(Map<String, FieldValue> a, Map<String, FieldValue> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (b[e.key] != e.value) return false;
    }
    return true;
  }
}

/// Whether [ours] stay when both sides logged one day of a "once a day"
/// tracker: what the user logged goes before what filled itself in, then the
/// latest change wins. On a tie ours stay when [oursOnTie].
bool keepsOurs(List<Entry> ours, List<Entry> theirs, {required bool oursOnTie}) {
  bool isFilled(List<Entry> side) => side.every((entry) => entry.filled != null);
  if (isFilled(ours) != isFilled(theirs)) return isFilled(theirs);
  DateTime latest(List<Entry> side) =>
      side.map((e) => e.updatedAt).reduce((a, b) => b.isAfter(a) ? b : a);
  final order = latest(ours).compareTo(latest(theirs));
  return order == 0 ? oursOnTie : order > 0;
}

/// Why a set of values cannot be logged for a tracker.
enum EntryIssue {
  /// A value is keyed by an id that is not a field of the tracker.
  unknownField,

  /// A value's type differs from its field's type.
  wrongType,

  /// A rating is below 1 or above the field's maximum.
  ratingOutOfRange,

  /// A selection names an option the field does not have.
  unknownOption,

  /// A number is not finite, or a duration is negative.
  valueOutOfRange,
}

/// Thrown when values do not fit the tracker they are logged for.
class EntryValidationException implements Exception {
  /// Creates the error for [fieldId].
  const EntryValidationException(this.issue, this.fieldId);

  /// What is wrong.
  final EntryIssue issue;

  /// The field (or unknown key) concerned.
  final String fieldId;

  @override
  String toString() => 'EntryValidationException: ${issue.name} ($fieldId)';
}

/// Checks [values] against the fields of [tracker]; throws an
/// [EntryValidationException] on the first problem.
void validateEntryValues(Tracker tracker, Map<String, FieldValue> values) {
  for (final e in values.entries) {
    final field = tracker.field(e.key);
    if (field == null) throw EntryValidationException(EntryIssue.unknownField, e.key);
    final value = e.value;
    if (value.type != field.type) throw EntryValidationException(EntryIssue.wrongType, e.key);
    final bool ok = switch (value) {
      RatingValue(:final value) => value >= 1 && value <= field.ratingMax,
      SingleSelectValue(:final optionId) => field.option(optionId) != null,
      MultiSelectValue(:final optionIds) => optionIds.every((id) => field.option(id) != null),
      NumberValue(:final value) => value.isFinite,
      DurationValue(:final duration) => !duration.isNegative,
      TimeRangeValue() || TimeOfDayValue() || YesNoValue() || TextValue() => true,
    };
    if (!ok) {
      throw EntryValidationException(switch (field.type) {
        FieldType.rating => EntryIssue.ratingOutOfRange,
        FieldType.singleSelect || FieldType.multiSelect => EntryIssue.unknownOption,
        _ => EntryIssue.valueOutOfRange,
      }, e.key);
    }
  }
}
