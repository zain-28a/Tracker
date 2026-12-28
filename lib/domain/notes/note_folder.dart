import '../models/json.dart';
import '../models/stored_record.dart';

/// A user-defined folder of notes. Folders do not nest.
class NoteFolder implements StoredRecord {
  /// Creates a folder.
  const NoteFolder({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.sortOrder = 0,
    this.deletedAt,
  });

  /// Reads a folder written by [toJson].
  factory NoteFolder.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return NoteFolder(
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

  /// The folder's name, as the user wrote it.
  final String name;

  /// Position in the user's order, lowest first.
  final int sortOrder;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// The user's order.
  static int compare(NoteFolder a, NoteFolder b) {
    final byOrder = a.sortOrder.compareTo(b.sortOrder);
    return byOrder != 0 ? byOrder : a.createdAt.compareTo(b.createdAt);
  }

  /// A copy with some values replaced. Pass `deletedAt: null` to restore.
  NoteFolder copyWith({
    String? name,
    int? sortOrder,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => NoteFolder(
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
      other is NoteFolder &&
      other.id == id &&
      other.name == name &&
      other.sortOrder == sortOrder &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, name, sortOrder, instantHash(updatedAt));
}
