import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../core/direction.dart';
import '../../../domain/models/json.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/styled_text.dart';
import '../../../ui/ink/ink.dart';
import 'paper_look.dart';
import 'sheet_paint.dart';

/// Draws a whole note as one long picture, to share it outside the app.
abstract final class NoteImage {
  /// The width of the picture in pixels.
  static const int width = 1200;

  /// The greatest height, which every graphics chip can still draw.
  static const int _maxHeight = 16000;

  static const double _units = PaperLook.sheetUnits;
  static const double _margin = 24;

  /// The picture of [note] as a PNG file. What does not fit in the greatest
  /// height is cut off below. [reading] is the direction of lines without
  /// letters.
  static Future<Uint8List> png(Note note, {required TextDirection reading}) async {
    final look = PaperLook.of(note.page);
    final step = PaperLook.stepOf(note.page.template);
    final parts = <_Part>[
      if (note.title.isNotEmpty)
        _Words(StyledText(note.title), look.title, look, step: step, reading: reading),
    ];
    for (final block in note.document.blocks) {
      switch (block) {
        case TextBlock():
          parts.add(
            _Words(
              block.text,
              look.text(block.style),
              look,
              step: step,
              reading: reading,
              mark: switch (block.style) {
                TextBlockStyle.bullet => '•',
                TextBlockStyle.numbered => '${note.document.numberOf(block.id)}.',
                _ => null,
              },
            ),
          );
        case ChecklistBlock():
          for (final item in block.items) {
            final style = look.text(TextBlockStyle.paragraph);
            parts.add(
              _Words(
                item.text,
                item.isDone ? style.copyWith(color: look.soft) : style,
                look,
                step: step,
                reading: reading,
                ticked: item.isDone,
              ),
            );
          }
        case InkBlock() when !block.isBlank:
          try {
            final document = await InkRaster.read(block.drawing);
            parts.add(
              _Drawing(
                document,
                await InkRaster.picture(
                  document,
                  width: width,
                  maxHeight: _maxHeight,
                  tone: look.tone,
                ),
              ),
            );
          } on ModelFormatException {
            continue;
          }
        case InkBlock() || ImageBlock():
          continue;
      }
    }
    const scale = width / _units;
    final top = step ?? _margin;
    final height = parts.fold(top, (sum, part) => sum + part.height) + (step ?? _margin);
    final pixels = math.min((height * scale).ceil(), _maxHeight);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(scale);
    SheetPainter(note.page).paint(canvas, Size(_units, pixels / scale));
    var y = top;
    for (final part in parts) {
      part
        ..paint(canvas, y)
        ..dispose();
      y += part.height;
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, pixels);
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}

sealed class _Part {
  double get height;
  void paint(ui.Canvas canvas, double y);
  void dispose();
}

class _Words extends _Part {
  _Words(
    StyledText text,
    TextStyle natural,
    this.look, {
    required this.step,
    required TextDirection reading,
    this.ticked,
    String? mark,
  }) : _direction = text.text.trim().isEmpty ? reading : directionOfText(text.text) {
    final style = PaperLook.onLines(natural, step);
    _lineHeight = style.fontSize! * style.height!;
    final indent = mark != null || ticked != null ? 26.0 : 0.0;
    _text = TextPainter(
      text: TextSpan(style: style, children: look.spansOf(text, style)),
      textDirection: _direction,
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
    )..layout(maxWidth: PaperLook.sheetUnits - NoteImage._margin * 2 - indent);
    if (mark != null) {
      _mark = TextPainter(
        text: TextSpan(
          style: style.copyWith(color: look.soft),
          text: mark,
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    }
    final gap = step == null ? 5.0 : 0.0;
    height = step == null ? _text.height + gap : ((_text.height / step!) - 0.02).ceil() * step!;
  }

  final PaperLook look;
  final double? step;
  final bool? ticked;
  final TextDirection _direction;
  late final TextPainter _text;
  TextPainter? _mark;
  late final double _lineHeight;

  @override
  late final double height;

  @override
  void paint(ui.Canvas canvas, double y) {
    final rtl = _direction == TextDirection.rtl;
    const left = NoteImage._margin, right = PaperLook.sheetUnits - NoteImage._margin;
    final indent = _mark != null || ticked != null ? 26.0 : 0.0;
    _text.paint(canvas, Offset(rtl ? right - indent - _text.width : left + indent, y));
    final middle = Offset(rtl ? right - 9 : left + 9, y + _lineHeight / 2);
    if (_mark case final mark?) mark.paint(canvas, middle - mark.size.center(Offset.zero));
    if (ticked case final ticked?) {
      final box = RRect.fromRectAndRadius(
        Rect.fromCenter(center: middle, width: 15, height: 15),
        const Radius.circular(4.5),
      );
      canvas.drawRRect(
        box,
        Paint()
          ..color = ticked ? look.ink : look.soft
          ..style = ticked ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      if (ticked) {
        canvas.drawPath(
          Path()
            ..moveTo(middle.dx - 3.6, middle.dy + 0.2)
            ..lineTo(middle.dx - 1, middle.dy + 2.8)
            ..lineTo(middle.dx + 3.8, middle.dy - 2.8),
          Paint()
            ..color = look.paper
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 1.9,
        );
      }
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _mark?.dispose();
  }
}

class _Drawing extends _Part {
  _Drawing(InkDocument document, this.image)
    : height = PaperLook.sheetUnits * document.pageHeight / document.pageWidth;

  final ui.Image image;

  @override
  final double height;

  @override
  void paint(ui.Canvas canvas, double y) => canvas.drawImageRect(
    image,
    Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    Rect.fromLTWH(0, y, PaperLook.sheetUnits, PaperLook.sheetUnits * image.height / image.width),
    Paint()..filterQuality = FilterQuality.medium,
  );

  @override
  void dispose() => image.dispose();
}
