import '../models/stored_record.dart';

/// The outcome of merging imported records of one kind into stored ones.
class MergeResult<T extends StoredRecord> {
  /// Creates a result.
  const MergeResult({
    required this.toWrite,
    required this.added,
    required this.updated,
    required this.kept,
  });

  /// The records to save: the new ones and the ones that replace an older
  /// stored copy.
  final List<T> toWrite;

  /// How many imported records were not in storage.
  final int added;

  /// How many imported records replaced an older stored copy.
  final int updated;

  /// How many imported records were ignored because the stored copy is the
  /// same age or newer.
  final int kept;
}

/// Merges [incoming] records into [existing] ones **by id, newest wins**:
///
/// * an id not in storage is added;
/// * an id in storage is replaced only when the imported copy's `updatedAt`
///   is later; on a tie the stored copy stays;
/// * stored records that the import does not mention are left alone.
///
/// A deleted copy is a newer state like any other, so a delete made on
/// another device carries over, and so does a restore.
MergeResult<T> mergeById<T extends StoredRecord>(Iterable<T> existing, Iterable<T> incoming) {
  final stored = <String, T>{for (final record in existing) record.id: record};
  final toWrite = <T>[];
  var added = 0;
  var updated = 0;
  var kept = 0;
  for (final record in incoming) {
    final current = stored[record.id];
    if (current == null) {
      added++;
      toWrite.add(record);
    } else if (record.updatedAt.isAfter(current.updatedAt)) {
      updated++;
      toWrite.add(record);
    } else {
      kept++;
    }
  }
  return MergeResult<T>(toWrite: toWrite, added: added, updated: updated, kept: kept);
}
