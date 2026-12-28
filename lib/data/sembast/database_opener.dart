/// Opens the app's database with the right sembast factory for the platform:
/// a file on devices, IndexedDB on the web.
library;

export 'database_opener_io.dart' if (dart.library.js_interop) 'database_opener_web.dart';
