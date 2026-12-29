import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../ui/controls/controls.dart';

/// The round button at the right of the top bar. It opens the settings.
class AvatarButton extends StatelessWidget {
  /// Creates the button.
  const AvatarButton({super.key, required this.onPressed});

  /// Opens the settings.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Transform.translate(
    // The disc, not its larger touch target, lines up with the content.
    offset: const Offset((AppSizes.minTouch - AppSizes.avatar) / 2, 0),
    child: IconCircleButton(
      diameter: AppSizes.avatar,
      semanticLabel: context.l10n.shellOpenSettings,
      onPressed: onPressed,
      icon: const CustomPaint(size: Size.square(16), painter: _PersonPainter()),
    ),
  );
}

/// A head and shoulders in the same stroke as the shared glyphs.
class _PersonPainter extends CustomPainter {
  const _PersonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(Offset(w * 0.5, w * 0.3), w * 0.2, paint)
      ..drawPath(
        Path()
          ..moveTo(w * 0.12, w * 0.92)
          ..cubicTo(w * 0.16, w * 0.52, w * 0.84, w * 0.52, w * 0.88, w * 0.92),
        paint,
      );
  }

  @override
  bool shouldRepaint(_PersonPainter oldDelegate) => false;
}
