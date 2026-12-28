import '../models/json.dart';
import '../models/stored_record.dart';

/// A user-defined, coloured list of tasks.
class TaskList implements StoredRecord {
  /// Creates a list.
  const TaskList({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.sortOrder = 0,
    this.deletedAt,
  });

  /// Reads a list written by [toJson].
  factory TaskList.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return TaskList(
      id: json.string('id'),
      name: json.string('name'),
      color: json.integer('color'),
      sortOrder: json.optInteger('sortOrder') ?? 0,
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The list's name, as the user wrote it.
  final String name;

  /// The colour, as 0xAARRGGBB.
  final int color;

  /// Position in the user's order, lowest first.
  final int sortOrder;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// A copy with some values replaced. Pass `deletedAt: null` to restore.
  TaskList copyWith({
    String? name,
    int? color,
    int? sortOrder,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => TaskList(
    id: id,
    name: name ?? this.name,
    color: color ?? this.color,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'color': color,
    'sortOrder': sortOrder,
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is TaskList &&
      other.id == id &&
      other.name == name &&
      other.color == color &&
      other.sortOrder == sortOrder &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, name, color, sortOrder, instantHash(updatedAt));
}
