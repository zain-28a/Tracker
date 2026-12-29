import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_colors.dart';
import 'ink_document.dart';
import 'ink_live.dart';
import 'ink_stroke.dart';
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
    required this.strokes,
    required this.viewport,
    required this.tiles,
    required this.devicePixelRatio,
    required this.onIncomplete,
    required this.erasedArea,
    required Listenable changes,
    this.tone = InkTone.dark,
    this.standIn,
  }) : super(repaint: changes);

  /// The strokes, read when painting.
  final ValueGetter<List<InkStroke>> strokes;

  /// The view of the page.
  final InkViewport viewport;

  /// The pictures.
  final InkTileCache tiles;

  /// Device pixels per logical pixel.
  final double devicePixelRatio;

  /// Where the eraser changed something since the last frame; see
  /// [InkController.takeErasedArea].
  final ValueGetter<Rect?> erasedArea;

  /// The paper.
  final InkTone tone;

  /// A picture of the whole page to show until the tiles are made.
  final ui.Image? standIn;

  /// Called when another frame is needed to finish the pictures.
  final VoidCallback onIncomplete;

  @override
  void paint(Canvas canvas, Size size) {
    final offset = inkPageOffset(viewport, devicePixelRatio);
    tiles
      ..tone = tone
      ..update(strokes(), within: erasedArea());
    canvas
      ..save()
      ..clipRect(offset & viewport.page * viewport.scale);
    final complete = tiles.paint(
      canvas,
      viewport: viewport,
      offset: offset,
      devicePixelRatio: devicePixelRatio,
      standIn: standIn,
    );
    canvas.restore();
    if (!complete) onIncomplete();
  }

  @override
  bool shouldRepaint(InkFinishedPainter oldDelegate) =>
      oldDelegate.viewport != viewport ||
      oldDelegate.tiles != tiles ||
      oldDelegate.tone != tone ||
      oldDelegate.standIn != standIn ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}

/// The top layer: the stroke being drawn, or the eraser's ring.
class InkLivePainter extends CustomPainter {
  /// Creates the painter.
  InkLivePainter({
    required this.live,
    required this.viewport,
    required this.devicePixelRatio,
    this.tone = InkTone.dark,
    Listenable? moves,
  }) : super(repaint: moves == null ? live : Listenable.merge(<Listenable>[live, moves]));

  /// The paper.
  final InkTone tone;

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
        ..drawPath(stroke.path, InkStyle.paintOf(stroke.brush, stroke.color, tone))
        ..restore();
    }
    if (live.lift case final lift?) {
      canvas
        ..save()
        ..clipRect(offset & viewport.page * scale)
        ..translate(offset.dx, offset.dy)
        ..scale(scale);
      lift.paint(canvas, tone);
      canvas.restore();
    }
    if (live.loop != null || live.frame != null) _paintLasso(canvas, offset, scale, size.width);
    final eraser = live.eraser;
    if (eraser != null) {
      final center = eraser.center * scale + offset;
      final radius = eraser.radius * scale;
      final ring = tone == InkTone.dark ? AppColors.ink : AppColors.black;
      canvas
        ..drawCircle(center, radius, Paint()..color = ring.withValues(alpha: 0.12))
        ..drawCircle(
          center,
          radius,
          Paint()
            ..color = ring.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
    }
  }

  void _paintLasso(Canvas canvas, Offset offset, double scale, double width) {
    final color = tone == InkTone.dark ? AppColors.ink : const Color(0xFF17171A);
    Offset toView(Offset at) => at * scale + offset;
    final line = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    if (live.loop case final loop? when loop.length > 1) {
      final path = Path()..addPolygon(loop.map(toView).toList(), false);
      canvas
        ..drawPath(path, Paint()..color = color.withValues(alpha: 0.07))
        ..drawPath(_dashed(path, 5, 5), line);
    }
    if (live.frame case final frame?) {
      final around = Rect.fromPoints(
        toView(frame.topLeft),
        toView(frame.bottomRight),
      ).inflate(framePadding);
      // At the edge of the sheet the grips stay whole.
      final box = Rect.fromLTRB(
        math.max(around.left, 7),
        around.top,
        math.min(around.right, width - 7),
        around.bottom,
      );
      canvas.drawPath(
        _dashed(Path()..addRRect(RRect.fromRectAndRadius(box, const Radius.circular(8))), 5, 4),
        line..color = color.withValues(alpha: 0.6),
      );
      final paper = tone == InkTone.dark ? AppColors.black : const Color(0xFFF6F5F1);
      for (final corner in <Offset>[box.topLeft, box.topRight, box.bottomLeft, box.bottomRight]) {
        canvas
          ..drawCircle(corner, 6.5, Paint()..color = paper)
          ..drawCircle(corner, 5, Paint()..color = color);
      }
    }
  }

  /// How far the frame stands off what is chosen, in pixels.
  static const double framePadding = 6;

  static Path _dashed(Path path, double dash, double gap) {
    final result = Path();
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += dash + gap) {
        result.addPath(metric.extractPath(at, at + dash), Offset.zero);
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(InkLivePainter oldDelegate) =>
      oldDelegate.live != live ||
      oldDelegate.tone != tone ||
      oldDelegate.viewport != viewport ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}
