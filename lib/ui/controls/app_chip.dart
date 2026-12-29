import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/surface_painting.dart';
import 'color_dot.dart';

/// A small capsule: a choice that can be on or off, or a plain tag when
/// [onPressed] is `null`.
///
/// A chosen chip turns white with dark text. The label keeps its weight, so
/// choosing one never moves the chips beside it.
class AppChip extends StatefulWidget {
  /// Creates a chip.
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onPressed,
    this.color,
    this.semanticLabel,
  });

  /// The text.
  final String label;

  /// Whether it is chosen.
  final bool selected;

  /// Called on a tap. `null` makes it a tag.
  final VoidCallback? onPressed;

  /// Shows a dot of this data colour before the label.
  final Color? color;

  /// Replaces what assistive technology reads.
  final String? semanticLabel;

  /// Height of the visible capsule.
  static const double height = 32;

  @override
  State<AppChip> createState() => _AppChipState();
}

class _AppChipState extends State<AppChip> with SingleTickerProviderStateMixin {
  late final SpringController _on = SpringController(vsync: this, value: widget.selected ? 1 : 0);

  @override
  void didUpdateWidget(AppChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    _on.animateTo(
      widget.selected ? 1 : 0,
      spring: AppSprings.effects,
      policy: MotionPolicy.of(context),
    );
  }

  @override
  void dispose() {
    _on.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final capsule = AnimatedBuilder(
      animation: _on,
      builder: (context, _) {
        final t = _on.value.clamp(0.0, 1.0);
        return CustomPaint(
          painter: _ChipPainter(t),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppChip.height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (widget.color != null) ...<Widget>[
                    ColorDot(color: widget.color!, size: 8),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.weighted(
                        AppText.chip,
                        FontWeight.w500,
                      ).copyWith(color: Color.lerp(AppColors.ink, AppColors.onWhite, t)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (widget.onPressed == null) return capsule;
    return Pressable(
      onPressed: widget.onPressed,
      feedback: FeedbackToken.selection,
      pressedScale: 0.95,
      selected: widget.selected,
      semanticLabel: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      borderRadius: AppRadii.pillBorder,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSizes.minTouch,
          minWidth: AppSizes.minTouch,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: capsule),
      ),
    );
  }
}

class _ChipPainter extends CustomPainter {
  const _ChipPainter(this.t);

  final double t;

  static const RaisedStyle _chosen = RaisedStyle(
    face: AppColors.whiteButton,
    rim: AppColors.ink,
    shadowOffset: 2,
    shadowSigma: 1.5,
  );

  @override
  void paint(Canvas canvas, Size size) => drawRaised(
    canvas,
    Offset.zero & size,
    AppRadii.pill,
    RaisedStyle.lerp(RaisedStyle.dark, _chosen, t),
  );

  @override
  bool shouldRepaint(_ChipPainter oldDelegate) => oldDelegate.t != t;
}
