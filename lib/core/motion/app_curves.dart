import 'package:flutter/animation.dart';

/// Curve tokens for timed motions. Springs are preferred; these serve fades,
/// page pushes and drawn-in charts.
abstract final class AppCurves {
  /// Motion that starts and ends on screen: cubic (0.2, 0, 0, 1).
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  /// Something entering: cubic (0.05, 0.7, 0.1, 1).
  static const Curve enter = Cubic(0.05, 0.7, 0.1, 1);

  /// Something leaving: cubic (0.3, 0, 0.8, 0.15).
  static const Curve exit = Cubic(0.3, 0, 0.8, 0.15);

  /// An iOS-style page push over [AppDurations.page].
  static const Curve page = Curves.fastEaseInToSlowEaseOut;

  /// A figure rolling to its new value: an ease-out that lands without passing
  /// it, over [AppDurations.roll].
  static const Curve roll = Curves.easeOutCubic;

  /// Content swap: the outgoing content fades over the first 30%.
  static const Interval swapOut = Interval(0, 0.3);

  /// Content swap: the incoming content fades over the remaining 70%.
  static const Interval swapIn = Interval(0.3, 1);

  /// Content swap: how far the content slides, in logical pixels.
  static const double swapSlide = 30;
}

/// Stagger rules for first appearances.
///
/// A stagger plays the first time a board appears, never on every return.
abstract final class AppStagger {
  /// Delay between two sibling items.
  static const Duration item = Duration(milliseconds: 40);

  /// Items after this many enter together with the last staggered one.
  static const int maxItems = 8;

  /// The longest any item waits.
  static const Duration maxItemDelay = Duration(milliseconds: 280);

  /// Delay between two chart bars.
  static const Duration bar = Duration(milliseconds: 20);

  /// The longest a full bar entrance may take, delays included.
  static const Duration maxBarEntrance = Duration(milliseconds: 600);

  /// How long item [index] waits before it enters.
  static Duration itemDelay(int index) {
    assert(index >= 0);
    final step = index < maxItems ? index : maxItems - 1;
    final delay = item * step;
    return delay > maxItemDelay ? maxItemDelay : delay;
  }

  /// The slice of one shared controller in which bar [index] of [count] grows.
  ///
  /// Each bar grows for [growFraction] of the whole entrance; the starts are
  /// spread over the rest. Drive every bar from one controller whose duration
  /// is [barEntrance] of the same [count].
  static Interval barInterval(int index, int count, {double growFraction = 0.6}) {
    assert(count > 0 && index >= 0 && index < count);
    assert(growFraction > 0 && growFraction <= 1);
    if (count == 1) return const Interval(0, 1);
    final begin = (1 - growFraction) * index / (count - 1);
    return Interval(begin, begin + growFraction);
  }

  /// The duration of a whole bar entrance for [count] bars: the delays plus
  /// one bar's growth, capped at [maxBarEntrance].
  static Duration barEntrance(int count, {Duration grow = const Duration(milliseconds: 300)}) {
    assert(count > 0);
    final total = bar * (count - 1) + grow;
    return total > maxBarEntrance ? maxBarEntrance : total;
  }
}
