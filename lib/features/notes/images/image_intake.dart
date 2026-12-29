import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../../data/notes/jpeg.dart';

/// A picture made ready to be kept.
class TakenImage {
  /// Creates the picture.
  const TakenImage(this.bytes, this.width, this.height);

  /// The file: JPEG as it came, or PNG.
  final Uint8List bytes;

  /// Its size in pixels, upright.
  final int width, height;
}

/// Makes pictures small enough to keep.
abstract final class ImageIntake {
  /// The longest side of a kept picture in pixels: sharp across the widest
  /// sheet on the densest phone, and on a printed page.
  static const int maxSide = 1600;

  /// How good a JPEG has to be, of 100.
  static const int quality = 82;

  /// The most a kept picture may weigh. A photo is some 300 to 600 kB at
  /// [maxSide]; only PNG files full of detail come near this, and are made
  /// smaller until they fit.
  static const int maxBytes = 4 << 20;

  /// How many pictures can be put in at a time.
  static const int maxAtOnce = 10;

  /// Checks [bytes], a picture file from outside, and makes it fit. The notes
  /// of the camera, among them the place, are taken out. `null` when it is no
  /// picture this device can read.
  static Future<TakenImage?> take(Uint8List bytes) async {
    try {
      final (width, height) = await _sizeOf(bytes);
      final isJpeg = JpegInfo.read(bytes) != null;
      final fits = math.max(width, height) <= maxSide && bytes.length <= maxBytes;
      if (fits && (isJpeg || _isPng(bytes))) {
        return TakenImage(isJpeg ? JpegInfo.withoutNotes(bytes) : bytes, width, height);
      }
      var side = math.min(maxSide, math.max(width, height));
      while (true) {
        final small = await _asPng(bytes, side / math.max(width, height));
        if (small.bytes.length <= maxBytes || side < 400) return small;
        side = side * 3 ~/ 4;
      }
    } on Object {
      // The engine throws what it likes for a file it cannot read.
      return null;
    }
  }

  static bool _isPng(Uint8List bytes) =>
      bytes.length > 8 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E;

  static Future<(int, int)> _sizeOf(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    final size = (image.width, image.height);
    image.dispose();
    codec.dispose();
    return size;
  }

  static Future<TakenImage> _asPng(Uint8List bytes, double scale) async {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: (width, height) => ui.TargetImageSize(
        width: math.max(1, (width * scale).round()),
        height: math.max(1, (height * scale).round()),
      ),
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final taken = TakenImage(data!.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    return taken;
  }
}
