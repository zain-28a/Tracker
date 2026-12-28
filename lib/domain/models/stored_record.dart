import 'json.dart';

/// What every stored record carries, so that sync between devices can be
/// added later without changing the model: a UUID, when it was created and
/// last changed, and a soft-delete stamp.
abstract interface class StoredRecord {
  /// A UUID, unique across devices.
  String get id;

  /// When the record was first created.
  DateTime get createdAt;

  /// When the record last changed. Import and sync keep the newer copy.
  DateTime get updatedAt;

  /// When the record was deleted, or `null` while it is live. Deleted
  /// records stay in storage for 30 days so the delete can be undone.
  DateTime? get deletedAt;

  /// The record as a JSON object. The same shape is stored and exported.
  JsonMap toJson();
}

/// Convenience over [StoredRecord].
extension StoredRecordState on StoredRecord {
  /// Whether the record has been soft-deleted.
  bool get isDeleted => deletedAt != null;
}
