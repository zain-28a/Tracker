import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../domain/notes/note_page.dart';
import 'paper_look.dart';

/// Paints the sheet a note is written on, with what is printed on it.
///
/// The print is laid out from the top of the sheet in units of its width, as
/// drawings are, so that ink and lines keep to each other at any size.
class SheetPainter extends CustomPainter {
  /// Creates the painter. [top] says where the sheet's top is, for one that
  /// scrolls. [isLying] is for a sheet among others in a list, where black
  /// paper needs a trace of light to stand out from the black behind it.
  SheetPainter(this.page, {this.top, this.isLying = false}) : super(repaint: top);

  /// Whether it lies on the black of a list.
  final bool isLying;

  /// The look of the paper.
  final NotePage page;

  /// How far the top of the print is below that of the canvas.
  final ValueListenable<double>? top;

  @override
  void paint(Canvas canvas, Size size) {
    final look = PaperLook.of(page);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = isLying && !page.isLight ? const Color(0xFF0E0E10) : look.paper,
    );
    final units = PaperLook.stepOf(page.template);
    if (units == null || size.isEmpty) return;
    final step = units * size.width / PaperLook.sheetUnits;
    if (step < 3) return;
    final origin = top?.value ?? 0;
    final rows = <double>[
      for (var i = math.max(1, (-origin / step).ceil()); origin + i * step < size.height; i++)
        origin + i * step,
    ];
    if (page.template == NoteTemplate.ruled) {
      final line = Paint()..color = look.print;
      for (final y in rows) {
        canvas.drawRect(Rect.fromLTWH(0, y - 0.5, size.width, step < 14 ? 0.6 : 1), line);
      }
      return;
    }
    final columns = <double>[for (var x = step; x < size.width - 0.5; x += step) x];
    if (page.template == NoteTemplate.dotted) {
      canvas.drawPoints(
        ui.PointMode.points,
        <Offset>[
          for (final y in rows)
            for (final x in columns) Offset(x, y),
        ],
        Paint()
          ..color = look.print.withValues(alpha: math.min(1, look.print.a * 2.4))
          ..strokeWidth = step < 14 ? 1.25 : 1.7
          ..strokeCap = StrokeCap.round,
      );
      return;
    }
    // One path, so that crossings are no stronger than the lines.
    final width = step < 14 ? 0.5 : 0.8;
    final lines = Path();
    for (final y in rows) {
      lines.addRect(Rect.fromLTWH(0, y - width / 2, size.width, width));
    }
    for (final x in columns) {
      lines.addRect(Rect.fromLTWH(x - width / 2, 0, width, size.height));
    }
    canvas.drawPath(lines, Paint()..color = look.print);
  }

  @override
  bool shouldRepaint(SheetPainter oldDelegate) =>
      oldDelegate.page != page || oldDelegate.top != top;
}

/// Rounds the height of its child up to whole lines of the print, so that
/// everything below it stays on the lines too. Without a [step] it does
/// nothing.
class WholeLines extends SingleChildRenderObjectWidget {
  /// Creates the widget.
  const WholeLines({super.key, required this.step, required super.child});

  /// The distance of the lines in pixels, or `null` on blank paper.
  final double? step;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeLines(step);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderWholeLines).step = step;
}

class _RenderWholeLines extends RenderProxyBox {
  _RenderWholeLines(this._step);

  double? _step;
  set step(double? value) {
    if (value == _step) return;
    _step = value;
    markNeedsLayout();
  }

  Size _whole(Size size) {
    final step = _step;
    if (step == null) return size;
    // A hair over a line is rounding, not another line.
    return Size(size.width, ((size.height / step) - 0.02).ceil() * step);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_whole(child!.getDryLayout(constraints)));

  @override
  void performLayout() {
    child!.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(_whole(child!.size));
  }
}
