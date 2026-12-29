import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../core/direction.dart';
import '../../../data/notes/note_image_store.dart';
import '../../../domain/models/json.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_document.dart';
import '../../../domain/notes/styled_text.dart';
import '../../../ui/ink/ink.dart';
import '../../../ui/ink/ink_outline.dart' show InkStrokeGeometry;
import '../logic/page_ink.dart';
import 'paper_look.dart';

/// The measures of the open note's sheet, in sheet units, for all who lay it
/// out.
abstract final class SheetMeasures {
  /// The space at both sides of the text.
  static const double margin = 20;

  /// The room of a bullet or number before the text, and that of a box.
  static const double markWidth = 28, boxWidth = 32;

  /// The space above and below a line on blank paper.
  static double gapOf(TextBlockStyle? style) => style == TextBlockStyle.heading ? 7 : 2.5;

  /// What a field keeps free for its caret at the end of a row.
  static const double caretRoom = 3;
}

/// Something that stands on a laid out sheet.
sealed class SheetPart {
  SheetPart(this.id, this.top);

  /// The id of the line or block.
  final String id;

  /// The top and the height, in sheet units.
  final double top;
  double get height;

  /// The lower edge.
  double get bottom => top + height;

  /// Where a page may end inside it, from the top of the sheet.
  Iterable<double> get breaks => const <double>[];

  void _paint(ui.Canvas canvas) {}

  void _dispose() {}
}

/// A stroke at its place on the sheet.
typedef SheetStroke = ({Path outline, double down, Paint paint, Rect bounds});

/// A whole note laid out as the editor shows it, down to the line breaks, to be
/// painted elsewhere: as one long picture or on pages.
class SheetLayout {
  SheetLayout._(this.note, this.look, this.parts, this.strokes);

  /// The note.
  final Note note;

  /// Its paper.
  final PaperLook look;

  /// What stands on it, from the top.
  final List<SheetPart> parts;

  /// All ink, bottom first: that of the drawings, then that over the page.
  final List<SheetStroke> strokes;

  /// The distance of the printed lines, or `null`.
  double? get step => PaperLook.stepOf(note.page.template);

  /// The space above and below the content.
  double get edge => step ?? 24;

  /// The height of the content.
  double get height => parts.isEmpty ? 0 : parts.last.bottom;

  /// Lays out [note]. [reading] is the direction of lines without letters.
  /// What begins below [most] units is left out. The work is done in steps that
  /// let frames through.
  static Future<SheetLayout> of(
    Note note, {
    required TextDirection reading,
    required NoteImageStore images,
    double most = double.infinity,
  }) async {
    final look = PaperLook.of(note.page), step = PaperLook.stepOf(note.page.template);
    var over = const PageInkForm();
    try {
      over = PageInkForm.fromJson(note.inkOver);
    } on ModelFormatException {
      // Made by a newer version: what can be read is still worth having.
    }
    final scaler = TextScaler.linear(over.strokes.isEmpty ? 1 : over.textScale);
    final parts = <SheetPart>[];
    final ink = <(InkStroke, double)>[];
    double top() => parts.isEmpty ? 0 : parts.last.bottom;
    void words(String id, StyledText text, TextStyle style, TextBlockStyle? kind, _Mark? mark) =>
        parts.add(_Words(id, top(), text, style, kind, mark, look, step, scaler, reading: reading));

    if (note.title.isNotEmpty || over.strokes.containsKey('title')) {
      words('title', StyledText(note.title), look.title, null, null);
    }
    for (final block in _withoutBlankEnd(note.document)) {
      if (top() > most) break;
      switch (block) {
        case TextBlock():
          words(block.id, block.text, look.text(block.style), block.style, switch (block.style) {
            TextBlockStyle.bullet => const _Mark('•'),
            TextBlockStyle.numbered => _Mark('${note.document.numberOf(block.id)}.'),
            _ => null,
          });
        case ChecklistBlock():
          final style = look.text(TextBlockStyle.paragraph);
          for (final item in block.items) {
            words(
              item.id,
              item.text,
              item.isDone ? style.copyWith(color: look.soft) : style,
              TextBlockStyle.paragraph,
              _Mark(null, isTicked: item.isDone),
            );
          }
        case InkBlock():
          if (block.isBlank) continue;
          try {
            final document = await InkRaster.read(block.drawing);
            final at = top();
            ink.addAll(document.strokes.map((stroke) => (stroke, at)));
            parts.add(
              _Drawing(
                block.id,
                at,
                PaperLook.sheetUnits * document.pageHeight / document.pageWidth,
                step,
              ),
            );
          } on ModelFormatException {
            continue;
          }
        case ImageBlock():
          parts.add(SheetPicture._(block, top(), step, await images.read(block.imageId)));
      }
    }
    final tops = <String, double>{for (final part in parts) part.id: part.top};
    for (final MapEntry(key: id, value: strokes) in over.strokes.entries) {
      // What stands on lines that were left out is left out too.
      if (tops[id] ?? (most.isFinite ? null : 0.0) case final double top) {
        ink.addAll(strokes.map((stroke) => (stroke, top)));
      }
    }
    return SheetLayout._(note, look, parts, await _outlined(ink, look.tone));
  }

  /// The blocks without the empty lines at the end, unless they are all there
  /// is.
  static List<NoteBlock> _withoutBlankEnd(NoteDocument document) {
    final blocks = <NoteBlock>[...document.blocks];
    while (blocks.isNotEmpty && blocks.last is TextBlock && blocks.last.isBlank) {
      blocks.removeLast();
    }
    return blocks;
  }

  static Future<List<SheetStroke>> _outlined(List<(InkStroke, double)> ink, InkTone tone) async {
    final strokes = <SheetStroke>[];
    final watch = Stopwatch()..start();
    for (final (stroke, down) in ink) {
      strokes.add((
        outline: stroke.buildOutline(),
        down: down,
        paint: InkStyle.paintOf(stroke.brush, stroke.color, tone),
        bounds: stroke.paintBounds.shift(Offset(0, down)),
      ));
      if (watch.elapsedMilliseconds > 5) {
        await Future<void>.delayed(Duration.zero);
        watch.reset();
      }
    }
    return strokes;
  }

  /// Paints what stands between [from] and [to] with the sheet's top left corner
  /// at the origin: the text, the pictures if [pictures] says so, and the ink.
  void paint(
    ui.Canvas canvas, {
    double from = 0,
    double to = double.infinity,
    bool Function(SheetPicture picture)? pictures,
  }) {
    void clipped(bool isWhole, void Function() paint) {
      if (isWhole) return paint();
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(-100, from, PaperLook.sheetUnits + 100, to));
      paint();
      canvas.restore();
    }

    for (final part in parts) {
      if (part.bottom <= from || part.top >= to) continue;
      if (part is SheetPicture && !(pictures?.call(part) ?? true)) continue;
      clipped(part.top >= from && part.bottom <= to, () => part._paint(canvas));
    }
    for (final stroke in strokes) {
      final middle = stroke.bounds.center.dy;
      final isHere = middle >= from && middle < to;
      if (!isHere && (stroke.bounds.bottom <= from || stroke.bounds.top >= to)) continue;
      // A stroke that hangs over the end of a page belongs to one page, unless
      // it is so long that both show their part.
      final isLong = stroke.bounds.height > (to - from) * _long;
      if (!isHere && !isLong) continue;
      clipped(!isLong, () {
        canvas
          ..save()
          ..translate(0, stroke.down)
          ..drawPath(stroke.outline, stroke.paint)
          ..restore();
      });
    }
  }

  /// From this part of a page on a stroke may be parted between two.
  static const double _long = 0.6;

  /// Where pages of [room] units end, from the top of the sheet: between lines,
  /// and not through a picture, a stroke, or between a heading and its text.
  List<double> pagesOf(double room) {
    final end = height;
    final step = this.step;
    final places = <double>{};
    for (final (i, part) in parts.indexed) {
      places.addAll(part.breaks);
      final leads = part is _Words && part.isHeading && i + 1 < parts.length;
      if (!leads) places.add(part.bottom);
    }
    final free = places.where(
      (y) => !strokes.any(
        (stroke) =>
            stroke.bounds.top + 1 < y &&
            stroke.bounds.bottom - 1 > y &&
            stroke.bounds.height <= room * _long,
      ),
    );
    final sorted = free.toList()..sort();
    final ends = <double>[];
    var from = 0.0;
    while (end - from > room + 0.01) {
      var next = sorted.lastWhere((y) => y > from + 1 && y <= from + room + 0.01, orElse: () => 0);
      if (next == 0) next = from + (step == null ? room : (room / step).floor() * step);
      ends.add(next);
      from = next;
    }
    return ends..add(end);
  }

  /// Lets go of what was made.
  void dispose() {
    for (final part in parts) {
      part._dispose();
    }
  }
}

double _wholeLines(double height, double? step) =>
    step == null ? height : ((height / step) - 0.02).ceil() * step;

class _Mark {
  const _Mark(this.text, {this.isTicked});

  final String? text;
  final bool? isTicked;
}

class _Words extends SheetPart {
  _Words(
    super.id,
    super.top,
    StyledText text,
    TextStyle natural,
    this.kind,
    this.mark,
    this.look,
    double? step,
    TextScaler scaler, {
    required TextDirection reading,
  }) : _direction = text.text.trim().isEmpty ? reading : directionOfText(text.text) {
    final style = PaperLook.onLines(natural, step);
    _gap = step == null ? SheetMeasures.gapOf(kind) : 0;
    _row = scaler.scale(style.fontSize!) * style.height!;
    _indent = switch (mark) {
      null => 0,
      _Mark(isTicked: null) => SheetMeasures.markWidth,
      _ => SheetMeasures.boxWidth,
    };
    _text = TextPainter(
      text: TextSpan(style: style, children: look.spansOf(text, style)),
      textDirection: _direction,
      textScaler: scaler,
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
    )..layout(minWidth: _width, maxWidth: _width);
    if (mark?.text case final sign?) {
      _sign = TextPainter(
        text: TextSpan(
          style: style.copyWith(color: look.soft),
          text: sign,
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
    }
    height = _wholeLines(_text.height + _gap * 2, step);
  }

  final TextBlockStyle? kind;
  final _Mark? mark;
  final PaperLook look;
  final TextDirection _direction;
  late final TextPainter _text;
  TextPainter? _sign;
  late final double _gap, _row, _indent;

  bool get isHeading => kind == null || kind == TextBlockStyle.heading;

  double get _width =>
      PaperLook.sheetUnits - SheetMeasures.margin * 2 - _indent - SheetMeasures.caretRoom;

  @override
  late final double height;

  @override
  Iterable<double> get breaks sync* {
    var y = top + _gap;
    for (final row in _text.computeLineMetrics()) {
      y += row.height;
      yield y;
    }
  }

  @override
  void _paint(ui.Canvas canvas) {
    final isRtl = _direction == TextDirection.rtl;
    const left = SheetMeasures.margin, right = PaperLook.sheetUnits - SheetMeasures.margin;
    final y = top + _gap;
    _text.paint(canvas, Offset(isRtl ? left : left + _indent, y));
    if (mark == null) return;
    // The middle of the 22 units of a sign, or the box at the edge.
    final reach = mark!.isTicked == null ? 11.0 : 10.0;
    final middle = Offset(isRtl ? right - reach : left + reach, y + _row / 2);
    if (_sign case final sign?) sign.paint(canvas, middle - sign.size.center(Offset.zero));
    if (mark!.isTicked case final isTicked?) _paintBox(canvas, middle, isTicked: isTicked);
  }

  void _paintBox(ui.Canvas canvas, Offset middle, {required bool isTicked}) {
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: middle, width: 17.4, height: 17.4),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      box,
      Paint()
        ..color = isTicked ? look.ink : look.soft
        ..style = isTicked ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    if (!isTicked) return;
    canvas.drawPath(
      Path()
        ..moveTo(middle.dx - 4.2, middle.dy + 0.2)
        ..lineTo(middle.dx - 1.2, middle.dy + 3.2)
        ..lineTo(middle.dx + 4.4, middle.dy - 3.2),
      Paint()
        ..color = look.paper
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.2,
    );
  }

  @override
  void _dispose() {
    _text.dispose();
    _sign?.dispose();
  }
}

/// The place of a drawing. Its strokes are with all others.
class _Drawing extends SheetPart {
  _Drawing(super.id, super.top, this.height, this._step);

  final double? _step;

  @override
  final double height;

  // Anywhere: strokes keep a page from ending in them.
  @override
  Iterable<double> get breaks {
    final step = _step ?? 8;
    return <double>[for (var y = step; y < height; y += step) top + y];
  }
}

/// A picture on the sheet.
class SheetPicture extends SheetPart {
  SheetPicture._(this.block, double top, double? step, this.bytes) : super(block.id, top) {
    final width = (PaperLook.sheetUnits - SheetMeasures.margin * 2) * block.share;
    area = Rect.fromLTWH(
      (PaperLook.sheetUnits - width) / 2,
      top + PageInk.pictureGap,
      width,
      width / block.aspectRatio,
    );
    height = _wholeLines(area.height + PageInk.pictureGap * 2, step);
  }

  /// Its block.
  final ImageBlock block;

  /// Its file, or `null` when it is not on this device.
  final Uint8List? bytes;

  /// Where it lies on the sheet.
  late final Rect area;

  /// The rounding of its corners.
  static const double radius = 10;

  ui.Image? _image;

  @override
  late final double height;

  /// Reads the file for painting, [width] pixels wide if it is given; without
  /// this the picture stays out.
  Future<void> decode({int? width}) async {
    final bytes = this.bytes;
    if (bytes == null || _image != null) return;
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
      _image = (await codec.getNextFrame()).image;
      codec.dispose();
    } on Object {
      // A damaged file leaves its place empty.
      return;
    }
  }

  @override
  void _paint(ui.Canvas canvas) {
    final image = _image;
    if (image == null) return;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(area, const Radius.circular(radius)))
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        area,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  @override
  void _dispose() {
    _image?.dispose();
    _image = null;
  }
}
