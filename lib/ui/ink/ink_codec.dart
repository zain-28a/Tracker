import 'dart:typed_data';

/// Packs whole numbers into short JSON-safe text.
///
/// Each number is zigzag encoded and cut into groups of five bits, one
/// base64 character per group, so numbers from -15 to 15 take a single
/// character. Ink is stored through [encodeCurve] and [encodeLevels], which
/// turn slowly changing series into runs of such small numbers.
abstract final class InkCodec {
  static const String _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

  /// The largest magnitude a value may have. Second differences of values in
  /// this range stay inside 32 bits, which the web build needs.
  static const int maxMagnitude = 1 << 26;

  static final Uint8List _values = () {
    final table = Uint8List(128)..fillRange(0, 128, 255);
    for (var i = 0; i < _alphabet.length; i++) {
      table[_alphabet.codeUnitAt(i)] = i;
    }
    return table;
  }();

  /// Encodes interleaved coordinates (`x0, y0, x1, y1, ...`).
  ///
  /// A hand moves steadily, so each point is stored as its distance from
  /// where the previous step would have led (a second difference).
  static String encodeCurve(Int32List interleaved) {
    assert(interleaved.length.isEven);
    final out = StringBuffer();
    for (var i = 0; i < interleaved.length; i++) {
      _write(out, interleaved[i] - _predict(interleaved, i));
    }
    return out.toString();
  }

  /// The inverse of [encodeCurve]. Throws [FormatException] on bad text.
  static Int32List decodeCurve(String text) {
    final values = _readAll(text);
    if (values.length.isOdd) throw const FormatException('a point has no second coordinate');
    for (var i = 0; i < values.length; i++) {
      final value = values[i] + _predict(values, i);
      if (value.abs() > maxMagnitude) throw const FormatException('a coordinate is out of range');
      values[i] = value;
    }
    return values;
  }

  /// Encodes a series of levels (pressure, tilt) as differences.
  static String encodeLevels(Uint8List levels) {
    final out = StringBuffer();
    var last = 0;
    for (final level in levels) {
      _write(out, level - last);
      last = level;
    }
    return out.toString();
  }

  /// The inverse of [encodeLevels]: [count] levels from 0 to [max]. Throws
  /// [FormatException] on bad text.
  static Uint8List decodeLevels(String text, {required int count, required int max}) {
    final values = _readAll(text);
    if (values.length != count) throw FormatException('expected $count levels');
    final levels = Uint8List(count);
    var last = 0;
    for (var i = 0; i < count; i++) {
      last += values[i];
      if (last < 0 || last > max) throw const FormatException('a level is out of range');
      levels[i] = last;
    }
    return levels;
  }

  static int _predict(Int32List values, int i) {
    if (i < 2) return 0;
    if (i < 4) return values[i - 2];
    return 2 * values[i - 2] - values[i - 4];
  }

  static void _write(StringBuffer out, int value) {
    var rest = value < 0 ? -value * 2 + 1 : value * 2;
    do {
      final group = rest & 31;
      rest >>= 5;
      out.writeCharCode(_alphabet.codeUnitAt(rest > 0 ? group | 32 : group));
    } while (rest > 0);
  }

  static Int32List _readAll(String text) {
    final values = Int32List(text.length);
    var count = 0;
    var value = 0;
    var place = 1;
    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      final digit = code < 128 ? _values[code] : 255;
      if (digit == 255) throw FormatException('unexpected character', text, i);
      // Multiplication, not a shift: a corrupt long group must not wrap.
      value += (digit & 31) * place;
      if (value > 1 << 31) throw FormatException('a number is too large', text, i);
      if (digit & 32 != 0) {
        place *= 32;
        continue;
      }
      values[count++] = value.isOdd ? -(value ~/ 2) : value ~/ 2;
      value = 0;
      place = 1;
    }
    if (place != 1) throw const FormatException('the text ends inside a number');
    return Int32List.sublistView(values, 0, count);
  }
}
