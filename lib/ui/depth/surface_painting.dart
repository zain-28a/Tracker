import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../core/theme/app_colors.dart';

/// Fills [rect] with soft iPhone-like corners.
///
/// Corners are continuous curves (superellipse) like the mock's squircles.
/// Capsules and circles stay true circles: a continuous curve would dent them.
void drawSoftRect(Canvas canvas, Rect rect, double radius, Paint paint) {
  if (rect.isEmpty) return;
  if (radius >= rect.shortestSide / 2 - 0.5) {
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2)), paint);
    return;
  }
  final shape = RSuperellipse.fromRectAndRadius(rect, Radius.circular(radius));
  if (kIsWeb) {
    // CanvasKit's drawRSuperellipse moves the paint's shader to the centre of
    // the shape, so gradients land in the wrong place. A path keeps them.
    canvas.drawPath(Path()..addRSuperellipse(shape), paint);
  } else {
    canvas.drawRSuperellipse(shape, paint);
  }
}

/// Draws a 1 px rim of light just inside [rect], in one stroke: [top] along
/// the upper edge, fading round the corners into [side] and to nothing at the
/// bottom. Light always comes from above, in both reading directions.
void drawRim(
  Canvas canvas,
  Rect rect,
  double radius, {
  required Color top,
  Color side = const Color(0x00FFFFFF),
}) {
  if (rect.isEmpty) return;
  final corner = math.min(radius, rect.height / 2) / rect.height;
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[top, side, side.withValues(alpha: 0)],
      stops: <double>[0, corner * 0.9, 1],
    ).createShader(rect);
  drawSoftRect(canvas, rect.deflate(0.5), radius - 0.5, paint);
}

/// The look of a small raised control: a lit face, a rim of light on top and,
/// for white buttons, a thick lower edge the face can sink onto.
@immutable
class RaisedStyle {
  /// Describes a raised surface.
  const RaisedStyle({
    required this.face,
    required this.rim,
    this.edge = 0,
    this.shadowOffset = 3,
    this.shadowSigma = 2.5,
  });

  /// The small grey-black surfaces: avatar, chips, delta pills.
  static const RaisedStyle dark = RaisedStyle(
    face: AppColors.raised,
    rim: AppColors.raisedRim,
    shadowOffset: 2,
    shadowSigma: 1.5,
  );

  /// The thumb of a segmented control and the band of a wheel.
  static const RaisedStyle thumb = RaisedStyle(face: AppColors.thumb, rim: AppColors.thumbRim);

  /// The white buttons, with their 3 px lower edge.
  static const RaisedStyle white = RaisedStyle(
    face: AppColors.whiteButton,
    rim: AppColors.ink,
    edge: 3,
    shadowOffset: 5,
    shadowSigma: 3.5,
  );

  /// The face gradient, top and bottom.
  final List<Color> face;

  /// The light along the top edge.
  final Color rim;

  /// Thickness of the visible lower edge, in logical pixels.
  final double edge;

  /// How far below the surface its shadow falls.
  final double shadowOffset;

  /// Blur of that shadow.
  final double shadowSigma;

  /// How far the face travels down at full press.
  double get travel => edge * 0.8;

  /// A style between [a] and [b], for a control that changes state.
  static RaisedStyle lerp(RaisedStyle a, RaisedStyle b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    return RaisedStyle(
      face: <Color>[
        Color.lerp(a.face.first, b.face.first, t)!,
        Color.lerp(a.face.last, b.face.last, t)!,
      ],
      rim: Color.lerp(a.rim, b.rim, t)!,
      edge: a.edge + (b.edge - a.edge) * t,
      shadowOffset: a.shadowOffset + (b.shadowOffset - a.shadowOffset) * t,
      shadowSigma: a.shadowSigma + (b.shadowSigma - a.shadowSigma) * t,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RaisedStyle &&
      other.face.first == face.first &&
      other.face.last == face.last &&
      other.rim == rim &&
      other.edge == edge &&
      other.shadowOffset == shadowOffset &&
      other.shadowSigma == shadowSigma;

  @override
  int get hashCode => Object.hash(face.first, face.last, rim, edge, shadowOffset, shadowSigma);
}

/// Paints a raised surface in [rect]. [press] runs from 0 (up) to 1 (down):
/// the face sinks onto its lower edge and the rim light dims.
void drawRaised(Canvas canvas, Rect rect, double radius, RaisedStyle style, {double press = 0}) {
  if (rect.isEmpty) return;
  final p = press.clamp(0.0, 1.0);
  final shadowDrop = style.shadowOffset * (1 - p * 0.7);
  drawSoftRect(
    canvas,
    rect.shift(Offset(0, shadowDrop)).deflate(1),
    radius,
    Paint()
      ..color = AppColors.black
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, style.shadowSigma),
  );

  final sunk = Rect.fromLTRB(rect.left, rect.top + style.travel * p, rect.right, rect.bottom);
  if (style.edge > 0) {
    // The side of the slab: the face colour in shade (22% black, as in the mock).
    final side = Color.alphaBlend(const Color(0x38000000), style.face.last);
    drawSoftRect(canvas, sunk, radius, Paint()..color = side);
  }
  final face = Rect.fromLTRB(
    sunk.left,
    sunk.top,
    sunk.right,
    sunk.bottom - (style.edge - style.travel * p),
  );
  drawSoftRect(
    canvas,
    face,
    radius,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: style.face,
      ).createShader(face),
  );
  drawRim(canvas, face, radius, top: style.rim.withValues(alpha: style.rim.a * (1 - 0.4 * p)));
}

/// Paints a well cut into the surface: a black floor and a faint lip of light
/// below it. [glow], 0 to 1, brightens the lip, for a focused field.
void drawWell(Canvas canvas, Rect rect, double radius, {double glow = 0}) {
  if (rect.isEmpty) return;
  final g = glow.clamp(0.0, 1.0);
  final lip = Color.lerp(AppColors.wellLip, AppColors.ink.withValues(alpha: 0.5), g)!;
  drawSoftRect(canvas, rect.shift(const Offset(0, 1)), radius, Paint()..color = lip);
  drawSoftRect(canvas, rect, radius, Paint()..color = AppColors.well);
  // On the pure black screen the lip alone would leave the sides open: a trace
  // of light runs round the edge, weakest at the top, which is in shadow.
  drawSoftRect(
    canvas,
    rect.deflate(0.5),
    radius - 0.5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          AppColors.ink.withValues(alpha: 0.045 + 0.24 * g),
          AppColors.ink.withValues(alpha: 0.09 + 0.24 * g),
        ],
      ).createShader(rect),
  );
}

/// Paints the shadow a well's upper edge casts on whatever lies in it.
void drawWellShade(Canvas canvas, Rect rect, double radius, {double depth = 4}) {
  if (rect.isEmpty) return;
  final end = math.min(1.0, depth / rect.height);
  drawSoftRect(
    canvas,
    rect,
    radius,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const <Color>[Color(0x8C000000), Color(0x00000000)],
        stops: <double>[0, end],
      ).createShader(rect),
  );
}

/// Paints a pill or dot of data colour with the mock's highlight along its
/// top and shade along its bottom.
void drawLitColor(Canvas canvas, Rect rect, double radius, Color color) {
  if (rect.isEmpty) return;
  drawSoftRect(canvas, rect, radius, Paint()..color = color);
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        AppColors.fillHighlight,
        Color(0x00FFFFFF),
        Color(0x00000000),
        Color(0x40000000),
      ],
      stops: <double>[0, 0.45, 0.55, 1],
    ).createShader(rect);
  drawSoftRect(canvas, rect.deflate(0.5), radius, line);
}
