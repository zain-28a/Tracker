import 'package:flutter/widgets.dart';

import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';

/// Opens room for a tile that comes and goes, and closes it again.
///
/// Pass `null` as [child] to close; the last child stays visible while the
/// gap closes. What is there at the first build is simply there.
class SpringReveal extends StatefulWidget {
  /// Creates a reveal.
  const SpringReveal({super.key, required this.child});

  /// The tile, or `null` for none.
  final Widget? child;

  @override
  State<SpringReveal> createState() => _SpringRevealState();
}

class _SpringRevealState extends State<SpringReveal> with SingleTickerProviderStateMixin {
  late final SpringController _open = SpringController(
    vsync: this,
    value: widget.child == null ? 0 : 1,
  );
  late Widget? _shown = widget.child;

  @override
  void didUpdateWidget(SpringReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _shown = widget.child ?? _shown;
    final target = widget.child == null ? 0.0 : 1.0;
    if (_open.target == target) return;
    final policy = MotionPolicy.of(context);
    _open.animateTo(
      target,
      spring: policy.allowsSpatial ? AppSprings.smooth : AppSprings.effects,
      policy: policy,
    );
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spatial = MotionPolicy.of(context).allowsSpatial;
    return AnimatedBuilder(
      animation: _open,
      builder: (context, _) {
        // A spring stops within a hair of its target; land on it exactly.
        final t = _open.isAnimating ? _open.value.clamp(0.0, 1.0) : _open.target;
        if (t == 0 && widget.child == null) return const SizedBox(width: double.infinity);
        final still = t == 1;
        return IgnorePointer(
          ignoring: widget.child == null,
          child: ClipRect(
            // Unclipped at rest, so that the light under the tile shows.
            clipBehavior: still ? Clip.none : Clip.hardEdge,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: spatial ? t : 1,
              child: Opacity(opacity: t, child: _shown),
            ),
          ),
        );
      },
    );
  }
}
