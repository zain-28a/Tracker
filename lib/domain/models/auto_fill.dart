import 'field.dart';
import 'json.dart';

/// Where the values of a tracker may come from by themselves. The names are
/// part of the stored format.
enum AutoFillSource {
  /// The time in apps, from Android's usage history.
  screenTime,

  /// The sleep a watch recorded, from Health Connect.
  sleep;

  /// Whether a field of [type] can hold what this source measures.
  bool fits(FieldType type) => switch (this) {
    screenTime => type == FieldType.duration,
    sleep => type == FieldType.duration || type == FieldType.timeRange,
  };

  /// The source called [name]; `null` for none, and for one that only a later
  /// version knows.
  static AutoFillSource? named(String? name) => values.where((s) => s.name == name).firstOrNull;
}

/// The mark of an entry whose value was filled in by itself. It goes when the
/// user changes that value: from then on the entry is theirs.
class AutoFilled {
  /// Marks the field [fieldId] as filled from [source].
  const AutoFilled(this.source, this.fieldId);

  /// Reads what [toJson] wrote; `null` for a source this version does not know.
  static AutoFilled? fromJson(JsonReader? json) {
    if (json == null) return null;
    final source = AutoFillSource.named(json.optString('source'));
    final field = json.optString('field');
    return source == null || field == null ? null : AutoFilled(source, field);
  }

  /// Where the value came from.
  final AutoFillSource source;

  /// The field it was filled into.
  final String fieldId;

  /// The mark as JSON.
  JsonMap toJson() => <String, Object?>{'source': source.name, 'field': fieldId};

  @override
  bool operator ==(Object other) =>
      other is AutoFilled && other.source == source && other.fieldId == fieldId;

  @override
  int get hashCode => Object.hash(source, fieldId);
}
