import 'dart:math' as math;
import 'dart:ui' as ui;

import '../../domain/models/json.dart';
import 'ink_document.dart';
import 'ink_outline.dart';
import 'ink_stroke.dart';
import 'ink_style.dart';

/// Work on whole drawings done in short steps, so that a page full of writing
/// never holds up a frame.
abstract final class InkRaster {
  /// How long one step works before it lets frames through.
  static const Duration _step = Duration(milliseconds: 5);

  /// From how many letters of stored positions a drawing is read in steps:
  /// some twenty thousand points.
  static const int _heavy = 40000;

  /// Whether reading [drawing], an [InkDocument] as JSON, takes long enough to
  /// be seen.
  static bool isHeavy(JsonMap drawing) {
    final strokes = drawing['s'];
    if (strokes is! List) return false;
    var letters = 0;
    for (final stroke in strokes) {
      if (stroke is Map && stroke['d'] is String) letters += (stroke['d'] as String).length;
      if (letters > _heavy) return true;
    }
    return false;
  }

  /// Reads a drawing in steps. Throws a [ModelFormatException] as
  /// [InkDocument.fromJson] does.
  static Future<InkDocument> read(JsonMap drawing) async {
    final source = drawing['s'];
    // The page itself, checked as always.
    final page = InkDocument.fromJson(<String, Object?>{...drawing, 's': const <Object?>[]});
    if (source is! List) return page;
    final strokes = <InkStroke>[];
    final watch = Stopwatch()..start();
    for (var i = 0; i < source.length; i++) {
      strokes.add(InkStroke.fromJson(source[i], '\$.s[$i]'));
      if (watch.elapsed > _step) {
        await Future<void>.delayed(Duration.zero);
        watch.reset();
      }
    }
    return page.copyWith(strokes: strokes);
  }

  /// A picture of the strokes of [document] on nothing, [width] pixels wide and
  /// cut off below [maxHeight] pixels. The caller disposes it.
  static Future<ui.Image> picture(
    InkDocument document, {
    required int width,
    int maxHeight = 8192,
    InkTone tone = InkTone.dark,
  }) async {
    final scale = width / document.pageWidth;
    final height = math.max(1, math.min((document.pageHeight * scale).ceil(), maxHeight));
    final steps = <ui.Picture>[];
    ui.PictureRecorder? recorder;
    ui.Canvas? canvas;
    void finishStep() {
      final done = recorder?.endRecording();
      if (done != null) steps.add(done);
      recorder = null;
      canvas = null;
    }

    final watch = Stopwatch()..start();
    for (final stroke in document.strokes) {
      if (stroke.paintBounds.top * scale > height) continue;
      if (canvas == null) {
        recorder = ui.PictureRecorder();
        canvas = ui.Canvas(recorder!)..scale(scale);
      }
      canvas!.drawPath(
        stroke.buildOutline(),
        InkStyle.paintOf(stroke.brush, stroke.color, tone),
      );
      if (watch.elapsed > _step) {
        finishStep();
        await Future<void>.delayed(Duration.zero);
        watch.reset();
      }
    }
    finishStep();
    final whole = ui.PictureRecorder();
    final sheet = ui.Canvas(whole);
    steps.forEach(sheet.drawPicture);
    final picture = whole.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    for (final step in steps) {
      step.dispose();
    }
    return image;
  }

  /// A short name for the content of [drawing] as shown in [tone]: another
  /// drawing has, for all practical purposes, another name. It is read off the
  /// stored form, which takes a millisecond or two for a full page.
  static String stampOf(JsonMap drawing, InkTone tone) {
    var hash = 17 + tone.index;
    // Stays below 2^53, so that it is the same in a browser.
    void add(int value) => hash = (hash * 31 + (value & 0xFFFFFF)) & 0x3FFFFFFF;
    add((drawing['w'] as num? ?? 0).round());
    add((drawing['h'] as num? ?? 0).round());
    final strokes = drawing['s'];
    if (strokes is! List) return hash.toRadixString(36);
    for (final stroke in strokes) {
      if (stroke is! Map) continue;
      final color = stroke['c'], line = stroke['d'];
      if (color is int) add(color);
      add(((stroke['w'] as num? ?? 0) * 100).round());
      if (line is! String) continue;
      add(line.length);
      for (var i = 0; i < line.length; i++) {
        add(line.codeUnitAt(i));
      }
    }
    return '${strokes.length}-${hash.toRadixString(36)}';
  }
}
