import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/settling_spring.dart';
import 'app_page_transition.dart';
import 'back_gesture.dart';

/// The one route for full screens (owner decision 51).
///
/// A page comes in from the right and leaves to the right, in both languages,
/// on a spring that carries on from wherever the page is. Android's back
/// gesture and the edge swipe on iOS move it directly; see
/// [BackGestureArea]. Nothing fades, unless reduced motion asks for it.
///
/// ```dart
/// Navigator.of(context).push(AppPageRoute<void>(builder: (_) => const SomeScreen()));
/// ```
class AppPageRoute<T> extends MaterialPageRoute<T> {
  /// Creates the route.
  AppPageRoute({required super.builder, super.settings});

  /// The speed of the finger that let go, in pages per second toward the page
  /// being in place; handed to the next spring.
  double _velocity = 0;

  double? _lastProgress;
  Duration _lastTime = Duration.zero;

  /// The policy of the app around the navigator. Read without depending on it:
  /// routes ask at the moment they move.
  MotionPolicy get _policy {
    final context = navigator?.context;
    if (context == null) return MotionPolicy.full;
    return context.getInheritedWidgetOfExactType<MotionPolicyScope>()?.policy ??
        MotionPolicy(MotionPolicy.resolveFor(context));
  }

  @override
  Duration get transitionDuration =>
      _policy.duration(AppDurations.travel, reduced: AppDurations.reducedFade);

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  /// A spring from the present position, so that a page caught half way turns
  /// round without a jump. Reduced motion fades over [transitionDuration].
  @override
  Simulation? createSimulation({required bool forward}) {
    final from = controller?.value;
    final velocity = _velocity;
    _velocity = 0;
    if (from == null || !_policy.allowsSpatial) return null;
    final width = MediaQuery.maybeSizeOf(navigator!.context)?.width ?? 400;
    return SettlingSpring(
      AppSprings.travel,
      from,
      forward ? 1 : 0,
      velocity,
      restWithin: 0.5 / width,
    );
  }

  // The back gesture. Progress runs as the route's animation does: 1 with the
  // page in place, 0 with the page gone.

  @override
  void handleStartBackGesture({double progress = 0}) {
    _velocity = 0;
    _lastProgress = null;
    super.handleStartBackGesture(progress: progress);
    _track(progress);
  }

  @override
  void handleUpdateBackGestureProgress({required double progress}) {
    super.handleUpdateBackGestureProgress(progress: progress);
    _track(progress);
  }

  @override
  void handleCommitBackGesture() => _release(() => navigator?.pop());

  @override
  void handleCancelBackGesture() => _release(() {
    final back = createSimulation(forward: true);
    back == null ? controller?.forward() : controller?.animateWith(back);
  });

  void _track(double progress) {
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final last = _lastProgress;
    final seconds = (now - _lastTime).inMicroseconds / Duration.microsecondsPerSecond;
    if (last != null && seconds > 0) {
      // After a pause the finger was standing still.
      _velocity = seconds > 0.1 ? 0 : ((progress - last) / seconds).clamp(-6.0, 6.0);
    }
    if (last == null || seconds > 0) {
      _lastProgress = progress;
      _lastTime = now;
    }
  }

  /// Lets the page go with [settle] and tells the navigator that the gesture
  /// is over once the page has come to rest.
  ///
  /// The framework's own version restarts the exit from the page's resting
  /// place, which would throw it back under the finger.
  void _release(VoidCallback settle) {
    final navigator = this.navigator;
    if (isCurrent) settle();
    final controller = this.controller;
    if (controller == null || !controller.isAnimating) {
      navigator?.didStopUserGesture();
      return;
    }
    late final AnimationStatusListener stop;
    stop = (status) {
      if (status.isAnimating) return;
      controller.removeStatusListener(stop);
      navigator?.didStopUserGesture();
    };
    controller.addStatusListener(stop);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => BackGestureArea(
    route: this,
    child: AppPageTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      child: child,
    ),
  );
}

/// The movement of [AppPageRoute] for every other page route, the first screen
/// of the app included: it gives way to the left as a page comes in over it.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  /// Creates the builder.
  const AppPageTransitionsBuilder();

  /// The theme that uses it on every platform.
  static final PageTransitionsTheme theme = PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      for (final platform in TargetPlatform.values) platform: const AppPageTransitionsBuilder(),
    },
  );

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      AppPageTransition(animation: animation, secondaryAnimation: secondaryAnimation, child: child);
}
