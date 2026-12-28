import 'package:flutter/widgets.dart';

import 'app_springs.dart';

/// How much motion the app shows.
enum MotionLevel {
  /// Everything: springs with overshoot, scale, parallax, loops.
  full,

  /// Reduce Motion on iOS, or the user's own setting. Position changes become
  /// short fades, springs lose their overshoot, loops hold still.
  reduced,

  /// The system has animations switched off. Changes jump to their end state.
  minimal,
}

/// The user's motion setting inside the app.
///
/// It exists because Android has no "reduce" level that Flutter can read:
/// only "remove animations".
enum MotionPreference {
  /// Follow the device.
  system,

  /// Ask for reduced motion even when the device does not.
  reduced,
}

/// The one place that decides how a motion plays.
///
/// Every animated widget asks the policy instead of reading [MediaQuery]
/// itself: `MotionPolicy.of(context)`. The app root resolves the level once,
/// from the device and the user's setting, and provides it through
/// [MotionPolicyScope].
///
/// Haptics, colour changes and check states are not motion: they play at
/// every level.
@immutable
class MotionPolicy {
  /// Creates a policy at [level].
  const MotionPolicy(this.level);

  /// The policy with all motion.
  static const MotionPolicy full = MotionPolicy(MotionLevel.full);

  /// The policy for reduced motion.
  static const MotionPolicy reduced = MotionPolicy(MotionLevel.reduced);

  /// The policy for no motion.
  static const MotionPolicy minimal = MotionPolicy(MotionLevel.minimal);

  /// The resolved level.
  final MotionLevel level;

  /// Resolves the level from its three sources.
  ///
  /// [disableAnimations] is `MediaQuery.disableAnimations` ("remove
  /// animations" on Android). [platformReduceMotion] is the platform's
  /// Reduce Motion flag, which only iOS reports on this Flutter version.
  static MotionLevel resolve({
    required bool disableAnimations,
    required bool platformReduceMotion,
    required MotionPreference preference,
  }) {
    if (disableAnimations) return MotionLevel.minimal;
    if (platformReduceMotion || preference == MotionPreference.reduced) {
      return MotionLevel.reduced;
    }
    return MotionLevel.full;
  }

  /// Resolves the level for [context] from the device and [preference].
  static MotionLevel resolveFor(
    BuildContext context, {
    MotionPreference preference = MotionPreference.system,
  }) {
    final features = View.maybeOf(context)?.platformDispatcher.accessibilityFeatures;
    return resolve(
      disableAnimations: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
      platformReduceMotion: features?.reduceMotion ?? false,
      preference: preference,
    );
  }

  /// The policy for [context]: the nearest [MotionPolicyScope], or one
  /// resolved from the device alone when there is no scope above.
  static MotionPolicy of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MotionPolicyScope>();
    return scope?.policy ?? MotionPolicy(resolveFor(context));
  }

  /// True at [MotionLevel.full].
  bool get isFull => level == MotionLevel.full;

  /// True at [MotionLevel.reduced].
  bool get isReduced => level == MotionLevel.reduced;

  /// True at [MotionLevel.minimal].
  bool get isMinimal => level == MotionLevel.minimal;

  /// Whether anything may animate at all. False at minimal: jump to the end.
  bool get animates => !isMinimal;

  /// Whether things may move, scale or overshoot. Full only; otherwise use a
  /// fade or a brightness change.
  bool get allowsSpatial => isFull;

  /// Whether repeating effects (shimmer, breathing glow) may run. Full only;
  /// at reduced they hold one static frame, at minimal they are off.
  bool get allowsLoops => isFull;

  /// Whether parallax, device tilt and glass stretch are on. Full only.
  bool get allowsParallax => isFull;

  /// Whether a looping effect should still draw its resting frame.
  bool get showsStaticLoopFrame => !isMinimal;

  /// The spring to use in place of [spring]: unchanged at full, without
  /// overshoot at reduced, and `null` at minimal, which means jump.
  SpringDescription? spring(SpringDescription spring) => switch (level) {
    MotionLevel.full => spring,
    MotionLevel.reduced => AppSprings.withoutBounce(spring),
    MotionLevel.minimal => null,
  };

  /// The duration to use in place of [duration].
  ///
  /// Full keeps it. Reduced uses [reduced] when given (the length of the fade
  /// that replaces the motion), else keeps it. Minimal returns
  /// [Duration.zero]: never shorten twice into a flash, jump instead.
  Duration duration(Duration duration, {Duration? reduced}) => switch (level) {
    MotionLevel.full => duration,
    MotionLevel.reduced => reduced ?? duration,
    MotionLevel.minimal => Duration.zero,
  };

  @override
  bool operator ==(Object other) => other is MotionPolicy && other.level == level;

  @override
  int get hashCode => level.hashCode;

  @override
  String toString() => 'MotionPolicy(${level.name})';
}

/// Provides a resolved [MotionPolicy] to the widgets below it.
class MotionPolicyScope extends InheritedWidget {
  /// Provides [policy] to [child].
  const MotionPolicyScope({super.key, required this.policy, required super.child});

  /// The policy the subtree follows.
  final MotionPolicy policy;

  @override
  bool updateShouldNotify(MotionPolicyScope oldWidget) => policy != oldWidget.policy;
}

/// Resolves the policy from the device and [preference], provides it, and
/// keeps it current when the device's accessibility settings change.
class MotionPolicyResolver extends StatelessWidget {
  /// Resolves for [child] with the user's [preference].
  const MotionPolicyResolver({super.key, required this.preference, required this.child});

  /// The user's motion setting.
  final MotionPreference preference;

  /// The subtree that reads the policy.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // MediaQuery rebuilds this widget when accessibility features change.
    MediaQuery.maybeOf(context);
    return MotionPolicyScope(
      policy: MotionPolicy(MotionPolicy.resolveFor(context, preference: preference)),
      child: child,
    );
  }
}
