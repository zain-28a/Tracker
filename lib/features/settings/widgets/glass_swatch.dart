import 'package:flutter/widgets.dart';

import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../ui/depth/surface_painting.dart';

/// A small picture of a glass tier: a lit line passing under a slab, bent by
/// it, blurred by it or hidden by it.
///
/// It is painted, not real glass: a filter for a picture this small would cost
/// more than it shows.
class GlassSwatch extends StatelessWidget {
  /// Pictures [quality].
  const GlassSwatch({super.key, required this.quality, required this.size});

  /// The tier.
  final GlassQuality quality;

  /// The size of the picture.
  final Size size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: size, painter: _SwatchPainter(quality)),
  );
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.quality);

  final GlassQuality quality;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    final slab = Rect.fromCenter(
      center: frame.center,
      width: size.width * 0.62,
      height: size.height * 0.62,
    );
    final radius = slab.height / 2;
    drawWell(canvas, frame, 10);

    void line(double y, {double blur = 0, double alpha = 1}) => canvas.drawLine(
      Offset(6, y),
      Offset(size.width - 6, y),
      Paint()
        ..color = AppColors.ink.withValues(alpha: alpha)
        ..strokeWidth = blur == 0 ? 2 : 4
        ..maskFilter = blur == 0 ? null : MaskFilter.blur(BlurStyle.normal, blur),
    );

    final y = frame.center.dy + size.height * 0.08;
    line(y, alpha: 0.85);
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(slab, Radius.circular(radius)));
    final face = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: AppColors.thumb,
      ).createShader(slab);
    canvas.drawRect(slab, face);
    switch (quality) {
      case GlassQuality.refractive:
        // The bend: the line leaves its course at one rim and finds it again
        // at the other.
        canvas.drawPath(
          Path()
            ..moveTo(slab.left, y)
            ..cubicTo(slab.left + 7, y - 9, slab.right - 7, y - 9, slab.right, y),
          Paint()
            ..color = AppColors.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      case GlassQuality.frosted:
        line(y, blur: 3.5, alpha: 0.6);
      case GlassQuality.solid:
        break;
    }
    canvas.restore();
    drawRim(canvas, slab, radius, top: AppColors.thumbRim);
  }

  @override
  bool shouldRepaint(_SwatchPainter oldDelegate) => oldDelegate.quality != quality;
}
