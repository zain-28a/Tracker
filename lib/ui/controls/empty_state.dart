import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/surface_painting.dart';
import 'buttons.dart';
import 'glow_line.dart';

/// What a screen shows before it has anything: the line of the logo, one short
/// sentence and one action.
class EmptyState extends StatelessWidget {
  /// Creates an empty state.
  const EmptyState({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.glowing = false,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'An action needs a label and a callback',
       );

  /// One short sentence.
  final String message;

  /// The one thing to do next.
  final String? actionLabel;

  /// Does it.
  final VoidCallback? onAction;

  /// Whether the line is alight and moving, for the main screens; otherwise it
  /// is a small quiet mark.
  final bool glowing;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (glowing)
              const GlowLine(height: 84)
            else
              const ExcludeSemantics(
                child: CustomPaint(size: Size(96, 20), painter: _QuietLinePainter()),
              ),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              style: AppText.rowTitle.copyWith(color: AppColors.soft),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              PrimaryButton.compact(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    ),
  );
}

/// The line of the day with nothing on it: a well with one unlit bead.
class _QuietLinePainter extends CustomPainter {
  const _QuietLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    drawWell(canvas, Rect.fromCenter(center: center, width: size.width, height: 6), 3);
    drawRaised(canvas, Rect.fromCircle(center: center, radius: 8), AppRadii.pill, RaisedStyle.dark);
  }

  @override
  bool shouldRepaint(_QuietLinePainter oldDelegate) => false;
}
