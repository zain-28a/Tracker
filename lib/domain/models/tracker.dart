import '../../core/time/logical_day.dart';
import 'auto_fill.dart';
import 'field.dart';
import 'goal.dart';
import 'json.dart';
import 'schedule.dart';
import 'scoring_config.dart';
import 'stored_record.dart';

/// How many entries a tracker takes per logical day.
enum EntryMode {
  /// One entry per day: logging again replaces it.
  once,

  /// Any number of entries per day; they add up.
  many,
}

/// Something the user tracks: a name, a look, an ordered list of fields and
/// the rules (goal, schedule) its days are scored by.
class Tracker implements StoredRecord {
  /// Creates a tracker. Screens do not call this directly: they build a
  /// draft and hand it to `TrackerService.create`, which fills in the id,
  /// the dates, the order and the revision history.
  const Tracker({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.fields,
    required this.primaryFieldId,
    required this.createdAt,
    required this.updatedAt,
    this.categoryId,
    this.entryMode = EntryMode.many,
    this.goal = const Goal.none(),
    this.schedule,
    this.showOnTimeline = true,
    this.autoFill,
    this.archivedAt,
    this.sortOrder = 0,
    this.history = const <ConfigRevision>[],
    this.deletedAt,
  });

  /// Reads a tracker written by [toJson].
  factory Tracker.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    final schedule = json.optObject('schedule');
    final goal = json.optObject('goal');
    final tracker = Tracker(
      id: json.string('id'),
      name: json.string('name'),
      icon: json.optString('icon') ?? '',
      color: json.optInteger('color') ?? 0xFFFFFFFF,
      categoryId: json.optString('categoryId'),
      fields: json.objects('fields', FieldDefinition.fromJson),
      primaryFieldId: json.string('primaryFieldId'),
      entryMode: json.has('entryMode')
          ? json.enumValue('entryMode', EntryMode.values)
          : EntryMode.many,
      goal: goal == null ? const Goal.none() : Goal.fromJson(goal),
      schedule: schedule == null ? null : Schedule.fromJson(schedule),
      showOnTimeline: json.optBoolean('showOnTimeline') ?? true,
      autoFill: AutoFillSource.named(json.optString('autoFill')),
      archivedAt: json.optInstant('archivedAt'),
      sortOrder: json.optInteger('sortOrder') ?? 0,
      history: json.objects('history', ConfigRevision.fromJson)
        ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom)),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
    if (tracker.primaryField == null) {
      throw ModelFormatException('$path.primaryFieldId', 'names no field of the tracker');
    }
    if (!tracker.goal.isValidFor(tracker.primaryField!.type)) {
      throw ModelFormatException('$path.goal', 'goal values are out of range');
    }
    return tracker;
  }

  @override
  final String id;

  /// The tracker's name, as the user wrote it.
  final String name;

  /// The key of the tracker's icon in the app's icon set.
  final String icon;

  /// The tracker's colour, as a 32-bit ARGB value.
  final int color;

  /// The id of the tracker's category, or `null` for none.
  final String? categoryId;

  /// The fields, in the user's order.
  final List<FieldDefinition> fields;

  /// The id of the field that the goal and the tiles read.
  final String primaryFieldId;

  /// One entry per day, or many.
  final EntryMode entryMode;

  /// The goal on the primary field's daily total.
  final Goal goal;

  /// The schedule, or `null` for none (every day when there is a goal).
  final Schedule? schedule;

  /// Whether the tracker's time ranges are drawn on the day strip.
  final bool showOnTimeline;

  /// Where the values come from by themselves, or `null` when the user logs
  /// them. Only devices that have the source, and may read it, fill.
  final AutoFillSource? autoFill;

  /// When the tracker was archived, or `null` while it is in use. Archiving
  /// also pauses [history], so the tracker is not scheduled while archived
  /// and its past stays as it was.
  final DateTime? archivedAt;

  /// Position in the user's order, lowest first.
  final int sortOrder;

  /// The scoring rules over time, oldest first. Each revision applies from
  /// its date until the next one, and a revision may be a pause. Maintained
  /// by `TrackerService`; days before the first revision are not scheduled.
  final List<ConfigRevision> history;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether the tracker is archived.
  bool get isArchived => archivedAt != null;

  /// The field with [fieldId], or `null`.
  FieldDefinition? field(String fieldId) {
    for (final field in fields) {
      if (field.id == fieldId) return field;
    }
    return null;
  }

  /// The primary field, or `null` if [primaryFieldId] names none.
  FieldDefinition? get primaryField => field(primaryFieldId);

  /// The first field a timer can fill, preferring the primary field; `null`
  /// when the tracker has no duration or time-range field.
  FieldDefinition? get timerField {
    final primary = primaryField;
    if (primary != null && primary.type.isTimed) return primary;
    for (final field in fields) {
      if (field.type.isTimed) return field;
    }
    return null;
  }

  /// The field that [source] would fill: the primary one if it can, else the
  /// first that can; `null` when none can.
  FieldDefinition? fieldFor(AutoFillSource source) {
    final primary = primaryField;
    if (primary != null && source.fits(primary.type)) return primary;
    return fields.where((field) => source.fits(field.type)).firstOrNull;
  }

  /// The scoring rules as they are now, for a day that starts at
  /// [dayStartHour]. This is what an entry logged now takes as its snapshot.
  ScoringConfig currentConfig({required int dayStartHour}) {
    final primary = primaryField;
    return ScoringConfig(
      primaryFieldId: primaryFieldId,
      primaryFieldType: primary?.type ?? FieldType.text,
      unit: primary?.unit,
      goal: goal,
      schedule: schedule,
      dayStartHour: dayStartHour,
    );
  }

  /// The scoring rules in force on [day] according to [history], or `null`
  /// when [day] is before the first revision or falls in a pause.
  ScoringConfig? configOn(LogicalDate day) {
    ScoringConfig? found;
    for (final revision in history) {
      if (revision.effectiveFrom.isAfter(day)) break;
      found = revision.config;
    }
    return found;
  }

  /// A copy with some values replaced. Pass `null` for [categoryId],
  /// [schedule], [autoFill], [archivedAt] or [deletedAt] to clear them.
  Tracker copyWith({
    String? id,
    String? name,
    String? icon,
    int? color,
    Object? categoryId = unset,
    List<FieldDefinition>? fields,
    String? primaryFieldId,
    EntryMode? entryMode,
    Goal? goal,
    Object? schedule = unset,
    bool? showOnTimeline,
    Object? autoFill = unset,
    Object? archivedAt = unset,
    int? sortOrder,
    List<ConfigRevision>? history,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => Tracker(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    categoryId: identical(categoryId, unset) ? this.categoryId : categoryId as String?,
    fields: fields ?? this.fields,
    primaryFieldId: primaryFieldId ?? this.primaryFieldId,
    entryMode: entryMode ?? this.entryMode,
    goal: goal ?? this.goal,
    schedule: identical(schedule, unset) ? this.schedule : schedule as Schedule?,
    showOnTimeline: showOnTimeline ?? this.showOnTimeline,
    autoFill: identical(autoFill, unset) ? this.autoFill : autoFill as AutoFillSource?,
    archivedAt: identical(archivedAt, unset) ? this.archivedAt : archivedAt as DateTime?,
    sortOrder: sortOrder ?? this.sortOrder,
    history: history ?? this.history,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'categoryId': categoryId,
    'fields': <Object?>[for (final field in fields) field.toJson()],
    'primaryFieldId': primaryFieldId,
    'entryMode': entryMode.name,
    'goal': goal.toJson(),
    if (schedule != null) 'schedule': schedule!.toJson(),
    'showOnTimeline': showOnTimeline,
    if (autoFill != null) 'autoFill': autoFill!.name,
    'archivedAt': instantToJson(archivedAt),
    'sortOrder': sortOrder,
    'history': <Object?>[for (final revision in history) revision.toJson()],
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is Tracker &&
      other.id == id &&
      other.name == name &&
      other.icon == icon &&
      other.color == color &&
      other.categoryId == categoryId &&
      sameItems(other.fields, fields) &&
      other.primaryFieldId == primaryFieldId &&
      other.entryMode == entryMode &&
      other.goal == goal &&
      other.schedule == schedule &&
      other.showOnTimeline == showOnTimeline &&
      other.autoFill == autoFill &&
      sameInstant(other.archivedAt, archivedAt) &&
      other.sortOrder == sortOrder &&
      sameItems(other.history, history) &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, name, sortOrder, instantHash(updatedAt));
}
