import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/direction.dart';
import '../../../domain/notes/note.dart';
import 'paper_look.dart';
import 'sheet_layout.dart';

/// The top of a note that has ink over its text, made small. Its lines have to
/// break as they do under the ink, so it is laid out as the open note is.
class SheetPreview extends StatefulWidget {
  /// Shows [note].
  const SheetPreview({super.key, required this.note});

  /// The note.
  final Note note;

  /// How much of the sheet is laid out, in its units: more than any tile shows.
  static const double _most = 900;

  /// The width its pictures are read at.
  static const int _pictureWidth = 400;

  // One layout for each state of a note, for as long as someone has the note.
  static final Expando<Future<SheetLayout>> _layouts = Expando<Future<SheetLayout>>();

  @override
  State<SheetPreview> createState() => _SheetPreviewState();
}

class _SheetPreviewState extends State<SheetPreview> {
  SheetLayout? _layout;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(SheetPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.note, widget.note)) unawaited(_load());
  }

  Future<void> _load() async {
    // Under an open page and in a tab out of sight it waits: the note being
    // written is saved every moment. It is called again once in sight.
    if (!TickerMode.valuesOf(context).enabled) return;
    final note = widget.note;
    final images = AppScope.of(context).noteImages, reading = readingDirectionOf(context);
    final layout = await (SheetPreview._layouts[note] ??= () async {
      final layout = await SheetLayout.of(
        note,
        reading: reading,
        images: images,
        most: SheetPreview._most,
      );
      for (final picture in layout.parts.whereType<SheetPicture>()) {
        await picture.decode(width: SheetPreview._pictureWidth);
      }
      return layout;
    }());
    // An earlier state stays up until this one is ready.
    if (mounted && identical(note, widget.note)) setState(() => _layout = layout);
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SheetPreviewPainter(_layout), size: Size.infinite);
}

class _SheetPreviewPainter extends CustomPainter {
  const _SheetPreviewPainter(this.layout);

  final SheetLayout? layout;

  @override
  void paint(Canvas canvas, Size size) {
    final layout = this.layout;
    if (layout == null) return;
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(size.width / PaperLook.sheetUnits)
      ..translate(0, layout.edge);
    layout.paint(canvas);
  }

  @override
  bool shouldRepaint(_SheetPreviewPainter oldDelegate) => oldDelegate.layout != layout;
}
