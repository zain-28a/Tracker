import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'ink_outline.dart';
import 'ink_smoother.dart';
import 'ink_stroke.dart';
import 'ink_style.dart';

/// A stroke while it is being drawn.
///
/// Readings go in as canvas pixels, are steadied there (tremor and speed are
/// matters of the hand, not of the zoom) and are kept in page units.
class InkLiveStroke {
  /// Starts a stroke. [toPage] turns canvas pixels into page units and
  /// [scale] is how many pixels a page unit takes.
  InkLiveStroke({
    required this.brush,
    required this.color,
    required this.width,
    required this.scale,
    required this.toPage,
    required bool precise,
  }) : _smoother = InkSmoother(precise: precise),
       _outline = InkOutlineBuilder(brush: brush, width: width);

  /// What it is drawn with.
  final InkBrush brush;

  /// The colour as 0xAARRGGBB.
  final int color;

  /// The nominal width in page units.
  final double width;

  /// Canvas pixels per page unit.
  final double scale;

  /// Turns a canvas position into a page position.
  final Offset Function(Offset position) toPage;

  final InkSmoother _smoother;
  final InkOutlineBuilder _outline;
  final List<InkPoint> _points = <InkPoint>[];
  double _tilt = 0;
  Path? _path;

  /// Points nearer than this to the last kept one, in pixels, are not kept:
  /// they would add size and no shape. A wide line needs them further apart,
  /// as a tremor far smaller than its width would only crease its edges.
  late final double _spacing = math.max(1.5, width * scale * 0.2);

  /// Adds a reading.
  void add(InkSample sample) {
    _tilt = sample.tilt;
    final point = _toPagePoint(_smoother.add(sample));
    if (_points.isEmpty || _gap(point) >= _spacing) _keep(point);
    _path = null;
  }

  /// The outline up to the pointer itself, in page units. Built when first
  /// asked for after a reading, so a frame pays once however many readings
  /// it carries.
  Path get path => _path ??= _outline.build(tail: _toPagePoint(_smoother.tip(_tilt)));

  /// Ends the stroke where the pointer left the page.
  InkStroke finish() {
    final tip = _toPagePoint(_smoother.tip(_tilt));
    if (_gap(tip) > 0.1) _keep(tip);
    return InkStroke(brush: brush, color: color, width: width, points: _points);
  }

  void _keep(InkPoint point) {
    _points.add(point);
    _outline.add(point);
  }

  double _gap(InkPoint point) =>
      Offset(point.x - _points.last.x, point.y - _points.last.y).distance * scale;

  InkPoint _toPagePoint(InkPoint point) {
    final at = toPage(Offset(point.x, point.y));
    return InkPoint(at.dx, at.dy, pressure: point.pressure, tilt: point.tilt);
  }
}

/// The eraser's tip while it is on the page.
class InkEraserTip {
  /// A tip of [radius] at [center], both in page units.
  const InkEraserTip(this.center, this.radius);

  /// Where it is.
  final Offset center;

  /// Its radius.
  final double radius;
}

/// Strokes in the hand: being moved or resized before they are put down.
class InkLift {
  /// Takes up [strokes]. They grow and shrink around [pivot].
  InkLift(this.strokes, this.pivot);

  /// The strokes as they are on the page.
  final List<InkStroke> strokes;

  /// The place that stays while they are resized.
  final Offset pivot;

  /// How large they are now, against the page.
  double scale = 1;

  /// How far they were moved.
  Offset by = Offset.zero;

  ui.Picture? _picture;

  /// The place [frame] has in the hand.
  Rect frameOf(Rect frame) => Rect.fromPoints(
    (frame.topLeft - pivot) * scale + pivot + by,
    (frame.bottomRight - pivot) * scale + pivot + by,
  );

  /// Paints them on a [canvas] in page units.
  void paint(Canvas canvas, InkTone tone) {
    canvas
      ..save()
      ..translate(pivot.dx + by.dx, pivot.dy + by.dy)
      ..scale(scale)
      ..translate(-pivot.dx, -pivot.dy)
      ..drawPicture(_picture ??= _record(tone))
      ..restore();
  }

  ui.Picture _record(InkTone tone) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final stroke in strokes) {
      canvas.drawPath(stroke.buildOutline(), InkStyle.paintOf(stroke.brush, stroke.color, tone));
    }
    return recorder.endRecording();
  }

  /// Lets go of the picture.
  void dispose() {
    _picture?.dispose();
    _picture = null;
  }
}

/// What is happening under the pointer right now. The live layer listens to
/// this alone, so a moving pen repaints nothing else.
class InkLiveLayer extends ChangeNotifier {
  InkLiveStroke? _stroke;
  InkEraserTip? _eraser;
  List<Offset>? _loop;
  InkLift? _lift;
  Rect? _frame;
  final ValueNotifier<int> _content = ValueNotifier<int>(0);

  /// Beats when strokes were taken up from the page or put back.
  Listenable get content => _content;

  /// Says that the finished strokes to paint are others.
  void beatContent() => _content.value++;

  /// The loop being drawn with the lasso, in page units.
  List<Offset>? get loop => _loop;

  /// The strokes in the hand.
  InkLift? get lift => _lift;

  /// The frame around the chosen strokes.
  Rect? get frame => _frame;

  /// Shows the lasso's loop, or none.
  void showLoop(List<Offset>? points) {
    _loop = points;
    notifyListeners();
  }

  /// Shows [lift] in the hand, or nothing, and the frame around it.
  void showLift(InkLift? lift, Rect? frame) {
    _lift = lift;
    _frame = frame;
    notifyListeners();
  }

  /// Shows the frame around the chosen strokes, or none.
  void showSelection(Rect? frame) {
    if (frame == null && _frame == null) return;
    _frame = frame;
    notifyListeners();
  }

  /// The stroke being drawn.
  InkLiveStroke? get stroke => _stroke;

  /// The eraser, while it is down.
  InkEraserTip? get eraser => _eraser;

  /// Shows [stroke], after it was created or extended.
  void showStroke(InkLiveStroke stroke) {
    _stroke = stroke;
    _eraser = null;
    notifyListeners();
  }

  /// Shows the eraser at [tip].
  void showEraser(InkEraserTip tip) {
    _stroke = null;
    _eraser = tip;
    notifyListeners();
  }

  /// Shows nothing.
  void clear() {
    if (_stroke == null && _eraser == null) return;
    _stroke = null;
    _eraser = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }
}
