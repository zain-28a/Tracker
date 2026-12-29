import 'package:flutter/widgets.dart';

import '../../../../core/motion/app_springs.dart';
import '../../../../core/motion/motion_policy.dart';
import '../../../../core/motion/spring_controller.dart';

/// Runs a value from 0 to 1 as [selected] turns on, for a surface that is
/// lit while it is the chosen one.
class SelectMark extends StatefulWidget {
  /// Creates the reaction.
  const SelectMark({super.key, required this.selected, required this.builder});

  /// Whether this is the chosen one.
  final bool selected;

  /// Builds the surface for a value from 0 to 1.
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<SelectMark> createState() => _SelectMarkState();
}

class _SelectMarkState extends State<SelectMark> with SingleTickerProviderStateMixin {
  late final SpringController _on = SpringController(vsync: this, value: widget.selected ? 1 : 0);

  @override
  void didUpdateWidget(SelectMark oldWidget) {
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
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _on,
    builder: (context, _) => widget.builder(context, _on.value.clamp(0.0, 1.0)),
  );
}
