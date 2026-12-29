import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../ui/controls/controls.dart';
import '../../trackers/editor/widgets/select_mark.dart';

/// The round mark that finishes a task or a step: an open ring in the colour
/// of its list that fills when ticked.
class TaskCheck extends StatelessWidget {
  /// Creates the mark.
  const TaskCheck({
    super.key,
    required this.done,
    required this.color,
    required this.title,
    required this.onPressed,
    this.size = 23,
  });

  /// Whether it is ticked.
  final bool done;

  /// The colour of the ring and the fill.
  final Color color;

  /// What it finishes, for assistive technology.
  final String title;

  /// Ticks or unticks it.
  final VoidCallback? onPressed;

  /// The diameter of the ring.
  final double size;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    feedback: done ? FeedbackToken.toggleOff : FeedbackToken.success,
    pressedScale: 0.86,
    selected: done,
    semanticLabel: context.l10n.tasksMarkDone(title),
    excludeSemantics: true,
    borderRadius: AppRadii.pillBorder,
    child: SizedBox.square(
      dimension: AppSizes.minTouch,
      child: Center(
        child: SelectMark(
          selected: done,
          builder: (context, t) => SizedBox.square(
            dimension: size,
            child: CustomPaint(
              painter: _CheckPainter(color, t),
              child: Opacity(
                opacity: t,
                child: Center(
                  child: GlyphIcon(
                    Glyph.check,
                    size: size * 0.48,
                    stroke: 2.4,
                    color: AppColors.onWhite,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter(this.color, this.t);

  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final disc = Offset.zero & size;
    if (t < 1) {
      canvas.drawCircle(
        disc.center,
        size.width / 2 - 0.9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = color.withValues(alpha: 0.85),
      );
    }
    if (t == 0) return;
    canvas.saveLayer(disc.inflate(4), Paint()..color = AppColors.black.withValues(alpha: t));
    drawLitColor(canvas, disc, AppRadii.pill, color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) => oldDelegate.color != color || oldDelegate.t != t;
}
