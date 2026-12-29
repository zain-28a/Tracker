import 'package:flutter/widgets.dart';

import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';

/// Opens and closes [child] in place on a spring that can be turned round at
/// any moment. Closed content is not built.
class Expandable extends StatefulWidget {
  /// Creates an expandable. [header] is told how far open it is, 0 to 1.
  const Expandable({super.key, required this.open, required this.header, required this.child});

  /// Whether the content shows.
  final bool open;

  /// Builds the part that is always there.
  final Widget Function(BuildContext context, Animation<double> openness) header;

  /// The content.
  final Widget child;

  @override
  State<Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<Expandable> with SingleTickerProviderStateMixin {
  late final SpringController _open = SpringController(
    vsync: this,
    value: widget.open ? 1 : 0,
    spring: AppSprings.snappy,
  );

  @override
  void didUpdateWidget(Expandable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open == widget.open) return;
    final policy = MotionPolicy.of(context);
    final target = widget.open ? 1.0 : 0.0;
    // Without spatial motion the rows take their place at once.
    policy.allowsSpatial ? _open.animateTo(target, policy: policy) : _open.jumpTo(target);
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      widget.header(context, _open.opacity),
      AnimatedBuilder(
        animation: _open,
        builder: (context, child) {
          final t = _open.value.clamp(0.0, 1.0);
          // A spring comes to rest within a tolerance of its target.
          if (t < 0.001 && !widget.open) return const SizedBox.shrink();
          return ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: t,
              child: Opacity(opacity: t, child: child),
            ),
          );
        },
        child: widget.child,
      ),
    ],
  );
}
