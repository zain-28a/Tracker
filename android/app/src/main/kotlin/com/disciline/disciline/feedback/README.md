# feedback

The Android side of `lib/core/feedback`, over the channel `disciline/feedback`.

- `FeedbackPlugin.kt`: the channel (`capability`, `play`). Registered by `MainActivity`.
- `HapticPlayer.kt`: detects the device tier once and plays a token through the right route.
- `HapticVocabulary.kt`: table 2 of the interaction report as data: the primitives, scales and
  gaps of the rich route, and the constants with their API level fallbacks for the clear route.

| Tier | Device | Route |
| --- | --- | --- |
| `rich` (A) | API 31+, amplitude control, all eight primitives | `VibrationEffect.Composition` |
| `clear` (B) | amplitude control, not every primitive | `View.performHapticFeedback`; predefined effects on API 29 where the constant is API 30 |
| `reduced` (C) | no amplitude control | the clear route, for `success`, `error`, `longPress` and `thresholdArm` only |
| `none` | no motor | nothing |

Nothing plays when the system's touch feedback setting is off. `createOneShot` is never used: it
buzzes. The scales and gaps are starting points to tune on real Redmi and Galaxy phones.
