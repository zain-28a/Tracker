import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/models/json.dart';
import 'ink_codec.dart';

/// What a stroke was drawn with.
enum InkBrush {
  /// An opaque line whose width follows pressure and tilt.
  pen,

  /// A wide, even, translucent line that leaves the ink under it readable.
  highlighter,
}

/// One point of a stroke, in page units.
class InkPoint {
  /// Creates a point.
  const InkPoint(this.x, this.y, {this.pressure = 0.5, this.tilt = 0});

  /// Distance from the page's left edge.
  final double x;

  /// Distance from the page's top edge.
  final double y;

  /// How hard the pen pressed, 0 to 1. A medium hand is 0.5.
  final double pressure;

  /// How far the pen leaned, from 0 (upright) to 1 (flat on the page).
  final double tilt;

  /// The point at [t] (0 to 1) on the way to [other].
  InkPoint lerp(InkPoint other, double t) => InkPoint(
    x + (other.x - x) * t,
    y + (other.y - y) * t,
    pressure: pressure + (other.pressure - pressure) * t,
    tilt: tilt + (other.tilt - tilt) * t,
  );

  @override
  bool operator ==(Object other) =>
      other is InkPoint &&
      other.x == x &&
      other.y == y &&
      other.pressure == pressure &&
      other.tilt == tilt;

  @override
  int get hashCode => Object.hash(x, y, pressure, tilt);

  @override
  String toString() => 'InkPoint($x, $y, pressure: $pressure, tilt: $tilt)';
}

/// A finished stroke: an immutable value.
///
/// Points are kept as whole numbers of a small [quantum], so what is in
/// memory is exactly what is stored and a round trip changes nothing. The
/// line's width at each point depends on that point alone, so cutting a
/// stroke never changes the look of what remains.
class InkStroke {
  InkStroke._({
    required this.brush,
    required this.color,
    required this.width,
    required this._positions,
    required this._pressures,
    required this._tilts,
  }) {
    final positions = _positions;
    var left = positions[0], right = left, top = positions[1], bottom = top;
    for (var i = 2; i < positions.length; i += 2) {
      left = math.min(left, positions[i]);
      right = math.max(right, positions[i]);
      top = math.min(top, positions[i + 1]);
      bottom = math.max(bottom, positions[i + 1]);
    }
    this.left = left * quantum;
    this.right = right * quantum;
    this.top = top * quantum;
    this.bottom = bottom * quantum;
  }

  /// Creates a stroke through [points], of which there must be at least one.
  /// Positions are rounded to [quantum].
  factory InkStroke({
    required InkBrush brush,
    required int color,
    required double width,
    required List<InkPoint> points,
  }) {
    if (points.isEmpty) throw ArgumentError.value(points, 'points', 'must not be empty');
    if (!(width > 0 && width.isFinite)) throw ArgumentError.value(width, 'width');
    final positions = Int32List(points.length * 2);
    final pressures = Uint8List(points.length);
    final tilts = Uint8List(points.length);
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      positions[i * 2] = _toQuanta(point.x);
      positions[i * 2 + 1] = _toQuanta(point.y);
      pressures[i] = (point.pressure.clamp(0.0, 1.0) * _pressureMax).round();
      tilts[i] = (point.tilt.clamp(0.0, 1.0) * _tiltMax).round();
    }
    return InkStroke._(
      brush: brush,
      color: color,
      width: width,
      positions: positions,
      pressures: pressures,
      tilts: tilts,
    );
  }

  /// Reads a stroke written by [toJson]. Throws [ModelFormatException].
  factory InkStroke.fromJson(Object? json, [String path = r'$']) {
    final reader = JsonReader.of(json, path);
    final width = reader.number('w');
    if (width <= 0) throw ModelFormatException('$path.w', 'must be above zero');
    final positions = _decode('$path.d', () => InkCodec.decodeCurve(reader.string('d')));
    if (positions.isEmpty) throw ModelFormatException('$path.d', 'has no points');
    final count = positions.length ~/ 2;
    Uint8List levels(String key, int max, int fallback) {
      final text = reader.optString(key);
      if (text == null) return Uint8List(count)..fillRange(0, count, fallback);
      return _decode('$path.$key', () => InkCodec.decodeLevels(text, count: count, max: max));
    }

    final stroke = InkStroke._(
      brush: switch (reader.string('t')) {
        'p' => InkBrush.pen,
        'h' => InkBrush.highlighter,
        _ => throw ModelFormatException('$path.t', 'is not a known brush'),
      },
      color: reader.integer('c'),
      width: width,
      positions: positions,
      pressures: levels('p', _pressureMax, _pressureDefault),
      tilts: levels('i', _tiltMax, 0),
    );
    if (json is JsonMap) stroke._json = json;
    return stroke;
  }

  /// The resolution of a position, in page units.
  static const double quantum = 1 / 20;

  static const int _pressureMax = 126;
  static const int _pressureDefault = 63;
  static const int _tiltMax = 15;

  /// What the stroke was drawn with.
  final InkBrush brush;

  /// The colour as 0xAARRGGBB. A highlighter's own translucency is applied
  /// when it is painted and is not part of this value.
  final int color;

  /// The nominal width in page units: that of a pen at medium pressure.
  final double width;

  final Int32List _positions;
  final Uint8List _pressures;
  final Uint8List _tilts;

  /// Bounds of the centre line, without the line's width.
  late final double left, top, right, bottom;

  /// How many points the stroke has, at least one.
  int get length => _pressures.length;

  /// The point at [index].
  InkPoint pointAt(int index) => InkPoint(
    _positions[index * 2] * quantum,
    _positions[index * 2 + 1] * quantum,
    pressure: _pressures[index] / _pressureMax,
    tilt: _tilts[index] / _tiltMax,
  );

  /// All points, in drawing order.
  Iterable<InkPoint> get points => Iterable<InkPoint>.generate(length, pointAt);

  /// A stroke of the same look through other [points].
  InkStroke withPoints(List<InkPoint> points) =>
      InkStroke(brush: brush, color: color, width: width, points: points);

  /// The compact JSON form: `t` brush, `c` colour, `w` width, `d` positions,
  /// and `p` (pressure) and `i` (inclination) only where they carry anything.
  ///
  /// It is made once: a page full of writing is saved after every few strokes.
  JsonMap toJson() => _json ??= _encode();

  JsonMap? _json;

  JsonMap _encode() => <String, Object?>{
    't': switch (brush) {
      InkBrush.pen => 'p',
      InkBrush.highlighter => 'h',
    },
    'c': color,
    'w': width,
    'd': InkCodec.encodeCurve(_positions),
    if (_pressures.any((level) => level != _pressureDefault))
      'p': InkCodec.encodeLevels(_pressures),
    if (_tilts.any((level) => level != 0)) 'i': InkCodec.encodeLevels(_tilts),
  };

  static int _toQuanta(double value) {
    if (!value.isFinite) throw ArgumentError.value(value, 'position', 'must be finite');
    return (value / quantum).round().clamp(-InkCodec.maxMagnitude, InkCodec.maxMagnitude);
  }

  static T _decode<T>(String path, T Function() read) {
    try {
      return read();
    } on ModelFormatException {
      rethrow;
    } on FormatException catch (error) {
      throw ModelFormatException(path, error.message);
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InkStroke &&
          other.brush == brush &&
          other.color == color &&
          other.width == width &&
          sameItems(other._positions, _positions) &&
          sameItems(other._pressures, _pressures) &&
          sameItems(other._tilts, _tilts);

  @override
  int get hashCode => Object.hash(brush, color, width, length, left, top, right, bottom);
}
