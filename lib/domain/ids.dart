import 'package:uuid/uuid.dart';

/// Makes the ids of new records.
///
/// Injected, so tests can use predictable ids.
abstract interface class IdGenerator {
  /// A new id, unique across devices.
  String newId();
}

/// Random version 4 UUIDs: unique without a server, which is what later
/// sync between devices needs.
class UuidGenerator implements IdGenerator {
  /// Creates the generator.
  const UuidGenerator();

  static const Uuid _uuid = Uuid();

  @override
  String newId() => _uuid.v4();
}
