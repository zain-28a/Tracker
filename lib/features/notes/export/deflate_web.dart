import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Compresses [bytes] with the browser's own compressor.
Future<Uint8List> deflate(Uint8List bytes) async {
  final packed = web.Blob(<JSAny>[bytes.toJS].toJS)
      .stream()
      .pipeThrough(web.CompressionStream('deflate') as web.ReadableWritablePair);
  final buffer = await web.Response(packed).arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}
