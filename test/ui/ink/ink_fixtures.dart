// Short builders for ink tests.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:disciline/ui/ink/ink.dart';

/// A white pen stroke through [points].
InkStroke strokeOf(
  List<InkPoint> points, {
  InkBrush brush = InkBrush.pen,
  int color = 0xFFFFFFFF,
  double width = 2.6,
}) => InkStroke(brush: brush, color: color, width: width, points: points);

/// A straight stroke.
InkStroke line(
  double x1,
  double y1,
  double x2,
  double y2, {
  InkBrush brush = InkBrush.pen,
  int color = 0xFFFFFFFF,
  double width = 2.6,
}) => strokeOf(
  <InkPoint>[InkPoint(x1, y1), InkPoint(x2, y2)],
  brush: brush,
  color: color,
  width: width,
);

/// The pixels of a drawing, for checks on what was painted.
class Pixels {
  Pixels._(this._bytes, this.width);

  /// Paints with [paint] into an image of the given size and reads it.
  static Future<Pixels> of(int width, int height, void Function(ui.Canvas) paint) async {
    final recorder = ui.PictureRecorder();
    paint(ui.Canvas(recorder));
    final image = await recorder.endRecording().toImage(width, height);
    return fromImage(image);
  }

  /// Reads [image] and disposes it.
  static Future<Pixels> fromImage(ui.Image image) async {
    final data = await image.toByteData();
    final width = image.width;
    image.dispose();
    return Pixels._(data!.buffer.asUint8List(), width);
  }

  final Uint8List _bytes;

  /// The image's width.
  final int width;

  /// The colour at ([x], [y]) as red, green, blue and alpha, 0 to 255.
  (int, int, int, int) at(int x, int y) {
    final i = (y * width + x) * 4;
    return (_bytes[i], _bytes[i + 1], _bytes[i + 2], _bytes[i + 3]);
  }

  /// The alpha at ([x], [y]).
  int alpha(int x, int y) => at(x, y).$4;

  /// The greatest difference of any channel of any pixel from [other].
  int differenceFrom(Pixels other) {
    var most = 0;
    for (var i = 0; i < _bytes.length; i++) {
      final difference = (_bytes[i] - other._bytes[i]).abs();
      if (difference > most) most = difference;
    }
    return most;
  }
}
