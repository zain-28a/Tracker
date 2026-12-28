import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'rolling_model.dart';

/// Draws a [RollingModel] at the progress of an animation.
///
/// It has a text baseline, so it can stand next to its unit in a `Row` with
/// `CrossAxisAlignment.baseline`. Rolling only repaints; it is laid out again
/// only while a place appears or goes away.
class RollingFigure extends LeafRenderObjectWidget {
  /// Creates the figure. With [fadesFrom] the change is a cross-fade between
  /// that figure and [model] instead of a roll.
  const RollingFigure({
    super.key,
    required this.model,
    required this.progress,
    required this.style,
    required this.scaler,
    this.fadesFrom,
  });

  /// What to draw.
  final RollingModel model;

  /// The progress of the change, 0 to 1.
  final Animation<double> progress;

  /// The text style. Digits are set in slots of one width.
  final TextStyle style;

  /// The user's text size.
  final TextScaler scaler;

  /// The figure that fades out under reduced motion.
  final RollingModel? fadesFrom;

  @override
  RenderRollingFigure createRenderObject(BuildContext context) => RenderRollingFigure(
    model: model,
    progress: progress,
    glyphs: RollingGlyphs(style, scaler),
    fadesFrom: fadesFrom,
  );

  @override
  void updateRenderObject(BuildContext context, RenderRollingFigure renderObject) {
    renderObject.update(model: model, progress: progress, fadesFrom: fadesFrom);
    if (renderObject.glyphs.style != style || renderObject.glyphs.scaler != scaler) {
      renderObject.glyphs = RollingGlyphs(style, scaler);
    }
  }
}

/// The laid-out glyphs of one style: ten digits and the texts seen so far.
class RollingGlyphs {
  /// Measures the digits of [style] at the text size [scaler].
  RollingGlyphs(this.style, this.scaler) {
    for (var digit = 0; digit < 10; digit++) {
      final glyph = of('$digit');
      digitWidth = math.max(digitWidth, glyph.width);
      height = math.max(height, glyph.height);
    }
  }

  /// The text style.
  final TextStyle style;

  /// The text size.
  final TextScaler scaler;

  final Map<String, TextPainter> _painters = <String, TextPainter>{};

  /// The width of every digit slot.
  double digitWidth = 0;

  /// The height of the line.
  double height = 0;

  /// The laid-out [text].
  TextPainter of(String text) => _painters.putIfAbsent(
    text,
    () => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout(),
  );

  /// The width of a slot at full presence.
  double widthOf(RollingSlot slot) => slot.digit == null ? of(slot.text).width : digitWidth;

  /// Releases the painters.
  void dispose() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}

/// The render object of [RollingFigure].
class RenderRollingFigure extends RenderBox {
  /// Creates the render object. It owns [glyphs].
  RenderRollingFigure({
    required this._model,
    required this._progress,
    required this._glyphs,
    this._fadesFrom,
  });

  RollingModel _model;
  Animation<double> _progress;
  RollingModel? _fadesFrom;
  RollingGlyphs _glyphs;

  /// The share of the line that softens at its top and bottom while digits
  /// pass through.
  static const double _soft = 0.16;

  /// The glyphs in use. Setting them releases the old ones.
  RollingGlyphs get glyphs => _glyphs;
  set glyphs(RollingGlyphs value) {
    _glyphs.dispose();
    _glyphs = value;
    markNeedsLayout();
  }

  /// Takes a new figure or animation.
  void update({
    required RollingModel model,
    required Animation<double> progress,
    required RollingModel? fadesFrom,
  }) {
    if (_progress != progress) {
      if (attached) {
        _progress.removeListener(_advance);
        progress.addListener(_advance);
      }
      _progress = progress;
    }
    if (identical(model, _model) && identical(fadesFrom, _fadesFrom)) return;
    _model = model;
    _fadesFrom = fadesFrom;
    markNeedsLayout();
  }

  double _widthOf(RollingModel model, double t) =>
      model.reels.fold(0, (sum, reel) => sum + _glyphs.widthOf(reel.slot) * reel.presenceAt(t));

  double get _width {
    final t = _progress.value;
    final width = _widthOf(_model, t);
    final old = _fadesFrom;
    return old == null ? width : _widthOf(old, 1) * (1 - t) + width * t;
  }

  void _advance() {
    if (hasSize && constraints.constrainWidth(_width) == size.width) {
      markNeedsPaint();
    } else {
      markNeedsLayout();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _progress.addListener(_advance);
  }

  @override
  void detach() {
    _progress.removeListener(_advance);
    super.detach();
  }

  @override
  void dispose() {
    _glyphs.dispose();
    super.dispose();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _width;

  @override
  double computeMaxIntrinsicWidth(double height) => _width;

  @override
  double computeMinIntrinsicHeight(double width) => _glyphs.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _glyphs.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(_width, _glyphs.height));

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) =>
      _glyphs.of('0').computeDistanceToActualBaseline(baseline);

  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline baseline) =>
      _glyphs.of('0').computeDistanceToActualBaseline(baseline);

  @override
  void performLayout() => size = computeDryLayout(constraints);

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final t = _progress.value;
    final old = _fadesFrom;
    if (old != null && t < 1) {
      _faded(canvas, offset, 1 - t, () => _paintModel(canvas, offset, old, 1));
      _faded(canvas, offset, t, () => _paintModel(canvas, offset, _model, 1));
    } else {
      _paintModel(canvas, offset, _model, t);
    }
  }

  void _faded(Canvas canvas, Offset offset, double opacity, VoidCallback paint) {
    if (opacity <= 0) return;
    if (opacity >= 1) return paint();
    canvas.saveLayer(
      (offset & size).inflate(_glyphs.digitWidth),
      Paint()..color = const Color(0xFF000000).withValues(alpha: opacity),
    );
    paint();
    canvas.restore();
  }

  void _paintModel(Canvas canvas, Offset offset, RollingModel model, double t) {
    var x = offset.dx;
    final moving = <(RollingReel, double)>[];
    for (final reel in model.reels) {
      final presence = reel.presenceAt(t);
      if (presence <= 0) continue;
      final width = _glyphs.widthOf(reel.slot);
      if (reel.rolls && t < 1) {
        // A place that opens or closes keeps its right side fixed.
        moving.add((reel, x - width * (1 - presence)));
      } else if (reel.slot.digit case final digit?) {
        _paintDigit(canvas, digit, x, offset.dy);
      } else {
        _faded(
          canvas,
          offset,
          presence,
          () => _glyphs.of(reel.slot.text).paint(canvas, Offset(x, offset.dy)),
        );
      }
      x += width * presence;
    }
    if (moving.isNotEmpty) _paintMoving(canvas, offset, moving, t);
  }

  void _paintDigit(Canvas canvas, int digit, double x, double y) {
    final glyph = _glyphs.of('$digit');
    glyph.paint(canvas, Offset(x + (_glyphs.digitWidth - glyph.width) / 2, y));
  }

  /// Rolling digits share one layer, softened at the top and bottom.
  void _paintMoving(Canvas canvas, Offset offset, List<(RollingReel, double)> moving, double t) {
    final height = _glyphs.height;
    final window = Rect.fromLTRB(
      // An opening place slides out from under its right-hand neighbour.
      offset.dx - _glyphs.digitWidth,
      offset.dy,
      offset.dx + size.width + 4,
      offset.dy + height,
    );
    canvas
      ..saveLayer(window.inflate(2), Paint())
      ..save()
      ..clipRect(window);
    for (final (reel, x) in moving) {
      final position = reel.positionAt(t);
      final below = position.floor();
      final shift = position - below;
      _faded(canvas, offset, reel.presenceAt(t), () {
        _paintDigit(canvas, below % reel.slot.base, x, offset.dy - shift * height);
        if (shift > 0) {
          _paintDigit(canvas, (below + 1) % reel.slot.base, x, offset.dy + (1 - shift) * height);
        }
      });
    }
    canvas
      ..restore()
      ..drawRect(
        // Outside the clip and a little larger, so no unmasked pixels are
        // left along the edges.
        window.inflate(2),
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            stops: <double>[0, _soft, 1 - _soft, 1],
          ).createShader(window),
      )
      ..restore();
  }
}
