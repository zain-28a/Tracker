import 'package:flutter/painting.dart';

/// Light, the one material of the timeline: how a line glows on black.
abstract final class Light {
  /// Extra width and opacity of each pass around a line, outside in.
  static const List<(double, double)> _air = [
    (20, 0.018),
    (16, 0.022),
    (12.5, 0.03),
    (9, 0.042),
    (6, 0.06),
    (3.5, 0.09),
  ];

  /// Strokes [path] as a lit line: faint passes for the air around it,
  /// close enough that no step shows, and one solid core. No blur, so it costs
  /// the same on every device.
  static void stroke(
    Canvas canvas,
    Path path, {
    required Color color,
    required double width,
    required double opacity,
    Shader? shader,
    double glow = 1,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void pass(double extra, double alpha) {
      paint
        ..strokeWidth = width + extra
        ..shader = shader
        // With a shader only the alpha of the colour counts.
        ..color = color.withValues(alpha: alpha * opacity);
      canvas.drawPath(path, paint);
    }

    if (glow > 0) {
      for (final (extra, alpha) in _air) {
        pass(extra, alpha * glow);
      }
    }
    pass(0, 1);
  }

  /// A soft round light at [center].
  static void halo(Canvas canvas, Offset center, double radius, Color color, double opacity) {
    if (opacity <= 0) return;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: opacity * 0.42),
            color.withValues(alpha: opacity * 0.12),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.25, 0.55, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  /// The light above and below a horizontal line at [y], falling off over
  /// [reach] as light does: fast at first, then a long faint tail.
  static Shader bandShader(Color color, double y, double reach, double opacity) {
    Color at(double part) => color.withValues(alpha: opacity * part);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [at(0), at(0.07), at(0.26), at(1), at(1), at(0.26), at(0.07), at(0)],
      stops: const [0, 0.24, 0.38, 0.485, 0.515, 0.62, 0.76, 1],
    ).createShader(Rect.fromLTRB(0, y - reach, 1, y + reach));
  }
}
