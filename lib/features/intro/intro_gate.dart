import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import 'intro_screen.dart';

/// The introduction over the app, and the app once it is done with: the
/// introduction leaves to the left and the app stands behind it.
class IntroGate extends StatefulWidget {
  /// Creates the gate before [child]; [show] is false except at a first
  /// launch.
  const IntroGate({super.key, required this.show, required this.child});

  /// Whether to begin with the introduction.
  final bool show;

  /// The app.
  final Widget child;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> with SingleTickerProviderStateMixin {
  late bool _intro = widget.show;
  bool _leaving = false;
  late final SpringController _out = SpringController(vsync: this, spring: AppSprings.travel);

  void _done() {
    if (_leaving) return;
    unawaited(AppScope.of(context).settings.update((s) => s.copyWith(introSeen: true)));
    final policy = MotionPolicy.of(context);
    if (!policy.allowsSpatial) return setState(() => _intro = false);
    setState(() => _leaving = true);
    _out.animateTo(1, policy: policy).whenComplete(() {
      if (mounted) setState(() => _intro = false);
    });
  }

  @override
  void dispose() {
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: <Widget>[
      // Not built under the introduction, so that it arrives fresh.
      if (!_intro || _leaving) KeyedSubtree(key: const ValueKey<bool>(true), child: widget.child),
      if (_intro)
        AnimatedBuilder(
          key: const ValueKey<bool>(false),
          animation: _out,
          builder: (context, child) => FractionalTranslation(
            translation: Offset(-_out.value.clamp(0.0, 1.0), 0),
            child: child,
          ),
          child: IgnorePointer(
            ignoring: _leaving,
            child: IntroScreen(onDone: _done),
          ),
        ),
    ],
  );
}
