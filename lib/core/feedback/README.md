# core/feedback

Haptic feedback, and the place where sounds will plug in.

- `feedback_service.dart`: the contract widgets use.
  - `FeedbackToken`: the event vocabulary (table 2 of the interaction report).
  - `HapticsLevel`: the user's setting, off / light / full.
  - `FeedbackService`: `play(token, {intensity})`.
  - `NoopFeedbackService`: plays nothing.
  - `FeedbackScope`: gives the service to widgets; `FeedbackScope.of(context)` never fails.
- `platform_feedback_service.dart`: `PlatformFeedbackService`, the real one. Applies the setting
  and the rate limit, then calls the engine and the sound hook.
- `haptic_engine.dart`: how a token feels on each platform. `AndroidHapticEngine` (Kotlin channel),
  `IosHapticEngine` (Flutter's `HapticFeedback`), `SilentHapticEngine` (web and desktops).
- `haptic_capability.dart`: `HapticTier` and `HapticCapability`, for the settings screen.
- `feedback_rate_limiter.dart`: spaces out `tick`, `scrubTick` and `resist`.
- `feedback_sounds.dart`: the sound hook. Nothing plays yet.

The Android vocabulary lives in `android/app/src/main/kotlin/com/disciline/disciline/feedback/`.
A token added to the Dart enum must be added there and to `IosHapticEngine`; the compiler and a
test enforce both.

Rules: one token per visible event, played in the frame where the change lands, from the
animation's own listener and never from `Future.delayed`. `Pressable` plays its token for you.
