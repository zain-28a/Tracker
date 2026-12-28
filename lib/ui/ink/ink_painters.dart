import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_colors.dart';
import 'ink_document.dart';
import 'ink_live.dart';
import 'ink_style.dart';
import 'ink_tile_cache.dart';
import 'ink_viewport.dart';

/// The page's place on the canvas, moved to whole device pixels so that a
/// resting page is drawn as sharp as it can be. Every layer uses this.
Offset inkPageOffset(InkViewport viewport, double devicePixelRatio) => Offset(
  (viewport.offset.dx * devicePixelRatio).round() / devicePixelRatio,
  (viewport.offset.dy * devicePixelRatio).round() / devicePixelRatio,
);

/// Paints the black page and what is printed on it.
void paintInkPage(
  Canvas canvas, {
  required InkDocument document,
  required Offset offset,
  required double scale,
  required Size view,
  required double devicePixelRatio,
}) {
  final page = offset & Size(document.pageWidth * scale, document.pageHeight * scale);
  final visible = page.intersect(Offset.zero & view);
  if (visible.isEmpty) return;
  canvas.drawRect(visible, Paint()..color = AppColors.black);
  if (document.background == InkBackground.plain) return;

  final ruled = document.background == InkBackground.ruled;
  final dotted = document.background == InkBackground.dotted;
  var step = (ruled ? InkStyle.ruleSpacing : InkStyle.gridSpacing) * scale;
  // Far out, print every second line rather than a grey haze.
  while (step < 7) {
    step *= 2;
  }
  final pixel = 1 / devicePixelRatio;
  double snap(double value) => (value * devicePixelRatio).floorToDouble() * pixel;
  List<double> stops(double origin, double from, double to) => <double>[
    for (var i = ((from - origin) / step).floor() + 1; origin + i * step < to; i++)
      if (i > 0) snap(origin + i * step),
  ];

  final rows = stops(page.top, visible.top, visible.bottom);
  final columns = ruled ? const <double>[] : stops(page.left, visible.left, visible.right);
  if (dotted) {
    // A dot has little light of its own, so it is larger and brighter.
    canvas.drawPoints(
      ui.PointMode.points,
      <Offset>[
        for (final y in rows)
          for (final x in columns) Offset(x, y),
      ],
      Paint()
        ..color = InkStyle.print.withValues(alpha: 0.3)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    return;
  }
  // Lines one device pixel wide, in one path so that crossings are no
  // brighter than the lines.
  final lines = Path();
  for (final y in rows) {
    lines.addRect(Rect.fromLTWH(visible.left, y, visible.width, pixel));
  }
  for (final x in columns) {
    lines.addRect(Rect.fromLTWH(x, visible.top, pixel, visible.height));
  }
  canvas.drawPath(lines, Paint()..color = InkStyle.print);
}

/// The bottom layer: the page. Repaints when the view or the print changes.
class InkPagePainter extends CustomPainter {
  /// Creates the painter.
  InkPagePainter({required this.document, required this.viewport, required this.devicePixelRatio})
    : super(repaint: viewport);

  /// The document, for its size and background.
  final InkDocument document;

  /// The view of the page.
  final InkViewport viewport;

  /// Device pixels per logical pixel.
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) => paintInkPage(
    canvas,
    document: document,
    offset: inkPageOffset(viewport, devicePixelRatio),
    scale: viewport.scale,
    view: size,
    devicePixelRatio: devicePixelRatio,
  );

  @override
  bool shouldRepaint(InkPagePainter oldDelegate) =>
      oldDelegate.document.background != document.background ||
      oldDelegate.document.pageWidth != document.pageWidth ||
      oldDelegate.document.pageHeight != document.pageHeight ||
      oldDelegate.viewport != viewport ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}

/// The middle layer: finished strokes, copied from [tiles].
class InkFinishedPainter extends CustomPainter {
  /// Creates the painter. It repaints on [changes].
  InkFinishedPainter({
    required this.document,
    required this.viewport,
    required this.tiles,
    required this.devicePixelRatio,
    required this.onIncomplete,
    required Listenable changes,
  }) : super(repaint: changes);

  /// The document, read when painting.
  final ValueGetter<InkDocument> document;

  /// The view of the page.
  final InkViewport viewport;

  /// The pictures.
  final InkTileCache tiles;

  /// Device pixels per logical pixel.
  final double devicePixelRatio;

  /// Called when another frame is needed to finish the pictures.
  final VoidCallback onIncomplete;

  @override
  void paint(Canvas canvas, Size size) {
    final offset = inkPageOffset(viewport, devicePixelRatio);
    tiles.update(document().strokes);
    canvas
      ..save()
      ..clipRect(offset & viewport.page * viewport.scale);
    final complete = tiles.paint(
      canvas,
      viewport: viewport,
      offset: offset,
      devicePixelRatio: devicePixelRatio,
    );
    canvas.restore();
    if (!complete) onIncomplete();
  }

  @override
  bool shouldRepaint(InkFinishedPainter oldDelegate) =>
      oldDelegate.viewport != viewport ||
      oldDelegate.tiles != tiles ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}

/// The top layer: the stroke being drawn, or the eraser's ring.
class InkLivePainter extends CustomPainter {
  /// Creates the painter.
  InkLivePainter({required this.live, required this.viewport, required this.devicePixelRatio})
    : super(repaint: live);

  /// What is under the pointer.
  final InkLiveLayer live;

  /// The view of the page, which rests while the pointer is down.
  final InkViewport viewport;

  /// Device pixels per logical pixel.
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final offset = inkPageOffset(viewport, devicePixelRatio);
    final scale = viewport.scale;
    final stroke = live.stroke;
    if (stroke != null) {
      canvas
        ..save()
        ..clipRect(offset & viewport.page * scale)
        ..translate(offset.dx, offset.dy)
        ..scale(scale)
        ..drawPath(stroke.path, InkStyle.paintOf(stroke.brush, stroke.color))
        ..restore();
    }
    final eraser = live.eraser;
    if (eraser != null) {
      final center = eraser.center * scale + offset;
      final radius = eraser.radius * scale;
      canvas
        ..drawCircle(center, radius, Paint()..color = AppColors.ink.withValues(alpha: 0.12))
        ..drawCircle(
          center,
          radius,
          Paint()
            ..color = AppColors.ink.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
    }
  }

  @override
  bool shouldRepaint(InkLivePainter oldDelegate) =>
      oldDelegate.live != live ||
      oldDelegate.viewport != viewport ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}
