import '../models/json.dart';
import '../models/stored_record.dart';

/// The settings that hold on every device of an account. Only the hour a day
/// starts at is one: it decides which day an entry counts for. All others are
/// about one device and stay there.
class SharedSettings implements StoredRecord {
  /// Creates the record.
  const SharedSettings({
    required this.dayStartHour,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Reads the JSON form.
  factory SharedSettings.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    final hour = json.integer('dayStartHour');
    if (hour < 0 || hour > 23) throw ModelFormatException('$path.dayStartHour', 'expected 0 to 23');
    return SharedSettings(
      dayStartHour: hour,
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
    );
  }

  /// The id of the only record.
  static const String onlyId = 'app';

  @override
  String get id => onlyId;

  /// The local hour at which a day starts.
  final int dayStartHour;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  DateTime? get deletedAt => null;

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'dayStartHour': dayStartHour,
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
  };
}
