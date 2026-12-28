import 'package:flutter/widgets.dart';

/// The vocabulary of feedback events, from table 2 of the interaction report.
///
/// A token names what happened, never how it feels: the service decides the
/// haptic (and later the sound) for the device it runs on. One event plays one
/// token, in the frame where the visible change lands. Only [tick] and
/// [scrubTick] may play more than once a second.
enum FeedbackToken {
  /// A wheel row or a stepper step.
  tick,

  /// Crossing a data point while scrubbing a chart, or a zoom level.
  scrubTick,

  /// Choosing a tab, a chip or a segment.
  selection,

  /// A switch or a check turning on.
  toggleOn,

  /// A switch or a check turning off.
  toggleOff,

  /// The primary white button going down.
  press,

  /// A long press that opens a context menu or lifts a tile.
  longPress,

  /// Picking an item up to reorder it.
  dragStart,

  /// A dragged item crossing a slot, or a sheet reaching a detent.
  dragSnap,

  /// Dropping a dragged item in place.
  dragDrop,

  /// Pulling past a limit toward a threshold. Played repeatedly with a rising
  /// intensity.
  resist,

  /// A swipe or pull crossing the point where releasing commits the action.
  thresholdArm,

  /// Moving back under that point.
  thresholdDisarm,

  /// A timer starting.
  timerStart,

  /// A timer stopping.
  timerStop,

  /// An entry saved or a task completed.
  success,

  /// A soft limit, or a destructive action asking to be confirmed.
  warning,

  /// Input that was rejected.
  error,

  /// A goal or streak milestone. Rare.
  milestone,

  /// A major achievement. Very rare.
  celebrate,
}

/// How much haptic feedback the user wants.
enum HapticsLevel {
  /// No haptics at all.
  off,

  /// Outcomes and long presses only, at a lower strength.
  light,

  /// The full vocabulary.
  full,
}

/// Plays feedback for interaction events.
///
/// Widgets never call the platform's haptics directly; they play a
/// [FeedbackToken] through this service, which they get from
/// [FeedbackScope.of] or from `AppScope.of(context).feedback`.
abstract interface class FeedbackService {
  /// Plays [token].
  ///
  /// [intensity], from 0 to 1, scales tokens that vary continuously
  /// (such as [FeedbackToken.resist]); other tokens ignore it.
  void play(FeedbackToken token, {double intensity = 1});
}

/// A [FeedbackService] that plays nothing. Used in tests and until the
/// platform service is ready.
class NoopFeedbackService implements FeedbackService {
  /// Creates the silent service.
  const NoopFeedbackService();

  @override
  void play(FeedbackToken token, {double intensity = 1}) {}
}

/// Makes a [FeedbackService] available to the widgets below it.
///
/// The app root places one (see `AppScope`). Shared widgets in `lib/core`
/// read it from here so they do not depend on the app layer.
class FeedbackScope extends InheritedWidget {
  /// Provides [service] to [child].
  const FeedbackScope({super.key, required this.service, required super.child});

  /// The service the subtree plays feedback through.
  final FeedbackService service;

  /// The nearest service, or a silent one when there is no scope above.
  static FeedbackService of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FeedbackScope>()?.service ??
      const NoopFeedbackService();

  @override
  bool updateShouldNotify(FeedbackScope oldWidget) => service != oldWidget.service;
}
