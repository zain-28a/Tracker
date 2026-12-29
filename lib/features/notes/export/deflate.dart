/// Compresses bytes the way PDF files hold them: deflate in a zlib wrapper.
library;

export 'deflate_io.dart' if (dart.library.js_interop) 'deflate_web.dart';
