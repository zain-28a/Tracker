import 'json.dart';

/// The nine kinds of field a tracker can have.
enum FieldType {
  /// A start and an end instant; the duration is derived.
  timeRange,

  /// A time of day, such as a wake-up time.
  timeOfDay,

  /// A length of time.
  duration,

  /// A number with an optional unit text.
  number,

  /// Done or not done.
  yesNo,

  /// A whole-number rating from 1 to a user-defined maximum (3 to 10).
  rating,

  /// One choice out of the user's options.
  singleSelect,

  /// Any number of choices out of the user's options.
  multiSelect,

  /// Free text.
  text;

  /// Whether a day's entries of this type add up to a number, which is what
  /// a goal needs. Selections and text do not.
  bool get isMeasurable => switch (this) {
    timeRange || timeOfDay || duration || number || yesNo || rating => true,
    singleSelect || multiSelect || text => false,
  };

  /// Whether a timer can fill a field of this type.
  bool get isTimed => this == timeRange || this == duration;

  /// Whether the field offers the user's own options.
  bool get hasOptions => this == singleSelect || this == multiSelect;

  /// What the daily total of this type is measured in. `null` for types that are not measurable.
  MeasureUnit? get measureUnit => switch (this) {
    timeRange || duration => MeasureUnit.seconds,
    timeOfDay => MeasureUnit.minutesIntoDay,
    number => MeasureUnit.number,
    yesNo => MeasureUnit.done,
    rating => MeasureUnit.rating,
    singleSelect || multiSelect || text => null,
  };
}

/// What a daily total is measured in. Goal values use the same unit, except
/// that a time-of-day goal is written in wall-clock minutes since midnight
/// (see `Goal`).
enum MeasureUnit {
  /// Seconds of time: time ranges and durations. Two hours is `7200`.
  seconds,

  /// Minutes since the start of the logical day, so that with a 05:00 day
  /// start 23:30 (1110) is earlier than 00:30 (1170).
  minutesIntoDay,

  /// The field's own unit (pages, litres, ...).
  number,

  /// `1` when done, `0` when not.
  done,

  /// Rating points.
  rating,
}

/// One of the user's choices in a select field.
class SelectOption {
  /// Creates an option.
  const SelectOption({required this.id, required this.label});

  /// Reads an option written by [toJson].
  factory SelectOption.fromJson(JsonReader json) =>
      SelectOption(id: json.string('id'), label: json.string('label'));

  /// A UUID. Entries store this, so renaming the label keeps old entries.
  final String id;

  /// The text shown to the user.
  final String label;

  /// A copy with a new label.
  SelectOption copyWith({String? label}) => SelectOption(id: id, label: label ?? this.label);

  /// The option as JSON.
  JsonMap toJson() => <String, Object?>{'id': id, 'label': label};

  @override
  bool operator ==(Object other) => other is SelectOption && other.id == id && other.label == label;

  @override
  int get hashCode => Object.hash(id, label);
}

/// One field of a tracker: its name, its type and the settings of that type.
///
/// Use the named constructors; each asks only for what its type needs.
class FieldDefinition {
  /// Creates a field with every setting given. Prefer the named constructors.
  const FieldDefinition({
    required this.id,
    required this.name,
    required this.type,
    this.unit,
    this.ratingMax = defaultRatingMax,
    this.options = const <SelectOption>[],
  });

  /// A start-to-end time range.
  const FieldDefinition.timeRange({required String id, required String name})
    : this(id: id, name: name, type: FieldType.timeRange);

  /// A time of day.
  const FieldDefinition.timeOfDay({required String id, required String name})
    : this(id: id, name: name, type: FieldType.timeOfDay);

  /// A length of time.
  const FieldDefinition.duration({required String id, required String name})
    : this(id: id, name: name, type: FieldType.duration);

  /// A number, with an optional [unit] such as "pages".
  const FieldDefinition.number({required String id, required String name, String? unit})
    : this(id: id, name: name, type: FieldType.number, unit: unit);

  /// Done or not done.
  const FieldDefinition.yesNo({required String id, required String name})
    : this(id: id, name: name, type: FieldType.yesNo);

  /// A rating from 1 to [max], where [max] is 3 to 10.
  const FieldDefinition.rating({required String id, required String name, int max = 5})
    : this(id: id, name: name, type: FieldType.rating, ratingMax: max);

  /// One choice out of [options].
  const FieldDefinition.singleSelect({
    required String id,
    required String name,
    required List<SelectOption> options,
  }) : this(id: id, name: name, type: FieldType.singleSelect, options: options);

  /// Any number of choices out of [options].
  const FieldDefinition.multiSelect({
    required String id,
    required String name,
    required List<SelectOption> options,
  }) : this(id: id, name: name, type: FieldType.multiSelect, options: options);

  /// Free text.
  const FieldDefinition.text({required String id, required String name})
    : this(id: id, name: name, type: FieldType.text);

  /// Reads a field written by [toJson].
  factory FieldDefinition.fromJson(JsonReader json) {
    final max = json.optInteger('ratingMax') ?? defaultRatingMax;
    return FieldDefinition(
      id: json.string('id'),
      name: json.string('name'),
      type: json.enumValue('type', FieldType.values),
      unit: json.optString('unit'),
      ratingMax: max.clamp(minRatingMax, maxRatingMax),
      options: json.objects('options', SelectOption.fromJson),
    );
  }

  /// The smallest maximum a rating may have.
  static const int minRatingMax = 3;

  /// The largest maximum a rating may have.
  static const int maxRatingMax = 10;

  /// The maximum a new rating field starts with.
  static const int defaultRatingMax = 5;

  /// A UUID. Entries key their values by this.
  final String id;

  /// The field's name, as the user wrote it.
  final String name;

  /// The kind of value the field holds.
  final FieldType type;

  /// The unit text of a number field, or `null`.
  final String? unit;

  /// The highest rating, for a rating field.
  final int ratingMax;

  /// The choices of a select field, in the user's order.
  final List<SelectOption> options;

  /// The option with [optionId], or `null`.
  SelectOption? option(String optionId) {
    for (final option in options) {
      if (option.id == optionId) return option;
    }
    return null;
  }

  /// A copy with some values replaced. Pass `unit: null` to clear the unit.
  FieldDefinition copyWith({
    String? id,
    String? name,
    FieldType? type,
    Object? unit = unset,
    int? ratingMax,
    List<SelectOption>? options,
  }) => FieldDefinition(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    unit: identical(unit, unset) ? this.unit : unit as String?,
    ratingMax: ratingMax ?? this.ratingMax,
    options: options ?? this.options,
  );

  /// The field as JSON.
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'type': type.name,
    if (unit != null) 'unit': unit,
    if (type == FieldType.rating) 'ratingMax': ratingMax,
    if (type.hasOptions) 'options': <Object?>[for (final o in options) o.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is FieldDefinition &&
      other.id == id &&
      other.name == name &&
      other.type == type &&
      other.unit == unit &&
      (type != FieldType.rating || other.ratingMax == ratingMax) &&
      (!type.hasOptions || sameItems(other.options, options));

  @override
  int get hashCode => Object.hash(id, name, type, unit);
}
