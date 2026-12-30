// The health plugin is left out of the web build altogether.
export 'platform_health_source_stub.dart' if (dart.library.io) 'platform_health_source_io.dart';
