import 'package:flutter/widgets.dart';

import '../../../../core/motion/app_springs.dart';
import '../../../../core/motion/motion_policy.dart';
import '../../../../core/motion/spring_controller.dart';

/// Opens and closes a part of a form in place, on a spring that can turn
/// round halfway. Give it `null` to close it: the last child stays visible on
/// its way out and is then dropped.
class Reveal extends StatefulWidget {
  /// Shows [child], or nothing when it is `null`.
  const Reveal({super.key, required this.child});

  /// The part to show.
  final Widget? child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final SpringController _open = SpringController(
    vsync: this,
    value: widget.child == null ? 0 : 1,
    spring: AppSprings.snappy,
  )..addListener(_dropWhenClosed);
  Widget? _last;

  void _dropWhenClosed() {
    if (widget.child == null && _last != null && _open.value <= 0.001 && !_open.isAnimating) {
      setState(() => _last = null);
    }
  }

  @override
  void initState() {
    super.initState();
    _last = widget.child;
  }

  @override
  void didUpdateWidget(Reveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.child == null ? 0.0 : 1.0;
    if (widget.child != null) _last = widget.child;
    if (_open.target == target) return;
    final policy = MotionPolicy.of(context);
    if (policy.allowsSpatial) {
      _open.animateTo(target).whenCompleteOrCancel(() {
        if (mounted) _dropWhenClosed();
      });
    } else {
      // The room is made at once; only a short fade is left under "reduced".
      _open.jumpTo(target);
      if (target == 0) _last = null;
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = _last;
    if (child == null) return const SizedBox(width: double.infinity);
    final leaving = widget.child == null;
    return AnimatedBuilder(
      animation: _open,
      // Always the same wrappers, so that text fields inside keep their state.
      child: IgnorePointer(
        ignoring: leaving,
        child: ExcludeSemantics(excluding: leaving, child: child),
      ),
      builder: (context, child) {
        final t = _open.value.clamp(0.0, 1.0);
        return ClipRect(
          clipper: t >= 1 ? const _NoClip() : null,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: t,
            child: Opacity(opacity: t, child: child),
          ),
        );
      },
    );
  }
}

/// Lets shadows and focus rings out once the part is fully open.
class _NoClip extends CustomClipper<Rect> {
  const _NoClip();

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(40);

  @override
  bool shouldReclip(_NoClip oldClipper) => false;
}
