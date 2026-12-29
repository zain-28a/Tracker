import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../ui/controls/controls.dart';

/// A large raised target that lights up in [color] when chosen: the answers
/// of a yes/no field and the steps of a rating.
class ChoiceTarget extends StatefulWidget {
  /// Creates a target.
  const ChoiceTarget({
    super.key,
    required this.lit,
    required this.selected,
    required this.color,
    required this.height,
    required this.semanticLabel,
    required this.onPressed,
    required this.child,
    this.feedback = FeedbackToken.selection,
  });

  /// Whether the face shows the colour. In a rating every step up to the
  /// chosen one is lit.
  final bool lit;

  /// Whether this is the choice itself, for assistive technology.
  final bool selected;

  /// The colour of the lit face.
  final Color color;

  /// The height of the target.
  final double height;

  /// What the choice is.
  final String semanticLabel;

  /// Chooses it.
  final VoidCallback onPressed;

  /// Builds the label in the right colour for the face.
  final Widget Function(Color color) child;

  /// Played on a tap.
  final FeedbackToken feedback;

  @override
  State<ChoiceTarget> createState() => _ChoiceTargetState();
}

class _ChoiceTargetState extends State<ChoiceTarget> with SingleTickerProviderStateMixin {
  late final SpringController _lit = SpringController(vsync: this, value: widget.lit ? 1 : 0);

  @override
  void didUpdateWidget(ChoiceTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lit == widget.lit) return;
    _lit.animateTo(
      widget.lit ? 1 : 0,
      spring: AppSprings.effects,
      policy: MotionPolicy.of(context),
    );
  }

  @override
  void dispose() {
    _lit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lit = RaisedStyle(
      face: <Color>[Color.lerp(widget.color, AppColors.ink, 0.16)!, widget.color],
      rim: AppColors.fillHighlight,
      shadowOffset: RaisedStyle.dark.shadowOffset,
      shadowSigma: RaisedStyle.dark.shadowSigma,
    );
    return PressReaction(
      builder: (context, press, onPressedChanged) => Semantics(
        inMutuallyExclusiveGroup: true,
        child: Pressable(
          onPressed: widget.onPressed,
          feedback: widget.feedback,
          pressedScale: 0.95,
          selected: widget.selected,
          semanticLabel: widget.semanticLabel,
          excludeSemantics: true,
          borderRadius: AppRadii.fieldBorder,
          onPressedChanged: onPressedChanged,
          child: SizedBox(
            height: widget.height,
            child: AnimatedBuilder(
              animation: _lit,
              builder: (context, _) {
                final t = _lit.value.clamp(0.0, 1.0);
                return RaisedSurface(
                  style: RaisedStyle.lerp(RaisedStyle.dark, lit, t),
                  radius: AppRadii.field,
                  press: press,
                  child: Center(
                    child: widget.child(Color.lerp(AppColors.ink, AppColors.onWhite, t)!),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
