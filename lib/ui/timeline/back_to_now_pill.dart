import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import 'paint/text_cache.dart';
import 'scene/timeline_text.dart';

/// The way back to the present, on screen while now is not.
///
/// It takes over from the chip over now on the axis: when that chip leaves
/// the screen this one docks at the same edge, at the same height, with an
/// arrow toward now.
class BackToNowPill extends StatefulWidget {
  /// Creates a pill that slides in from its edge.
  const BackToNowPill({
    super.key,
    required this.isPast,
    required this.text,
    required this.texts,
    required this.onPressed,
  });

  /// Whether now lies to the left: the view is in the future.
  final bool isPast;

  /// The words on it, also read by a screen reader.
  final TimelineText text;

  /// Measures and lays out [text], as on the axis.
  final TimelineTextCache texts;

  /// Returns to now.
  final VoidCallback onPressed;

  /// The visible height.
  static const double height = 28;

  /// The space the arrow and the padding take beside the label.
  static const double chrome = 34;

  @override
  State<BackToNowPill> createState() => _BackToNowPillState();
}

class _BackToNowPillState extends State<BackToNowPill> with SingleTickerProviderStateMixin {
  late final SpringController _shown = SpringController(vsync: this, spring: AppSprings.snappy);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown.target != 1) _shown.animateTo(1, policy: MotionPolicy.of(context));
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = MotionPolicy.of(context).allowsSpatial;
    final width = widget.texts.widthOf(widget.text) + BackToNowPill.chrome;
    return AnimatedBuilder(
      animation: _shown,
      builder: (context, child) {
        final value = _shown.value.clamp(0.0, 1.0);
        final away = slides ? (1 - value) * (widget.isPast ? -28.0 : 28.0) : 0.0;
        return Transform.translate(
          offset: Offset(away, 0),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Pressable(
        onPressed: widget.onPressed,
        semanticLabel: widget.text.text,
        borderRadius: AppRadii.pillBorder,
        child: SizedBox(
          width: width,
          height: AppSizes.minTouch,
          child: Center(
            child: CustomPaint(
              size: Size(width, BackToNowPill.height),
              painter: _PillPainter(widget.text, widget.texts, pointsLeft: widget.isPast),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillPainter extends CustomPainter {
  const _PillPainter(this.text, this.texts, {required this.pointsLeft});

  final TimelineText text;
  final TimelineTextCache texts;
  final bool pointsLeft;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2)),
      Paint()..color = AppColors.ink,
    );
    final direction = pointsLeft ? -1.0 : 1.0;
    final tip = Offset(pointsLeft ? 11 : size.width - 11, size.height / 2);
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx - 4 * direction, tip.dy - 4)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(tip.dx - 4 * direction, tip.dy + 4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.onWhite,
    );
    final label = texts.painter(text, 1);
    if (label == null) return;
    label.paint(
      canvas,
      Offset(pointsLeft ? size.width - 12 - label.width : 12, (size.height - label.height) / 2),
    );
  }

  @override
  bool shouldRepaint(_PillPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.texts != texts ||
      oldDelegate.pointsLeft != pointsLeft;
}
