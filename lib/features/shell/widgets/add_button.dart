import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../ui/depth/depth.dart';

/// The white disc in the cradle of the bottom bar.
///
/// It carries a small glow of its own; the bar lights the glass around it.
/// Pressed, it sinks and its light gathers closer to it.
class AddButton extends StatelessWidget {
  /// Creates the button.
  const AddButton({super.key, required this.onPressed});

  /// Opens the add sheet.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => PressReaction(
    builder: (context, press, onPressedChanged) => Pressable(
      onPressed: onPressed,
      feedback: null,
      downFeedback: FeedbackToken.press,
      pressedScale: 0.93,
      semanticLabel: context.l10n.actionAdd,
      borderRadius: AppRadii.pillBorder,
      onPressedChanged: onPressedChanged,
      child: CustomPaint(
        size: const Size.square(AppSizes.addButton),
        painter: _AddButtonPainter(press),
      ),
    ),
  );
}

class _AddButtonPainter extends CustomPainter {
  const _AddButtonPainter(this.press) : super(repaint: press);

  final ValueListenable<double> press;

  static const double _barLength = 18;
  static const double _barWidth = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final p = press.value.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width / 2;

    // The mock's two shadows: 8 px at 30% and 22 px at 12%.
    void glow(double blur, double alpha) => canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.ink.withValues(alpha: alpha * (1 - 0.45 * p))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2 * (1 - 0.3 * p)),
    );
    glow(22, 0.12);
    glow(8, 0.3);

    canvas
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -0.16),
            radius: 0.58,
            colors: AppColors.addButton,
            stops: AppColors.addButtonStops,
          ).createShader(rect),
      )
      // A faint shade inside the lower edge gives the disc its thickness.
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              const Color(0x00000000),
              AppColors.black.withValues(alpha: 0.08 + 0.08 * p),
            ],
            stops: const <double>[0.86, 1],
          ).createShader(rect),
      );

    final ink = Paint()..color = AppColors.onWhite;
    const corner = Radius.circular(_barWidth / 2);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: _barLength, height: _barWidth),
          corner,
        ),
        ink,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: _barWidth, height: _barLength),
          corner,
        ),
        ink,
      );
  }

  @override
  bool shouldRepaint(_AddButtonPainter oldDelegate) => oldDelegate.press != press;
}
