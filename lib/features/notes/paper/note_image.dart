import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../data/notes/note_image_store.dart';
import '../../../domain/notes/note.dart';
import 'paper_look.dart';
import 'sheet_layout.dart';
import 'sheet_paint.dart';

/// Draws a whole note as one long picture, to share it outside the app.
abstract final class NoteImage {
  /// The width of the picture in pixels.
  static const int width = 1200;

  /// The greatest height, which every graphics chip can still draw.
  static const int _maxHeight = 16000;

  /// The picture of [note] as a PNG file. What does not fit in the greatest
  /// height is cut off below. [reading] is the direction of lines without
  /// letters.
  static Future<Uint8List> png(
    Note note, {
    required TextDirection reading,
    required NoteImageStore images,
  }) async {
    final layout = await SheetLayout.of(note, reading: reading, images: images);
    for (final picture in layout.parts.whereType<SheetPicture>()) {
      await picture.decode();
    }
    const scale = width / PaperLook.sheetUnits;
    final pixels = math.min(((layout.height + layout.edge * 2) * scale).ceil(), _maxHeight);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(scale);
    SheetPainter(note.page).paint(canvas, Size(PaperLook.sheetUnits, pixels / scale));
    canvas.translate(0, layout.edge);
    layout.paint(canvas);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, pixels);
    picture.dispose();
    layout.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}
