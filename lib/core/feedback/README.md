# core/feedback

The contract for haptic (and later sound) feedback. The platform implementation is written
separately and plugs in through `AppServices.feedback`.

- `feedback_service.dart`
  - `FeedbackToken`: the event vocabulary (table 2 of the interaction report).
  - `HapticsLevel`: the user's setting, off / light / full.
  - `FeedbackService`: `play(token, {intensity})`.
  - `NoopFeedbackService`: plays nothing; the default in tests.
  - `FeedbackScope`: gives the service to widgets; `FeedbackScope.of(context)` never fails.

Rules: one token per visible event, played in the frame where the change lands, from the
animation's own listener and never from `Future.delayed`. `Pressable` plays its token for you.
