import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';

/// Builds a surface that reacts to a press with more than its scale.
///
/// [press] rests at 0 and reaches 1 when pressed; hand it to a painter as its
/// `repaint` listenable. Pass [onPressedChanged] to the `Pressable`.
typedef PressReactionBuilder = Widget Function(
  BuildContext context,
  ValueListenable<double> press,
  ValueChanged<bool> onPressedChanged,
);

/// Owns the sprung press value behind lit surfaces: tiles dim their rim,
/// white buttons sink onto their edge, rows light up.
///
/// The change of light plays at every motion level; at minimal it jumps.
class PressReaction extends StatefulWidget {
  /// Creates a press reaction around what [builder] returns.
  const PressReaction({super.key, required this.builder});

  /// Builds the surface.
  final PressReactionBuilder builder;

  @override
  State<PressReaction> createState() => _PressReactionState();
}

class _PressReactionState extends State<PressReaction> with SingleTickerProviderStateMixin {
  late final SpringController _press = SpringController(vsync: this);
  MotionPolicy _policy = MotionPolicy.full;

  void _handle(bool down) {
    // A control that becomes disabled while held lets go during a build.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _animate(down);
      });
    } else {
      _animate(down);
    }
  }

  void _animate(bool down) => _press.animateTo(
    down ? 1 : 0,
    spring: down ? AppSprings.press : AppSprings.release,
    policy: _policy,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = MotionPolicy.of(context);
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _press, _handle);
}
