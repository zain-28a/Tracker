import 'dart:math' as math;

import 'package:flutter/physics.dart';

/// Spring tokens: table 1 of the interaction report, mass 1.
///
/// Every moving thing in the app is driven by one of these, so a motion can
/// always be interrupted and retargeted from its current value and velocity.
/// Rules that go with them: never bounce above 0.4; bounce 0.15 to 0.25 only
/// after releasing a gesture that carries momentum; anything that reports a
/// value (data marks, wheels) uses bounce 0. Never tie logic to a spring
/// settling: use the perceptual duration or a threshold crossing.
abstract final class AppSprings {
  /// A press going down on tiles and buttons. 0.20 s, no bounce.
  static final SpringDescription press = _spring(200, 0);

  /// Release after a press, switches, chips. 0.30 s, bounce 0.15.
  static final SpringDescription release = _spring(300, 0.15);

  /// Lists, small changes, icon morphs. 0.35 s, no bounce.
  static final SpringDescription snappy = _spring(350, 0);

  /// The default for things that change in place: a tile expanding, a fill.
  /// 0.50 s, no bounce.
  static final SpringDescription smooth = _spring(500, 0);

  /// Pages, the main screens side by side, and sheets, by tap or by finger
  /// (owner decision 59). 0.36 s and a hair under critical damping: it arrives
  /// without a slow tail, and swings past by less than half a pixel. Run it
  /// with a rest of half a pixel; see `SettlingSpring`.
  static final SpringDescription travel = _spring(360, 0.08);

  /// A card released from a drag with speed. 0.50 s, bounce 0.15.
  static final SpringDescription gesture = _spring(500, 0.15);

  /// Rare celebratory moments only. 0.45 s, bounce 0.25.
  static final SpringDescription playful = _spring(450, 0.25);

  /// A value that follows the finger with light smoothing. 0.15 s, bounce 0.14.
  static final SpringDescription interactive = _spring(150, 0.14);

  /// Colour, opacity and glass tint. Never overshoots. Stiffness 1600, damping 80.
  static const SpringDescription effects = SpringDescription(mass: 1, stiffness: 1600, damping: 80);

  /// Timeline camera moves between levels. 0.70 s, no bounce.
  static final SpringDescription slow = _spring(700, 0);

  /// Smoothing of the device tilt vector. Stiffness 120, damping 22.
  static const SpringDescription tilt = SpringDescription(mass: 1, stiffness: 120, damping: 22);

  /// A copy of [spring] with the same pace and no overshoot (critically
  /// damped). Reduced motion uses this for springs that would bounce.
  static SpringDescription withoutBounce(SpringDescription spring) {
    final critical = 2 * math.sqrt(spring.mass * spring.stiffness);
    if (spring.damping >= critical) return spring;
    return SpringDescription(mass: spring.mass, stiffness: spring.stiffness, damping: critical);
  }

  static SpringDescription _spring(int milliseconds, double bounce) =>
      SpringDescription.withDurationAndBounce(
        duration: Duration(milliseconds: milliseconds),
        bounce: bounce,
      );
}

/// Duration tokens for the few motions that are timed rather than sprung.
abstract final class AppDurations {
  /// The shortest motion that still carries position: 100 ms.
  static const Duration instant = Duration(milliseconds: 100);

  /// A dialog entering, edit badges appearing, the grid reflowing: 150 ms.
  static const Duration fast = Duration(milliseconds: 150);

  /// A dialog or menu leaving, half its entrance: 75 ms.
  static const Duration exit = Duration(milliseconds: 75);

  /// A cross-fade or a small change: 200 ms.
  static const Duration base = Duration(milliseconds: 200);

  /// A wheel row settling after a tap, a dragged sheet settling: 300 ms.
  static const Duration medium = Duration(milliseconds: 300);

  /// About how long a page is on the move with [AppSprings.travel]: 360 ms.
  static const Duration travel = Duration(milliseconds: 360);

  /// A list scrolling back to its top: 500 ms.
  static const Duration page = Duration(milliseconds: 500);

  /// Digits rolling to a new value: 650 ms, no overshoot.
  static const Duration roll = Duration(milliseconds: 650);

  /// A chart line drawing in, once per visit: 750 ms.
  static const Duration chartDraw = Duration(milliseconds: 750);

  /// A number or chart fading to its final state under reduced motion: 150 ms.
  static const Duration reducedFade = Duration(milliseconds: 150);
}
