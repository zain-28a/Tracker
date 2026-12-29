import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../data/notes/jpeg.dart';
import '../../../data/notes/note_image_store.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_page.dart';
import '../paper/paper_look.dart';
import '../paper/sheet_layout.dart';
import 'deflate.dart';
import 'pdf_file.dart';

/// Writes a note as a PDF file of A4 pages on its own paper.
///
/// The text and the ink are put on the page as a fine picture made by the text
/// engine of the app itself. That is what makes Arabic come out as it is on
/// screen, with its joined letters, marks and mixed lines; the price is that the
/// text cannot be searched or copied in the file. The paper and its print are
/// drawn by the reader of the file, and photos go in as they are kept.
abstract final class NotePdf {
  static const double _width = 595.276, _height = 841.89;

  /// Points a sheet unit takes.
  static const double _unit = _width / PaperLook.sheetUnits;

  /// Pixels a sheet unit takes: some 240 to the inch.
  static const double _pixels = 5;

  /// The file of [note], called [title]. [reading] is the direction of lines
  /// without letters.
  static Future<Uint8List> build(
    Note note, {
    required String title,
    required TextDirection reading,
    required NoteImageStore images,
  }) async {
    final layout = await SheetLayout.of(note, reading: reading, images: images);
    final file = PdfFile(title: title);
    const page = _height / _unit;
    final photos = <String, _Photo>{};
    for (final picture in layout.parts.whereType<SheetPicture>()) {
      final photo = _Photo.of(picture, file);
      photo == null ? await picture.decode() : photos[picture.id] = photo;
    }
    var from = 0.0;
    final room = page - layout.edge * 2;
    for (final to in layout.pagesOf(room)) {
      final content = StringBuffer(_paper(note.page, layout.look, page));
      final used = <String, int>{};
      for (final part in layout.parts.whereType<SheetPicture>()) {
        final photo = photos[part.id];
        if (photo == null || part.area.bottom <= from || part.area.top >= to) continue;
        final name = 'P${used.length}';
        used[name] = photo.object;
        content.write(
          photo.draw(name, part.area.shift(Offset(0, layout.edge - from)), page, _unit),
        );
      }
      final ink = await _picture(layout, from, to, page, (part) => !photos.containsKey(part.id));
      if (ink != null) {
        final (:pixels, :area) = ink;
        used['T'] = await _addPicture(file, pixels);
        content.write(_place('T', area, page));
      }
      file.addPage(
        width: _width,
        height: _height,
        content: await deflate(ascii.encode(content.toString())),
        isPacked: true,
        images: used,
      );
      from = to;
    }
    layout.dispose();
    return file.finish();
  }

  static String _n(double value) => PdfFile.number(value);

  static String _color(Color color) => '${_n(color.r)} ${_n(color.g)} ${_n(color.b)}';

  /// The operators that draw the paper and what is printed on it.
  static String _paper(NotePage look, PaperLook colors, double page) {
    final out = StringBuffer('${_color(colors.paper)} rg 0 0 ${_n(_width)} ${_n(_height)} re f\n');
    final step = PaperLook.stepOf(look.template);
    if (step == null) return out.toString();
    final isDotted = look.template == NoteTemplate.dotted;
    final print = isDotted
        ? colors.print.withValues(alpha: math.min(1, colors.print.a * 2.4))
        : colors.print;
    out.write('${_color(Color.alphaBlend(print, colors.paper))} RG\n');
    String y(double units) => _n(_height - units * _unit);
    String x(double units) => _n(units * _unit);
    if (isDotted) {
      out.write('1 J ${_n(1.7 * _unit)} w\n');
      for (var row = step; row < page - 0.5; row += step) {
        for (var column = step; column < PaperLook.sheetUnits - 0.5; column += step) {
          out.write('${x(column)} ${y(row)} m ${x(column)} ${y(row)} l S\n');
        }
      }
      return (out..write('0 J\n')).toString();
    }
    out.write('${_n((look.template == NoteTemplate.ruled ? 1 : 0.8) * _unit)} w\n');
    for (var row = step; row < page - 0.5; row += step) {
      out.write('0 ${y(row)} m ${_n(_width)} ${y(row)} l\n');
    }
    if (look.template == NoteTemplate.grid) {
      for (var column = step; column < PaperLook.sheetUnits - 0.5; column += step) {
        out.write('${x(column)} 0 m ${x(column)} ${_n(_height)} l\n');
      }
    }
    return (out..write('S\n')).toString();
  }

  /// The text and ink from [from] to [to] on nothing, cut to where there is
  /// some; `null` when there is none.
  static Future<({_Pixels pixels, Rect area})?> _picture(
    SheetLayout layout,
    double from,
    double to,
    double page,
    bool Function(SheetPicture picture) pictures,
  ) async {
    const width = PaperLook.sheetUnits * _pixels;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..scale(_pixels)
      ..translate(0, layout.edge - from);
    layout.paint(canvas, from: from, to: to, pictures: pictures);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.round(), (page * _pixels).ceil());
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final pixels = _Pixels.cut(data!.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    if (pixels == null) return null;
    return (
      pixels: pixels,
      area: Rect.fromLTWH(0, pixels.top / _pixels, PaperLook.sheetUnits, pixels.height / _pixels),
    );
  }

  static Future<int> _addPicture(PdfFile file, _Pixels pixels) async {
    final size = '/Width ${pixels.width} /Height ${pixels.height} /BitsPerComponent 8';
    const head = '/Type /XObject /Subtype /Image /Filter /FlateDecode';
    final mask = file.addStream('$head $size /ColorSpace /DeviceGray', await deflate(pixels.alpha));
    return file.addStream(
      '$head $size /ColorSpace /DeviceRGB /SMask $mask 0 R',
      await deflate(pixels.color),
    );
  }

  static String _place(String name, Rect area, double page) =>
      'q ${_n(area.width * _unit)} 0 0 ${_n(area.height * _unit)} ${_n(area.left * _unit)} '
      '${_n(_height - area.bottom * _unit)} cm /$name Do Q\n';
}

/// The pixels of a picture taken apart, as PDF wants them: colours and how much
/// they cover.
class _Pixels {
  _Pixels._(this.width, this.height, this.top, this.color, this.alpha);

  final int width, height;

  /// The rows left out above.
  final int top;

  final Uint8List color, alpha;

  static _Pixels? cut(Uint8List rgba, int width, int height) {
    bool isEmpty(int row) {
      for (var i = row * width * 4 + 3, end = i + width * 4; i < end; i += 4) {
        if (rgba[i] != 0) return false;
      }
      return true;
    }

    var top = 0, bottom = height;
    while (top < bottom && isEmpty(top)) {
      top++;
    }
    if (top == bottom) return null;
    while (isEmpty(bottom - 1)) {
      bottom--;
    }
    final count = width * (bottom - top);
    final color = Uint8List(count * 3), alpha = Uint8List(count);
    var from = top * width * 4;
    // Where nothing covers, the last colour goes on: it packs best, and no other
    // shines through at soft edges.
    var r = 0, g = 0, b = 0;
    for (var i = 0, to = 0; i < count; i++, from += 4) {
      final a = alpha[i] = rgba[from + 3];
      if (a != 0) {
        r = rgba[from];
        g = rgba[from + 1];
        b = rgba[from + 2];
      }
      color[to++] = r;
      color[to++] = g;
      color[to++] = b;
    }
    return _Pixels._(width, bottom - top, top, color, alpha);
  }
}

/// A JPEG file put into the PDF as it is.
class _Photo {
  _Photo._(this.object, this.orientation);

  /// The number of its object.
  final int object;

  /// How it has to be turned; see [JpegInfo.orientation].
  final int orientation;

  /// Adds the file of [picture], or returns `null` when it has to be painted.
  static _Photo? of(SheetPicture picture, PdfFile file) {
    final bytes = picture.bytes;
    final info = bytes == null ? null : JpegInfo.read(bytes);
    if (info == null || info.components != 1 && info.components != 3) return null;
    return _Photo._(
      file.addStream(
        '/Type /XObject /Subtype /Image /Filter /DCTDecode /Width ${info.width} '
        '/Height ${info.height} /BitsPerComponent 8 '
        '/ColorSpace /Device${info.components == 1 ? 'Gray' : 'RGB'}',
        bytes!,
      ),
      info.orientation,
    );
  }

  /// The operators that draw it as [name] over [area] of a page of [page]
  /// units, upright and with round corners.
  String draw(String name, Rect area, double page, double unit) {
    String n(double value) => PdfFile.number(value);
    final x = area.left * unit, y = (page - area.bottom) * unit;
    final w = area.width * unit, h = area.height * unit;
    final turned = switch (orientation) {
      2 => <double>[-w, 0, 0, h, x + w, y],
      3 => <double>[-w, 0, 0, -h, x + w, y + h],
      4 => <double>[w, 0, 0, -h, x, y + h],
      5 => <double>[0, -h, -w, 0, x + w, y + h],
      6 => <double>[0, -h, w, 0, x, y + h],
      7 => <double>[0, h, w, 0, x, y],
      8 => <double>[0, h, -w, 0, x + w, y],
      _ => <double>[w, 0, 0, h, x, y],
    };
    final r = math.min(SheetPicture.radius * unit, math.min(w, h) / 2);
    // How far the handles of a curve reach to make a quarter of a circle.
    final k = r * 0.4477;
    final right = x + w, top = y + h;
    final path = <String>[
      '${n(x + r)} ${n(y)} m ${n(right - r)} ${n(y)} l',
      '${n(right - k)} ${n(y)} ${n(right)} ${n(y + k)} ${n(right)} ${n(y + r)} c',
      '${n(right)} ${n(top - r)} l',
      '${n(right)} ${n(top - k)} ${n(right - k)} ${n(top)} ${n(right - r)} ${n(top)} c',
      '${n(x + r)} ${n(top)} l',
      '${n(x + k)} ${n(top)} ${n(x)} ${n(top - k)} ${n(x)} ${n(top - r)} c',
      '${n(x)} ${n(y + r)} l',
      '${n(x)} ${n(y + k)} ${n(x + k)} ${n(y)} ${n(x + r)} ${n(y)} c h W n',
    ];
    return 'q ${path.join(' ')} ${turned.map(n).join(' ')} cm /$name Do Q\n';
  }
}
