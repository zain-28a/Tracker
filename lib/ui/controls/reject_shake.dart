import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/motion/motion_policy.dart';

/// Fires when an input was refused.
class RejectSignal extends ChangeNotifier {
  /// Announces a refusal to every [RejectShake] listening.
  void reject() => notifyListeners();
}

/// Shakes its child sideways, 6 px at most, when [signal] fires.
///
/// The matching haptic is played by whoever refuses the input. With reduced
/// motion the child stays still and the haptic speaks alone.
class RejectShake extends StatefulWidget {
  /// Shakes [child] on [signal].
  const RejectShake({super.key, required this.signal, required this.child});

  /// What to listen to.
  final Listenable signal;

  /// The value that was refused.
  final Widget child;

  /// How far the child travels.
  static const double travel = 6;

  @override
  State<RejectShake> createState() => _RejectShakeState();
}

class _RejectShakeState extends State<RejectShake> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: 1,
  );

  void _start() {
    if (mounted && MotionPolicy.of(context).allowsSpatial) _shake.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    widget.signal.addListener(_start);
  }

  @override
  void didUpdateWidget(RejectShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signal == widget.signal) return;
    oldWidget.signal.removeListener(_start);
    widget.signal.addListener(_start);
  }

  @override
  void dispose() {
    widget.signal.removeListener(_start);
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _shake,
    child: widget.child,
    builder: (context, child) {
      final t = _shake.value;
      // Three swings that die away.
      final dx = RejectShake.travel * math.sin(t * math.pi * 6) * (1 - t);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
  );
}
