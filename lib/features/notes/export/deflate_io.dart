import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

/// Compresses [bytes] apart from the screen's thread.
Future<Uint8List> deflate(Uint8List bytes) async {
  final transferable = TransferableTypedData.fromList(<Uint8List>[bytes]);
  return Isolate.run(() {
    final plain = transferable.materialize().asUint8List();
    return Uint8List.fromList(ZLibCodec(level: 6).encode(plain));
  });
}
