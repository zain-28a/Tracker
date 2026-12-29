# core/motion

Motion tokens and the shared interaction primitives. Everything that moves uses these.

- `app_springs.dart`
  - `AppSprings`: the spring tokens of table 1 (`press`, `release`, `snappy`, `smooth`, `gesture`,
    `playful`, `interactive`, `effects`, `slow`, `tilt`) and `withoutBounce`;
    `travel` is the one of pages, main screens and sheets (owner decision 59).
  - `AppDurations`: `instant`, `fast`, `exit`, `base`, `medium`, `travel`, `page`, `roll`, `chartDraw`,
    `reducedFade`.
- `app_curves.dart`
  - `AppCurves`: `standard`, `enter`, `exit`, `page`, and the content-swap intervals.
  - `AppStagger`: `itemDelay(index)`, `barInterval(index, count)`, `barEntrance(count)`.
- `motion_policy.dart`
  - `MotionLevel` (full, reduced, minimal) and `MotionPreference` (the user's setting).
  - `MotionPolicy`: `MotionPolicy.of(context)`, then `spring()`, `duration()`, `allowsSpatial`,
    `allowsLoops`, `allowsParallax`, `animates`.
  - `MotionPolicyScope` and `MotionPolicyResolver`: how the app root provides the policy.
- `spring_controller.dart`
  - `SpringController`: a listenable value; `animateTo` retargets with the current velocity.
- `settling_spring.dart`
  - `SettlingSpring`: a spring without a slow tail; `animateTo(restWithin:)` uses it.
- `pressable.dart`
  - `Pressable`: the press response, feedback, semantics, keyboard and mouse support of every
    tappable control.

Rules

- Springs, not durations, for anything that moves. Retarget, never restart from zero.
- Ask `MotionPolicy` before animating. At minimal, jump to the end state. Loops stop below full.
- Never animate font size. Never animate Arabic text letter by letter.
- Horizontal offsets written by hand are multiplied by `dirSign(context)` unless the widget is
  geometry that always runs left to right (see `lib/core/direction.dart`).
