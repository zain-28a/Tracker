import 'dart:typed_data';

/// What a JPEG file says about its picture, read without decoding it.
class JpegInfo {
  const JpegInfo._(this.width, this.height, this.components, this.orientation);

  /// The size as stored, before [orientation] is applied.
  final int width, height;

  /// 1 for grey, 3 for colour.
  final int components;

  /// The Exif orientation, 1 to 8; 1 is upright.
  final int orientation;

  /// Reads [bytes], or returns `null` when they are not a JPEG file this can
  /// make sense of.
  static JpegInfo? read(Uint8List bytes) {
    var orientation = 1;
    for (final part in _parts(bytes)) {
      if (part.marker == 0xE1) orientation = _orientationIn(bytes, part) ?? orientation;
      final isFrame =
          part.marker >= 0xC0 &&
          part.marker <= 0xCF &&
          !const <int>{0xC4, 0xC8, 0xCC}.contains(part.marker);
      if (!isFrame || part.end - part.start < 10) continue;
      int at(int offset) => bytes[part.start + 4 + offset];
      return JpegInfo._(at(3) << 8 | at(4), at(1) << 8 | at(2), at(5), orientation);
    }
    return null;
  }

  /// [bytes] without what the camera noted: the place, the time, the device.
  /// Only the orientation stays. What is no JPEG file comes back as it is.
  static Uint8List withoutNotes(Uint8List bytes) {
    final parts = _parts(bytes).toList();
    if (parts.isEmpty) return bytes;
    final orientation = read(bytes)?.orientation ?? 1;
    final result = BytesBuilder(copy: false)..add(const <int>[0xFF, 0xD8]);
    if (orientation != 1) result.add(_orientationPart(orientation));
    for (final part in parts) {
      // Exif and XMP, Photoshop's and comments. Colour profiles stay.
      if (const <int>{0xE1, 0xED, 0xFE}.contains(part.marker)) continue;
      result.add(Uint8List.sublistView(bytes, part.start, part.end));
    }
    result.add(Uint8List.sublistView(bytes, parts.last.end));
    return result.takeBytes();
  }

  /// The parts of the file before the picture itself.
  static Iterable<({int marker, int start, int end})> _parts(Uint8List bytes) sync* {
    if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) return;
    var at = 2;
    while (at + 4 <= bytes.length && bytes[at] == 0xFF) {
      final marker = bytes[at + 1];
      if (marker == 0xFF) {
        at++;
        continue;
      }
      if (marker == 0xDA || marker == 0xD9) return;
      final end = at + 2 + (bytes[at + 2] << 8 | bytes[at + 3]);
      if (end > bytes.length || end < at + 4) return;
      yield (marker: marker, start: at, end: end);
      at = end;
    }
  }

  static int? _orientationIn(Uint8List bytes, ({int marker, int start, int end}) part) {
    const tiff = 10;
    if (part.end - part.start < tiff + 14) return null;
    final data = ByteData.sublistView(bytes, part.start, part.end);
    if (data.getUint32(4) != 0x45786966) return null;
    final endian = data.getUint16(tiff) == 0x4949 ? Endian.little : Endian.big;
    final entries = tiff + data.getUint32(tiff + 4, endian);
    if (entries + 2 > data.lengthInBytes) return null;
    final count = data.getUint16(entries, endian);
    for (var i = 0; i < count; i++) {
      final entry = entries + 2 + i * 12;
      if (entry + 12 > data.lengthInBytes) return null;
      if (data.getUint16(entry, endian) != 0x0112) continue;
      final value = data.getUint16(entry + 8, endian);
      return value >= 1 && value <= 8 ? value : null;
    }
    return null;
  }

  static List<int> _orientationPart(int orientation) => <int>[
    0xFF, 0xE1, 0x00, 0x22, //
    0x45, 0x78, 0x69, 0x66, 0x00, 0x00, // "Exif"
    0x4D, 0x4D, 0x00, 0x2A, 0x00, 0x00, 0x00, 0x08, // big endian, first list at 8
    0x00, 0x01, // one entry
    0x01, 0x12, 0x00, 0x03, 0x00, 0x00, 0x00, 0x01, 0x00, orientation, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, // no more lists
  ];
}
