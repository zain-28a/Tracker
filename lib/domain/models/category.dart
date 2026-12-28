import 'json.dart';
import 'stored_record.dart';

/// A user-defined group of trackers.
class Category implements StoredRecord {
  /// Creates a category.
  const Category({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.sortOrder = 0,
    this.deletedAt,
  });

  /// Reads a category written by [toJson].
  factory Category.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return Category(
      id: json.string('id'),
      name: json.string('name'),
      sortOrder: json.optInteger('sortOrder') ?? 0,
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The category's name, as the user wrote it.
  final String name;

  /// Position in the user's order, lowest first.
  final int sortOrder;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// A copy with some values replaced. Pass `deletedAt: null` to restore.
  Category copyWith({
    String? name,
    int? sortOrder,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => Category(
    id: id,
    name: name ?? this.name,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'sortOrder': sortOrder,
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.name == name &&
      other.sortOrder == sortOrder &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, name, sortOrder, instantHash(updatedAt));
}
