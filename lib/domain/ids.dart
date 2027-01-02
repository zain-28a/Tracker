import 'package:uuid/uuid.dart';

/// Makes the ids of new records.
///
/// Injected, so tests can use predictable ids.
abstract interface class IdGenerator {
  /// A new id, unique across devices.
  String newId();
}

/// The id of the entry that fills itself for [day] (as `yyyy-MM-dd`) of a
/// tracker. The same on every device, so that two that fill the same day write
/// one record.
String filledEntryId(String trackerId, String day) =>
    const Uuid().v5(Namespace.url.value, 'disciline:filled:$trackerId:$day');

/// Random version 4 UUIDs: unique without a server, which is what later
/// sync between devices needs.
class UuidGenerator implements IdGenerator {
  /// Creates the generator.
  const UuidGenerator();

  static const Uuid _uuid = Uuid();

  @override
  String newId() => _uuid.v4();
}
