# Motion foundations: springs, durations, easing, choreography and interruptibility

Research date: 28 December 2026. Target: Flutter 3.47 (Impeller), Android first.

**How to read the source markers**

- **[READ]** = I read the value on the source page or in the source file during this session.
- **[SNIPPET]** = the value comes only from a search-result summary; the source page was not opened (the session network blocks m3.material.io, api.flutter.dev, docs.flutter.dev, nngroup.com and others). Verify before relying on it.
- **[MEMORY]** = widely known value that I could not re-read this session; treat as unconfirmed.
- **[COMPUTED]** = I calculated it from formulas that were [READ] in the Flutter source.

Sites that would need to be allowed in the session network settings to close the remaining gaps: `m3.material.io`, `api.flutter.dev`, `docs.flutter.dev`, `www.nngroup.com`.

---

## 1. What does Apple teach about fluid, interruptible, gesture-driven motion, and which exact parameters does it publish?

### Takeaway
Apple describes motion with two numbers only: how fast (response, later called duration) and how much overshoot (damping, later called bounce). Its rule is to start with no overshoot, add bounce only when the gesture itself carried momentum, and make every animation redirectable at any moment with its current velocity carried over.

### Cited Findings

**WWDC 2018 "Designing Fluid Interfaces" (session 803) [READ, transcript]**

- Springs are described by damping and response, not duration: "We actually like to avoid using duration when we're describing elastic behaviors". Technical names: "damping ratio and frequency response". — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Default advice: "we recommend starting with 100% damping, or no overshoot when you're tuning elastic behaviors." — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Bounce only when the gesture has momentum: Music's tap-to-open Now Playing uses 100% damping because "the tap doesn't have any momentum in the direction of the presentation"; swipe-to-dismiss uses "80% damping to have a little bit of bounce and squish". — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Swipe hysteresis: the distance a touch must move before it counts as a swipe "is usually 10 points in iOS". — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Taps: "the button should highlight immediately when I touch down on it", "we shouldn't confirm the tap until my touch goes up"; dragging out cancels, dragging back in re-highlights. — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Latency: "people are really, really sensitive to latency"; "look for delays everywhere ... Everything needs to respond instantly." A double-tap recogniser delays a single tap "by about half a second", cited as a thing to avoid. — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- One-to-one tracking: "touch and content should move together"; "never use the center of the image as the dragging point" (keep the grab offset). — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Velocity handoff: "when the drag is over, we don't use the last position. We use the history of the touch, to ensure that all the motion is transferred fluidly". — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Redirection: "for iPhone 10, we built a fully redirectable interface"; "I can launch an app and realize, oh, that was the wrong app. And, I can shoot it back home, while I'm launching it." — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Pause detection uses finger acceleration, not a timer: "there's a huge spike in the acceleration of your finger when you pause". — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Momentum projection: the throw target is chosen from an imaginary resting position computed from release velocity and `UIScrollView.DecelerationRate`; "this projection function isn't just useful for positions, you can also use it for scales, or even for rotations." The transcript does not contain the function body. — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Rubber banding is taught as a principle ("softly indicating boundaries of the interface"), with no formula in the transcript. — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)

**Projection formula and deceleration rate [SNIPPET, third-party pages]**

- Projection attributed to the session's slide code: `projected = position + (velocity / 1000) × rate / (1 − rate)`, velocity in points per second, default rate 0.998 (`UIScrollView.DecelerationRate.normal`). — [Gestures in Fluid Interfaces: On Intent and Projection](https://medium.com/ios-os-x-development/gestures-in-fluid-interfaces-on-intent-and-projection-36d158db7395); [Nathan Gitter, Building Fluid Interfaces](https://medium.com/@nathangitter/building-fluid-interfaces-ios-swift-9732bb934bf5)
- With rate 0.998 the factor is 0.998/0.002 = 499 ms: a release at 1000 pt/s projects about 499 pt further. [COMPUTED from the snippet formula]

**Rubber-band formula [SNIPPET, community reverse engineering, not an Apple source]**

- `offset = (1 − 1 / (x × c / d + 1)) × d`, where x = finger distance past the edge, d = view dimension, c = 0.55 for UIScrollView. Equivalent form `(x × d × c) / (d + c × x)`. Credited to Grant Paul; described as the iOS 6-era formula. — [gist: iOS6 rubber-banding formula](https://gist.github.com/originell/6961057); [How UIScrollView works](https://medium.com/@esskeetit/how-uiscrollview-works-e418adc47060)
- One of these articles states the closed form is an approximation of what Apple does, so current iOS may differ. — [How UIScrollView works](https://medium.com/@esskeetit/how-uiscrollview-works-e418adc47060)

**WWDC 2023 "Animate with springs" (session 10158) [READ, transcript and code tab]**

- New parameterisation: "It uses just 2 parameters: duration and bounce." Bounce range "from -1.0 to 1.0". — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Default: "When you're not sure, use a spring with bounce 0, which is also what you get if you don't specify the bounce." — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Feel of bounce values: "A small bounce, like around 15%, doesn't feel very bouncy yet, but the long tail feels a little more brisk"; "for larger bounce values like 30%, you do start to feel some noticeable bounciness"; "be cautious about using values higher than around 0.4, since they may feel too exaggerated for a UI element." — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Duration is perceptual, not settling: "a perceptual duration that is chosen to be predictable"; settling duration "can be a bit unpredictable" and "you shouldn't wait for the settling duration for user-facing changes." — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Retargeting: "a spring animation uses the velocity it had when it was retargeted as the initial velocity towards its new destination." SwiftUI "will now automatically track velocities any time a gesture is changing properties". — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Conversion shown in the session: `mass = 1`, `stiffness = (2π ÷ duration)^2`. The damping lines on the page read `damping = 1 - 4π × bounce ÷ duration` (bounce ≥ 0) and `damping = 4π ÷ (duration + 4π × bounce)` (bounce < 0). — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/). The damping lines as printed are not dimensionally consistent with the Flutter implementation, which uses `4π(1 − bounce)/duration`; see question 3.
- Example values used in the session: `.spring(duration: 0.5)`, `.spring(duration: 0.5, bounce: 0.15)`, `.spring(duration: 0.5, bounce: 0.3)`, `.spring(duration: 0.6, bounce: 0.2)`, `.snappy(duration: 0.4)`, `.snappy(extraBounce: 0.1)`. — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- UIKit and Core Animation got the same parameters: `UIView.animate(duration: 0.6, bounce: 0.2) { }` and `CASpringAnimation(perceptualDuration: 0.6, bounce: 0.2)`. — [WWDC23 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)

**SwiftUI presets**

- `.snappy` is documented only in words: "A spring animation with a predefined duration and small amount of bounce that feels more snappy." No numbers on the documentation page. [READ] — [SwiftUI Animation.snappy](https://developer.apple.com/documentation/swiftui/animation/snappy.md)
- `.smooth` = no bounce, `.snappy` = small bounce, `.bouncy` = higher bounce; `.snappy` default duration 0.5 with extraBounce 0.0. [SNIPPET; since confirmed on Apple's pages in the verification pass: `smooth/snappy/bouncy(duration: 0.5, extraBounce: 0.0)` with base bounce 0, 0.15 and 0.3] — [exodeui explainer](https://www.exodeui.com/questions/how-do-spring-animations-work-in-swiftui/); [nilcoalescing: Animation timing in SwiftUI](https://nilcoalescing.com/blog/AnimationTimingInSwiftUI/)
- Legacy defaults: `.spring(response: 0.5, dampingFraction: 0.825, blendDuration: 0)` (corrected in the verification pass: Apple's current documentation page declares `response: Double = 0.5`; the 0.55 figure comes from the third-party pages below and older SDK listings) and `.interactiveSpring(response: 0.15, dampingFraction: 0.86, blendDuration: 0.25)`. [SNIPPET] — [GetStream swiftui-spring-animations](https://github.com/GetStream/swiftui-spring-animations); [Learning SwiftUI Spring Animations](https://medium.com/@amosgyamfi/learning-swiftui-spring-animations-the-basics-and-beyond-4fb032212487)
- `interpolatingSpring(duration:bounce:initialVelocity:)` defaults to duration 0.5, bounce 0. [SNIPPET of Apple documentation] — [Apple docs](https://developer.apple.com/documentation/swiftui/animation/interpolatingspring(duration:bounce:initialvelocity:).md)

**What Flutter's own Cupertino code measured from iOS [READ, Flutter source]**

- iOS dialog and action-sheet spring, taken "by examining the properties of `CASpringAnimation` in Xcode": stiffness 522.35, damping 45.7099552, mass 1 (critically damped); "The iOS spring animation duration is 0.404 seconds". — [flutter cupertino/route.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/route.dart)
- iOS page push: 500 ms with `Curves.fastEaseInToSlowEaseOut` (reverse: the flipped curve); dropped back-swipe completion 350 ms; modal popup 335 ms; back-gesture edge width 20 px; back-swipe commits at 1.0 screen widths per second. — [flutter cupertino/route.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/route.dart)
- iOS 18 sheet: 500 ms transition, background page scales down by 0.0835 (to 0.9165), top gap ratio 0.08, dismiss fling threshold 2.0 screen heights per second, dropped-drag settle 300 ms; values "eyeballed from a comparison against a simulator running iOS 18.0". — [flutter cupertino/sheet.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/sheet.dart)

### Inferences
- The 2018 "response" and the 2023 "duration" are the same quantity (the undamped period), and "damping fraction" = 1 − bounce for bounce ≥ 0. This follows from the session formula `stiffness = (2π ÷ duration)^2` and from Flutter's `bounce` getter (question 3).
- The preset numbers are `.smooth` = (0.5, 0), `.snappy` = (0.5, 0.15), `.bouncy` = (0.5, 0.3). The session's own "small" and "larger" examples are exactly 0.15 and 0.3 at 0.5 s. Corrected in the verification pass: Apple's documentation does print them, on the function pages `smooth(duration:extraBounce:)`, `snappy(duration:extraBounce:)` and `bouncy(duration:extraBounce:)` ("added to the base bounce of 0 / 0.15 / 0.3", duration default 0.5). Confirmed.
- Practical iOS-feel rules for the tracker: (a) taps and programmatic changes use bounce 0; (b) releases from a drag (sheet, tile, timeline fling) may use bounce 0.15–0.25; (c) never exceed 0.4; (d) never gate logic on spring settle, gate it on the perceptual duration or on the value crossing a threshold.
- Projection in Flutter: compute `target = position + v × 0.499` (v in logical px/s) at drag end, pick the snap point nearest to that projected position, then start a spring from the current position with the release velocity. Use it for sheet detents, bento tile reorder drop slots, timeline zoom-level snapping and pager snapping.

### Gaps
- HIG Motion page could not be read (the page body is rendered by script and came back empty). No verbatim HIG guidance is included. [MEMORY, unconfirmed]: the HIG asks for purposeful, brief, cancellable motion, for feedback that follows the gesture, and for honouring Reduce Motion.
- The exact numbers behind `.smooth`, `.snappy`, `.bouncy` were not found on an Apple page. (Closed in the verification pass: they are on the `…(duration:extraBounce:)` pages; see the end of this file.)
- The projection function body and the rubber-band constant 0.55 are not confirmed on an Apple source; both come from community write-ups.
- `UIScrollView.DecelerationRate.fast` = 0.99 is [MEMORY]; only `.normal` = 0.998 appeared in a snippet.
- I found no Apple-published parameters for iOS 26 Liquid Glass motion (morphing, lensing response).

---

## 2. Material 3 Expressive spring tokens and the older M3 duration and easing tokens

### Takeaway
M3 Expressive replaces duration-plus-curve with six springs per scheme: spatial springs (position, size, shape; may overshoot) and effects springs (colour, opacity; never overshoot), each in fast, default and slow. The older 16 duration tokens and 7 easing curves still ship in Flutter as `Durations` and `Easing`.

### Cited Findings

**Spring tokens (damping ratio, stiffness)**

| Token | Standard scheme | Expressive scheme |
|---|---|---|
| Fast spatial | 0.9, 1400 | 0.6, 800 |
| Default spatial | 0.9, 700 | 0.8, 380 |
| Slow spatial | 0.9, 300 | 0.8, 200 |
| Fast effects | 1.0, 3800 | 1.0, 3800 |
| Default effects | 1.0, 1600 | 1.0, 1600 |
| Slow effects | 1.0, 800 | 1.0, 800 |

- Expressive column [READ] in the Compose generated token file `ExpressiveMotionTokens` (version tag 41.1.19). — [androidx ExpressiveMotionTokens.kt](https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/ExpressiveMotionTokens.kt)
- Standard column [READ] in the Material Components for Android motion doc (`motionSpringFastSpatial` 0.9/1400, `motionSpringDefaultSpatial` 0.9/700, `motionSpringSlowSpatial` 0.9/300, effects 1/3800, 1/1600, 1/800). — [MDC-Android Motion.md](https://raw.githubusercontent.com/material-components/material-components-android/master/docs/theming/Motion.md)
- Both columns also [READ] on the `motor` package page, which mirrors them as `MaterialSpringMotion`. — [pub.dev motor](https://pub.dev/packages/motor)
- Usage guidance [READ]: fast = "Spring for small components like switches and buttons."; default = "Spring for animations that partially cover the screen like a bottom sheet or nav drawer."; slow = "Spring for full screen animations." (wording corrected to the source text in the verification pass). "Spatial springs are used for animations that move something on screen" "Effects springs are used to animate properties such as color or opacity." A button that changes shape and colour on press uses fast spatial for the shape and fast effects for the colour. — [MDC-Android Motion.md](https://raw.githubusercontent.com/material-components/material-components-android/master/docs/theming/Motion.md)
- Springs are not time-based: "it is not time that is specified but rather damping and stiffness". [SNIPPET] — [m3.material.io blog: Adding Motion Physics with Jetpack Compose](https://m3.material.io/blog/m3-expressive-motion-theming)
- A third-party Flutter design system uses 380 with damping 0.73 for default spatial; this differs from the official 0.8 and should be ignored. [SNIPPET] — [material_expressive](https://pub.dev/packages/material_expressive)

**Duration tokens [READ in both MDC-Android and Flutter `Durations`]**

| Token | ms | Token | ms |
|---|---|---|---|
| short1 | 50 | long1 | 450 |
| short2 | 100 | long2 | 500 |
| short3 | 150 | long3 | 550 |
| short4 | 200 | long4 | 600 |
| medium1 | 250 | extralong1 | 700 |
| medium2 | 300 | extralong2 | 800 |
| medium3 | 350 | extralong3 | 900 |
| medium4 | 400 | extralong4 | 1000 |

— [MDC-Android Motion.md](https://raw.githubusercontent.com/material-components/material-components-android/master/docs/theming/Motion.md); [flutter material/motion.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/material/motion.dart)

**Easing tokens [READ in both sources]**

| Token (Flutter `Easing.*`) | cubic-bezier | Use |
|---|---|---|
| standard | 0.2, 0, 0, 1 | utility motion that begins and ends on screen |
| standardDecelerate | 0, 0, 0, 1 | utility motion entering the screen |
| standardAccelerate | 0.3, 0, 1, 1 | utility motion leaving the screen |
| emphasized | path-based (two segments, starts `M 0,0 C 0.05,0, 0.133333,0.06, 0.166666,0.4`) | M3-styled, begins and ends on screen |
| emphasizedDecelerate | 0.05, 0.7, 0.1, 1 | M3-styled, entering |
| emphasizedAccelerate | 0.3, 0, 0.8, 0.15 | M3-styled, leaving |
| linear | 0, 0, 1, 1 | non-stylised |
| legacy | 0.4, 0, 0.2, 1 | M2 standard |
| legacyDecelerate | 0, 0, 0.2, 1 | M2 |
| legacyAccelerate | 0.4, 0, 1, 1 | M2 |

— [MDC-Android Motion.md](https://raw.githubusercontent.com/material-components/material-components-android/master/docs/theming/Motion.md); [flutter material/motion.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/material/motion.dart)

### Inferences
- In Apple terms [COMPUTED]: expressive fast spatial ≈ duration 222 ms, bounce 0.4; expressive default spatial ≈ 322 ms, bounce 0.2; expressive slow spatial ≈ 444 ms, bounce 0.2; standard spatial fast/default/slow ≈ 168/237/363 ms at bounce 0.1; effects fast/default/slow ≈ 102/157/222 ms at bounce 0. Material's expressive springs are therefore quicker and bouncier than Apple's 0.5 s presets, and the fast expressive spring sits exactly at Apple's stated "too exaggerated" limit of 0.4.
- For an iOS-feeling app, borrow Material's idea (separate spatial and effects springs; effects never overshoot) but use Apple-style values for the spatial set.

### Gaps
- m3.material.io is blocked, so the official token spec pages were not read; the values above come from Google's own source repositories, which is at least as authoritative for numbers.
- Whether Flutter 3.47's framework exposes an official `MotionScheme`-style spring theme was not confirmed. The `animations` changelog says the package "Migrates to material_ui" (question 6), which indicates Material widgets are moving to a separate package; the state of spring tokens there was not checked.

---

## 3. Converting response/dampingFraction or duration/bounce into mass, stiffness and damping for Flutter

### Takeaway
Flutter already ships the conversion: `SpringDescription.withDurationAndBounce(duration, bounce)`. With mass = 1, stiffness = (2π / duration)² and damping = 4π × (1 − bounce) / duration for bounce > 0.

### Cited Findings

**Flutter source [READ]** — [flutter physics/spring_simulation.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/physics/spring_simulation.dart)

- `SpringDescription({required mass, required stiffness, required damping})`.
- `SpringDescription.withDampingRatio({mass, stiffness, ratio = 1.0})` sets `damping = ratio * 2.0 * math.sqrt(mass * stiffness)`.
- `SpringDescription.withDurationAndBounce({duration = 500 ms, bounce = 0.0})`:
  - `mass = 1.0`
  - `stiffness = (4 * π * π * mass) / durationInSeconds²`
  - `dampingRatio = bounce > 0 ? (1.0 - bounce) : (1 / (bounce + 1))`
  - `damping = dampingRatio * 2.0 * sqrt(mass * stiffness)`
- Reverse getters: `duration = sqrt(4π² × mass / stiffness)`; `bounce = ζ < 1 ? 1 − ζ : 1/ζ − 1` where ζ = damping / (2 × sqrt(mass × stiffness)).
- Regime selection: `damping² − 4 × mass × stiffness` > 0 overdamped, < 0 underdamped, = 0 critical.
- `SpringSimulation(spring, start, end, velocity, {snapToEnd, tolerance})`: "If `snapToEnd` is true, [x] will be set to `end` and [dx] to 0 when [isDone] returns true"; default false. `ScrollSpringSimulation` guarantees the exact end value when done.
- Flutter corrected the underdamped formula in the past (a documented breaking change), so spring constants copied from very old Flutter code may behave differently. [SNIPPET] — [Underdamped spring formula changed](https://docs.flutter.dev/release/breaking-changes/spring-description-underdamped.html)
- `withDurationAndBounce` was added in Flutter PR #164411. [SNIPPET] — [dart monorepo commit](https://dart.googlesource.com/monorepo//+/28c67afbb634bff93acece51805bdfd8e0dc2ef5)

**Formulas (mass m, usually 1)**

| You have | Stiffness k | Damping c |
|---|---|---|
| duration d (s), bounce b ≥ 0 | m × (2π / d)² | 4π × m × (1 − b) / d |
| duration d, bounce b < 0 | m × (2π / d)² | 4π × m / (d × (1 + b)) |
| response r (s), dampingFraction ζ | m × (2π / r)² | 4π × m × ζ / r |
| stiffness k, damping ratio ζ (Material) | k | 2 × ζ × sqrt(k × m) |
| back-conversion | d = 2π × sqrt(m / k) | b = 1 − c / (2 × sqrt(k × m)) |

**Worked table [COMPUTED with the Flutter formulas, mass = 1]**

| Spring | duration / response (s) | bounce | ζ | stiffness | damping |
|---|---|---|---|---|---|
| Apple default `.smooth` | 0.50 | 0 | 1.00 | 157.9 | 25.13 |
| `.snappy` (preset, confirmed) | 0.50 | 0.15 | 0.85 | 157.9 | 21.36 |
| `.bouncy` (preset, confirmed) | 0.50 | 0.30 | 0.70 | 157.9 | 17.59 |
| Legacy `.spring()` (0.5, 0.825; corrected from 0.55) | 0.50 | 0.175 | 0.825 | 157.9 | 20.73 |
| Legacy `.interactiveSpring()` (0.15, 0.86) | 0.15 | 0.14 | 0.86 | 1754.6 | 72.05 |
| WWDC example | 0.60 | 0.20 | 0.80 | 109.7 | 16.76 |
| WWDC example | 0.40 | 0.20 | 0.80 | 246.7 | 25.13 |
| Quick, no bounce | 0.20 | 0 | 1.00 | 987.0 | 62.83 |
| Quick, no bounce | 0.25 | 0 | 1.00 | 631.7 | 50.27 |
| Medium, no bounce | 0.35 | 0 | 1.00 | 322.3 | 35.90 |
| Medium, no bounce | 0.40 | 0 | 1.00 | 246.7 | 31.42 |
| Quick, light bounce | 0.30 | 0.15 | 0.85 | 438.6 | 35.60 |
| Playful | 0.45 | 0.25 | 0.75 | 195.0 | 20.94 |
| Slow, no bounce | 0.70 | 0 | 1.00 | 80.6 | 17.95 |
| iOS dialog spring measured by Flutter | 0.275 | 0 | 1.00 | 522.35 | 45.71 |
| M3 expressive fast spatial | 0.222 | 0.40 | 0.60 | 800 | 33.94 |
| M3 expressive default spatial | 0.322 | 0.20 | 0.80 | 380 | 31.19 |
| M3 expressive slow spatial | 0.444 | 0.20 | 0.80 | 200 | 22.63 |
| M3 standard fast spatial | 0.168 | 0.10 | 0.90 | 1400 | 67.35 |
| M3 standard default spatial | 0.237 | 0.10 | 0.90 | 700 | 47.62 |
| M3 standard slow spatial | 0.363 | 0.10 | 0.90 | 300 | 31.18 |
| M3 effects fast | 0.102 | 0 | 1.00 | 3800 | 123.29 |
| M3 effects default | 0.157 | 0 | 1.00 | 1600 | 80.00 |
| M3 effects slow | 0.222 | 0 | 1.00 | 800 | 56.57 |

### Inferences
- The WWDC23 page prints the damping line as `1 - 4π × bounce ÷ duration`. Flutter's tested implementation gives `4π(1 − bounce)/duration`. The Flutter form is the physically consistent one (ζ = 1 − bounce) and is the one that will run in the app; treat the Apple slide text as a typographical grouping issue. For negative bounce the two sources also differ in form; negative bounce is rarely needed.
- "Perceptual duration" is the undamped period, not the time until rest. A critically damped spring is visually about 99.9% complete near 1.5 × its perceptual duration: Flutter's comment says the iOS dialog spring (perceptual 0.275 s) reaches 0.999 at 0.404 s. Budget choreography on that basis.
- Velocity units: `SpringSimulation` takes velocity in "units of the animated value per second". If the controller runs 0..1 over a pixel distance D, pass `pixelsPerSecond / D`. If you animate pixels directly with an unbounded controller, pass pixels per second unchanged. [MEMORY: this is the method in Flutter's cookbook "Animate a widget using a physics simulation", not re-read this session.]
- Build note: `final sim = SpringSimulation(spring, controller.value, target, velocity); controller.animateWith(sim);` Calling `animateWith` again mid-flight with `controller.value` and `controller.velocity` gives Apple-style retargeting with velocity preserved. Use `AnimationController.unbounded` when overshoot must go beyond 0..1.

### Gaps
- api.flutter.dev is blocked; the constructor documentation text was not read, only the source code on GitHub (master branch, which may be slightly ahead of 3.47).
- I did not verify whether `AnimationController.animateWith` or the simulations scale with the system animator-duration setting on Android.

---

## 4. Durations supported by usability research; when motion hurts

### Takeaway
The research-backed band for interface animation is roughly 100–500 ms, with the shortest duration that does not feel abrupt preferred; animations are "far more often too long than too short". These figures could only be taken from search summaries this session.

### Cited Findings
- "The duration of most animations should be in the range of 100–500 ms, depending on complexity and on how far the element is traveling." [SNIPPET] — [NN/g: Executing UX Animations: Duration and Motion Characteristics](https://www.nngroup.com/articles/animation-duration/)
- "Simple feedback animations, such as showing a checkbox or toggle switch, should be roughly 100 ms". [SNIPPET] — [NN/g animation-duration](https://www.nngroup.com/articles/animation-duration/)
- Larger changes such as a modal: about 200–300 ms; about 400 ms as the upper end for large movements. [SNIPPET; attributed to NN/g by secondary summaries, not seen in NN/g's own excerpt] — [NN/g animation-duration](https://www.nngroup.com/articles/animation-duration/); [aicssanimations duration guide](https://www.aicssanimations.com/guides/ui-animation-duration-guide)
- Exits slightly quicker than entrances (example: popup 300 ms in, 200–250 ms out); ease-out for entering, ease-in for exiting; linear motion looks unnatural. [SNIPPET; the exact figures are attributed to NN/g by a third-party blog] — [aicssanimations duration guide](https://www.aicssanimations.com/guides/ui-animation-duration-guide)
- Platform evidence that matches this band [READ]: Flutter's `FadeScaleTransition` dialog uses 150 ms in and 75 ms out; `OpenContainer` defaults to 300 ms; iOS page push is 500 ms; iOS modal popup 335 ms; press feedback timeout `kPressTimeout` 100 ms; long-press 500 ms; double-tap window 300 ms. — [animations fade_scale_transition.dart](https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/fade_scale_transition.dart); [animations open_container.dart](https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/open_container.dart); [flutter cupertino/route.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/route.dart); [flutter gestures/constants.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/gestures/constants.dart)
- Apple: any latency in response to touch is noticed; feedback must start on touch-down, not after a timer. [READ] — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)

### Inferences
- Token guidance for the tracker: press feedback starts in the same frame as touch-down; micro feedback (toggle, checkbox, chip) about 100–150 ms or a spring with perceptual duration 0.15–0.25 s; tile expand, sheet, menu 250–400 ms (spring 0.35–0.5 s); full-screen or hero transitions 400–500 ms (spring 0.5 s); nothing the user waits for should exceed about 500 ms, and decorative "over the top" flourishes (confetti, number roll-ups, glass shimmer) should run in parallel with, never before, the state change.
- Motion hurts when: it delays the result of a frequent action (timers start/stop, task check-off happen many times a day, so their animations must be the shortest); it cannot be interrupted; it moves large areas for users with vestibular sensitivity; or it drops frames (a janky 400 ms animation is worse than none).
- Frequency rule: the more often an interaction happens, the shorter and subtler its animation. Reserve bounce 0.25–0.3 and long choreography for rare, celebratory moments (goal reached, streak milestone).

### Gaps
- nngroup.com is blocked; no NN/g figure was read on the source page.
- Doherty threshold: [MEMORY, unconfirmed this session] Doherty and Thadani (IBM, 1982) argued productivity rises sharply when system response is under 400 ms. No source was fetched.
- Response-time limits: [MEMORY, unconfirmed this session] the classic limits are about 0.1 s (feels instantaneous), 1 s (flow of thought preserved), 10 s (attention limit), popularised by Nielsen from Miller 1968 and Card et al. 1991. No source was fetched.
- No quantitative research was found this session on spring versus curve preference or on Arabic/right-to-left users specifically.
- Reduce-motion handling in Flutter (`MediaQuery.disableAnimations`, and Android's animator duration scale "Remove animations") is [MEMORY]; not verified against 3.47 docs.

---

## 5. Choreography: stagger, shared axis, container transform, enter/exit asymmetry

### Takeaway
The Material motion patterns have exact, readable parameters in Flutter's `animations` package: shared axis slides 30 px with a fade split at 30%, fade-through scales from 92%, dialogs enter in 150 ms and leave in 75 ms. The consistent principle is that the outgoing content fades out first and fast, and the incoming content takes the remaining 70%.

### Cited Findings

**Shared axis [READ, source]** — [animations shared_axis_transition.dart](https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/shared_axis_transition.dart)
- Horizontal and vertical: incoming content slides in from 30.0 logical px; outgoing slides out by 30.0 px in the opposite direction.
- Fade split: outgoing fades out during `Interval(0.0, 0.3)`; incoming fades in during `Interval(0.3, 1.0)` with `Easing.legacyDecelerate`.
- Scaled (z-axis): incoming scales 0.80 → 1.00, outgoing scales 1.00 → 1.10 (and reverse 1.10 → 1.00), with `Easing.legacy` (0.4, 0, 0.2, 1).

**Fade through [READ, source]** — [animations fade_through_transition.dart](https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/fade_through_transition.dart)
- Incoming holds at scale 0.92 and opacity 0 for the first 6/20 (30%) of the timeline, then scales 0.92 → 1.0 and fades in over the remaining 14/20 (70%) with `Cubic(0.0, 0.0, 0.2, 1.0)`.
- Material's description: "outgoing elements finish fading out at the point of peak velocity; then, incoming elements fade in. This avoids multiple transformations overlapping and competing for attention." Intended for "UI elements that do not have a strong relationship to each other". [SNIPPET] — [Material motion system (M2)](https://material.io/design/motion/the-motion-system.html)

**Fade (dialogs, menus) [READ, source]** — [animations fade_scale_transition.dart](https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/fade_scale_transition.dart)
- Enter 150 ms, exit 75 ms; fade-in during `Interval(0.0, 0.3)`; scale from 0.80. Exit is a plain fade with no scale.

**Container transform [READ, source]** — [animations open_container.dart](https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/open_container.dart)
- `OpenContainer` default `transitionDuration` 300 ms. In the `fade` type the closed content fades out during the first 1/5 of the timeline and the open content fades in during the second 1/5; in `fadeThrough` the closed content fades out in the first 1/5 and the open content fades in over the remaining 4/5. A `Colors.black54` scrim fades in during the first 1/5.
- Purpose: "This pattern creates a visible connection between two UI elements." [SNIPPET] — [Material motion system (M2)](https://material.io/design/motion/the-motion-system.html)

**Apple-side choreography [READ]**
- iOS sheet presentation moves two things together: the sheet rises while the page behind scales to 1 − 0.0835 and its corners round. — [flutter cupertino/sheet.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/sheet.dart)
- iOS page push uses one curve forward and the flipped curve back, so reverse is the mirror image, not a different animation. — [flutter cupertino/route.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/route.dart)
- Apple: transitions should hand off "in smooth curves, so that you don't feel like there's this harsh moment"; bounce belongs only where the gesture had momentum. — [WWDC18 803](https://developer.apple.com/videos/play/wwdc2018/803/)

**Stagger tooling [READ]**
- `flutter_animate`'s `AnimateList` has an `interval` that offsets each child's start; effects accept `delay`. No default stagger value is stated on the package page. — [pub.dev flutter_animate](https://pub.dev/packages/flutter_animate)

### Inferences
- What animates together: properties of one object that express one change (position + size + corner radius of an expanding bento tile; sheet position + backdrop scale + scrim). Drive them from one spring so they stay locked under interruption.
- What animates in sequence: content swaps. Outgoing content leaves in the first 20–30%, incoming arrives in the rest (the 30/70 split above). Colour and opacity run on a faster non-bouncy "effects" spring so they finish before the spatial spring settles.
- Enter/exit asymmetry: exits about half to three-quarters of the enter time (75 vs 150 ms for dialogs in Flutter's package), exits accelerate (ease-in) or simply fade, enters decelerate.
- Stagger rule proposed for the token system (designer convention, no primary source found): 30–50 ms between siblings, at most about 6–8 staggered items, total added delay capped near 250–300 ms; later items start later but use the same spring. Stagger on first appearance of a dashboard only, not on every return to it.
- Right-to-left: shared-axis X direction must flip in Arabic. In `SharedAxisTransition` the 30 px offset is hard-coded by `reverse`, so wrap it and invert direction from `Directionality.of(context)`; the same applies to back-swipe edges and pager direction.
- For a spring-based tile-to-detail expansion with iOS feel, `OpenContainer` is curve-and-duration based and not gesture-interruptible; a custom route or overlay driven by one `SpringSimulation` (rect lerp + radius lerp + content cross-fade at the 20% mark) gives interruptibility and drag-to-dismiss.

### Gaps
- No primary source was found for specific stagger intervals in milliseconds. Material's older choreography page exists ([m2.material.io choreography](https://m2.material.io/design/motion/choreography.html)) but was not read.
- Default durations for `SharedAxisTransition` and `FadeThroughTransition` are set by the hosting route or `PageTransitionSwitcher`, not in the files I read; the commonly used 300 ms was not confirmed in source this session.
- M3 Expressive guidance on transition choreography (m3.material.io) could not be read.

---

## 6. Flutter specifics: simulations, scrolling physics, packages, 120 Hz, Impeller pitfalls

### Takeaway
Everything needed for iOS-style springs is in the framework (`SpringDescription.withDurationAndBounce`, `SpringSimulation`, `AnimationController.animateWith`). The actively maintained helper is `motor` 2.0.0 (December 2026), which adds velocity-preserving retargeting and ships Cupertino and Material 3 spring presets. The largest risks are on the rendering side: backdrop blur cost and regressions on Impeller in the 3.4x line, and 120 Hz not being granted on Xiaomi and Samsung devices.

### Cited Findings

**Framework physics [READ, source]**
- Default scroll spring: `SpringDescription.withDampingRatio(mass: 0.5, stiffness: 100.0, ratio: 1.1)`. — [flutter widgets/scroll_physics.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/widgets/scroll_physics.dart)
- `BouncingScrollPhysics` rubber band: friction factor = 0.52 × (1 − overscrollFraction)² at normal deceleration, 0.26 × (1 − overscrollFraction)² at fast; overscrollFraction = overscroll / viewport dimension. — [scroll_physics.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/widgets/scroll_physics.dart)
- `BouncingScrollPhysics` fast variant spring: mass 0.3, stiffness 75, ratio 1.3. Min fling velocity = `kMinFlingVelocity × 2` = 100 px/s; `dragStartDistanceMotionThreshold` 3.5 px; carried momentum on re-fling = `min(0.000816 × |v|^1.967, 40000)`. — [scroll_physics.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/widgets/scroll_physics.dart)
- Gesture constants: `kTouchSlop` 18 px, `kPanSlop` 36 px, `kPressTimeout` 100 ms, `kLongPressTimeout` 500 ms, `kDoubleTapTimeout` 300 ms, `kMinFlingVelocity` 50 px/s, `kMaxFlingVelocity` 8000 px/s. — [flutter gestures/constants.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/gestures/constants.dart)
- `FrictionSimulation(drag, position, velocity)` models exponential decay `v × drag^t`; final position = `x − v / ln(drag)`. This is the Flutter equivalent of Apple's projection. — [flutter physics/friction_simulation.dart](https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/physics/friction_simulation.dart)
- Cupertino values to reuse: see question 1 (dialog spring 522.35 / 45.71; page 500 ms `fastEaseInToSlowEaseOut`; sheet scale 0.0835).

**Packages (status on pub.dev, read 28 Dec 2026)**

| Package | Version | Last publish | Publisher | Status and notes |
|---|---|---|---|---|
| `motor` | 2.0.0 | "18 days ago" (about 10 Dec 2026) | whynotmake.it (verified) | Active. Needs Flutter 3.32 / Dart 3.8+. 263 likes, 150 pub points, about 148k downloads. [READ] — [pub.dev motor](https://pub.dev/packages/motor) |
| `springster` | 1.0.2 | "13 months ago" | whynotmake.it | Superseded: page banner says "Consider upgrading to Motor!"; depends on `motor ^1.1.0`. [READ] — [pub.dev springster](https://pub.dev/packages/springster) |
| `animations` | 3.0.0 | "4 months ago" | flutter.dev | Maintained by the Flutter team. 3.0.0 "Migrates to material_ui" and requires Flutter 3.44 / Dart 3.12. Container transform, shared axis, fade through, fade. [READ] — [pub.dev animations](https://pub.dev/packages/animations); [CHANGELOG](https://raw.githubusercontent.com/flutter/packages/main/packages/animations/CHANGELOG.md) |
| `flutter_animate` | 4.5.2 | "2 years ago" (one aggregator says 25 Nov 2024) | gskinner.com | Popular (4.26k likes) but not updated for about two years. Effects: fade, scale, slide, blur, shake, shimmer, flip, colour; `AnimateList.interval`; `ScrollAdapter`; `ShaderEffect`. [READ] — [pub.dev flutter_animate](https://pub.dev/packages/flutter_animate) |

- `motor` 2.0.0 details [READ]: motion types `CurvedMotion`, `LinearMotion`, `SpringMotion` (wraps `SpringDescription`), `CupertinoMotion`, `MaterialSpringMotion`, `FrictionMotion`, `Motion.instant`. `CupertinoMotion()` equals `.smooth()`: 0.5 s, no bounce; also `.snappy()`, `.bouncy()`, `.interactive()`; custom `CupertinoMotion(duration:, bounce:)`. Builders `SingleMotionBuilder`, `MotionBuilder`, `TrackBuilder`, `PhaseTrackBuilder`; controllers `MotionController`, `SingleMotionController`, `BoundedMotionController`, `TrackController`. Redirecting mid-flight "carries over its current position and velocity" (quote corrected in the verification pass); velocity tracking on by default; pass gesture velocity with `withVelocity:`. `MotionSequence` and related classes are deprecated in 2.0 and scheduled for removal in 3.0. Companion packages `motor_widgets` and `motor_devtools`. — [pub.dev motor](https://pub.dev/packages/motor)
- A changelog aggregator reports that 2.0 changed `CupertinoMotion`'s default duration from 550 ms to 500 ms and moved draggable widgets into `motor_widgets`. [SNIPPET] — [packagetrack.dev motor](https://packagetrack.dev/pub/motor)

**120 Hz on Android [SNIPPET, GitHub issues not opened]**
- Flutter apps are reported capped at 60 Hz on many 120 Hz devices "especially Xiaomi/HyperOS, Poco, Samsung, and OnePlus"; the reporter attributes it to the default template not declaring `android:appCategory` in `AndroidManifest.xml`. — [flutter/flutter #192600](https://github.com/flutter/flutter/issues/192600)
- On a Poco F5 (HyperOS), adding `flutter_displaymode` and calling `FlutterDisplayMode.setHighRefreshRate()` gave 120 fps, but the thread also says a plugin request does not always help because the system has already decided. — [flutter/flutter #160952](https://github.com/flutter/flutter/issues/160952)

**Impeller pitfalls [SNIPPET, GitHub issues and PRs not opened, unless noted]**
- A blur-plus-shader `ImageFilter.compose` backdrop went from about 7–8 ms per frame on 3.41.2 to over 20 ms on 3.47.x; affected versions listed as 3.41.3 through 3.47.7 on Android Vulkan/GLES and iOS Metal. Directly relevant to refractive liquid glass built as blur + fragment shader. — [flutter/flutter #194832](https://github.com/flutter/flutter/issues/194832)
- A colour filter wrapped around a blur costs more GPU time than the reverse order (measured on Adreno 840, Vulkan). — [flutter/flutter #196728](https://github.com/flutter/flutter/issues/196728)
- A pull request limits how much of the screen is blurred under a shader filter; a plain `BackdropFilter` is not affected. — [flutter/flutter PR #199180](https://github.com/flutter/flutter/pull/199180)
- On Impeller OpenGL ES (the fallback on older or non-Vulkan Android devices), render targets can stay allocated in the background while a blur is visible. — [flutter/flutter #199216](https://github.com/flutter/flutter/issues/199216)
- Baseline: Flutter 3.22 completed the Vulkan backend on Android and reimplemented blur, with backdrop-blur cost described as nearly halved. — [What's new in Flutter 3.22](https://flutter.dev/blog/whats-new-in-flutter-3-22)
- One blog reports a full-width `BackdropFilter` at sigma 20 costing 6–9 ms raster time on a mid-tier Android phone (single unverified report). — [Medium: Flutter performance deep dive](https://medium.com/@m.m.shahmeh/flutter-performance-deep-dive-skia-impeller-and-the-frame-pipeline-e1b82fd1d3a5)

### Inferences

**Proposed motion token set (my synthesis; values are Apple-style, computed with the Flutter formula, mass = 1)**

| Token | duration (s) | bounce | stiffness | damping | Use |
|---|---|---|---|---|---|
| `spring.press` | 0.20 | 0 | 987.0 | 62.83 | press-down scale of tiles and buttons (scale to about 0.96–0.97) |
| `spring.release` | 0.30 | 0.15 | 438.6 | 35.60 | release after press, toggles, chips |
| `spring.snappy` | 0.35 | 0 | 322.3 | 35.90 | menus, popovers, small layout changes |
| `spring.smooth` (default) | 0.50 | 0 | 157.9 | 25.13 | navigation, sheets on tap, tile expansion |
| `spring.gesture` | 0.50 | 0.15 | 157.9 | 21.36 | sheet or card released from a drag with velocity |
| `spring.playful` | 0.45 | 0.25 | 195.0 | 20.94 | rare celebratory moments only |
| `spring.interactive` | 0.15 | 0.14 | 1754.6 | 72.05 | value following the finger with slight smoothing |
| `spring.effects` | 0.16 | 0 | 1600 | 80.00 | colour, opacity, glass tint (never overshoot) |
| `spring.slow` | 0.70 | 0 | 80.6 | 17.95 | timeline zoom-level camera moves |

The press scale 0.96–0.97 is a designer convention, not from a source in this research.

**Curve and duration tokens for non-spring cases**: `Easing.standard` (0.2, 0, 0, 1) for on-screen utility motion; `Easing.emphasizedDecelerate` (0.05, 0.7, 0.1, 1) for enters; `Easing.emphasizedAccelerate` (0.3, 0, 0.8, 0.15) for exits; `Curves.fastEaseInToSlowEaseOut` at 500 ms for iOS-style page pushes; durations short2 100, short3 150, short4 200, medium2 300, medium4 400, long2 500.

**Build notes**
- Interruptibility: keep one `AnimationController` (unbounded where overshoot is needed) per animated quantity; on every new target call `animateWith(SpringSimulation(spring, controller.value, target, controller.velocity))`. Never call `forward(from: 0)` on an in-flight animation. `motor`'s `MotionController` does this bookkeeping and tracks gesture velocity.
- Gesture handoff: during drag set the value directly (1:1); on drag end compute the projected position (`x − v / ln(drag)` via `FrictionSimulation.finalX`, or `x + v × 0.499`), choose the target, then start the spring with the release velocity.
- Rubber band: reuse Flutter's own formula for custom drags: multiply each drag delta by 0.52 × (1 − overscroll / dimension)², or use the closed form `(x × d × 0.55) / (d + 0.55 × x)`.
- Scrolling: use `BouncingScrollPhysics` on all platforms for the iOS feel the owner wants; add `AlwaysScrollableScrollPhysics` as parent where short lists should still bounce.
- 120 Hz: test early on a Redmi/HyperOS and a Samsung One UI device; if capped at 60 Hz, try the manifest `android:appCategory` change and `flutter_displaymode`. Springs driven by simulations are frame-rate independent, so tokens need no change between 60 and 120 Hz.
- Liquid glass under motion: animating a blurred, refracting surface is the most expensive thing in the app. Keep glass regions small and clipped (top bar, bottom bar, sheet header), avoid stacking a colour filter outside a blur, avoid animating blur sigma, measure on a Mali-GPU Redmi and on the OpenGL ES fallback, and pin or test the exact Flutter 3.47.x patch because of the reported regression range.
- `flutter_animate` is convenient for one-shot entrance effects and staggered lists, but it is curve-and-duration based and unmaintained for about two years; do not make it the base of the token system. Use `motor` or raw simulations for anything gesture-driven.

### Gaps
- All Impeller and 120 Hz items are from search summaries of GitHub issues; issue status (open, fixed, in which 3.47.x patch) was not verified.
- No Xiaomi- or Mali-specific Impeller measurements were found; the device-specific reports are on Adreno and Pixel hardware.
- Shader warm-up: no current source was read. [MEMORY, unconfirmed]: Impeller precompiles its shaders at build time, which removes the first-run shader compilation jank that Skia needed SkSL warm-up for; custom fragment shaders are compiled at build time too.
- `saveLayer` cost guidance (opacity on large subtrees, `Clip.antiAliasWithSaveLayer`, `ShaderMask`, `ColorFiltered`) is [MEMORY]; docs.flutter.dev performance pages are blocked.
- The exact numeric values of `motor`'s `CupertinoMotion.snappy/bouncy/interactive` were not found (the package's GitHub source path was not located).
- `Hero` flight customisation (`createRectTween`, `flightShuttleBuilder`) and whether Flutter 3.47 offers spring-driven route transitions natively were not researched this session.
- Flutter 3.47 release notes were not read; anything stated about "master" source may differ slightly from the 3.47 stable branch.

---

## Verification pass

Done 28 December 2026, as a separate pass that tried to refute the claims an engineer would build on. Status words:

- **confirmed on page** = I fetched the source file or page in this pass and read the value there.
- **confirmed by snippet** = only a search-result summary agrees; the page itself could not be opened (github.com issue pages, nngroup.com, medium.com and api.flutter.dev are blocked here).
- **corrected** = the notes were wrong or out of date; the text above has been changed.
- **unverified** = could not be checked.

Flutter framework sources were read on the `master` branch, not on the 3.47 stable tag. Apple documentation pages were read through their data endpoint (`https://developer.apple.com/tutorials/data/documentation/<path>.json`), which serves the same declarations as the listed pages; pub.dev versions and dates through `https://pub.dev/api/packages/<name>`.

| # | Claim | Status | Source |
|---|---|---|---|
| 1 | `SpringDescription.withDurationAndBounce`: defaults 500 ms and bounce 0; mass 1; stiffness = 4π²·mass / duration²; damping ratio = `bounce > 0 ? 1 − bounce : 1 / (bounce + 1)`; `snapToEnd` default false. Added by PR #164411. | Formula and defaults: confirmed on page. PR number: confirmed by snippet (commit title "Add `withDurationAndBounce` to `SpringDescription` (#164411)"). | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/physics/spring_simulation.dart ; https://dart.googlesource.com/monorepo//+/28c67afbb634bff93acece51805bdfd8e0dc2ef5 |
| 2 | Cupertino dialog spring: stiffness 522.35, damping 45.7099552, "iOS spring animation duration is 0.404 seconds". | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/route.dart |
| 3 | Cupertino route and sheet constants: page 500 ms with `Curves.fastEaseInToSlowEaseOut` (reverse `.flipped`), dropped swipe 350 ms, modal popup 335 ms, back-gesture width 20, back fling 1.0 screen widths/s; sheet 500 ms, scale factor 0.0835, top gap 0.08, fling 2.0 screen heights/s, dropped drag 300 ms. | confirmed on page. Note: the 0.0835 scale was "found by measuring" on an iPhone 16 Pro simulator on iOS 18.0; the "eyeballed" wording belongs to the other sheet constants. | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/route.dart ; https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/cupertino/sheet.dart |
| 4 | M3 spring tokens, both schemes (the 6 × 2 table in question 2), token file version 41.1.19. | Values: confirmed on page in three places (Compose `ExpressiveMotionTokens`, Compose `StandardMotionTokens`, MDC-Android Motion.md) and on the `motor` page. Usage quotes: corrected to the source wording. | https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/ExpressiveMotionTokens.kt ; https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/StandardMotionTokens.kt ; https://raw.githubusercontent.com/material-components/material-components-android/master/docs/theming/Motion.md |
| 5 | Flutter `Durations` (16 tokens, 50–1000 ms) and `Easing` cubic values; emphasized path in MDC-Android. | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/material/motion.dart ; https://raw.githubusercontent.com/material-components/material-components-android/master/docs/theming/Motion.md |
| 6 | Gesture constants: `kTouchSlop` 18, `kPanSlop` 36 (= `kTouchSlop` × 2), `kPressTimeout` 100 ms, `kLongPressTimeout` 500 ms, `kDoubleTapTimeout` 300 ms, `kMinFlingVelocity` 50, `kMaxFlingVelocity` 8000. | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/gestures/constants.dart |
| 7 | Scroll physics: default spring mass 0.5 / stiffness 100 / ratio 1.1; bouncing friction 0.52 (normal) and 0.26 (fast); fast spring mass 0.3 / stiffness 75 / ratio 1.3; min fling `kMinFlingVelocity × 2`; `dragStartDistanceMotionThreshold` 3.5; carried momentum `min(0.000816 × v^1.967, 40000)`. | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/widgets/scroll_physics.dart |
| 8 | `animations` package motion parameters: shared axis 30.0 px with `Interval(0.0, 0.3)` out and `Interval(0.3, 1.0)` in, scaled 0.80 → 1.00 and 1.00 → 1.10; fade through 0.92 with 6/20 and 14/20 weights and `Cubic(0.0, 0.0, 0.2, 1.0)`; fade-scale 150 ms in, 75 ms out, scale from 0.80; `OpenContainer` 300 ms, 1/5 fades, `Colors.black54` scrim. | confirmed on page | https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/shared_axis_transition.dart ; https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/fade_through_transition.dart ; https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/fade_scale_transition.dart ; https://raw.githubusercontent.com/flutter/packages/main/packages/animations/lib/src/open_container.dart |
| 9 | `animations` 3.0.0 "Migrates to material_ui", minimum Flutter 3.44 / Dart 3.12. | confirmed on page (changelog and pubspec: `sdk: ^3.12.0`, `flutter: ">=3.44.0"`, depends on `material_ui: ^1.0.0`; published 19 Aug 2026) | https://raw.githubusercontent.com/flutter/packages/main/packages/animations/CHANGELOG.md ; https://pub.dev/api/packages/animations |
| 10 | `motor` 2.0.0 (published 10 Dec 2026, Flutter ≥ 3.32; readme says Flutter 3.32 / Dart 3.8), motion and controller class names, `CupertinoMotion()` = 0.5 s no bounce, velocity tracking on by default, sequence classes deprecated for removal in 3.0. `flutter_animate` 4.5.2 published 25 Nov 2024; `springster` 1.0.2 depends on `motor ^1.1.0`. | confirmed on page. One quote corrected: the page says "carries over its current position and velocity", not "value and velocity". Note: `motor`'s pubspec lower bound is `sdk: >=3.5.0`; the 3.8 figure is the readme's. | https://pub.dev/packages/motor ; https://pub.dev/api/packages/motor ; https://pub.dev/api/packages/flutter_animate ; https://pub.dev/api/packages/springster |
| 11 | SwiftUI legacy defaults `.spring(response: 0.55, dampingFraction: 0.825, blendDuration: 0)` and `.interactiveSpring(response: 0.15, dampingFraction: 0.86, blendDuration: 0.25)`. | **corrected**: Apple's page declares `spring(response: Double = 0.5, dampingFraction: Double = 0.825, blendDuration: TimeInterval = 0)`. Third-party pages still print 0.55; I found no Apple statement of when or whether the value changed. Worked-table row recomputed (stiffness 157.9, damping 20.73). `interactiveSpring` defaults confirmed on page. | https://developer.apple.com/documentation/swiftui/animation/spring(response:dampingfraction:blendduration:) ; https://developer.apple.com/documentation/swiftui/animation/interactivespring(response:dampingfraction:blendduration:) |
| 12 | Preset numbers `.smooth` (0.5, 0), `.snappy` (0.5, 0.15), `.bouncy` (0.5, 0.3) "probable", "Apple's documentation pages do not print them"; `interpolatingSpring(duration:bounce:initialVelocity:)` defaults 0.5 / 0. | **corrected** (status upgraded): Apple's function pages print `duration: TimeInterval = 0.5, extraBounce: Double = 0.0` and "added to the base bounce of 0", "of 0.15", "of 0.3". `interpolatingSpring` defaults (0.5, 0.0, 0.0) confirmed on page. | https://developer.apple.com/documentation/swiftui/animation/smooth(duration:extrabounce:) ; https://developer.apple.com/documentation/swiftui/animation/snappy(duration:extrabounce:) ; https://developer.apple.com/documentation/swiftui/animation/bouncy(duration:extrabounce:) ; https://developer.apple.com/documentation/swiftui/animation/interpolatingspring(duration:bounce:initialvelocity:) |
| 13 | WWDC23 10158: bounce range −1.0 to 1.0; caution above about 0.4; conversion as printed (`mass = 1`, `stiffness = (2π ÷ duration)^2`, `damping = 1 - 4π × bounce ÷ duration`, `4π ÷ (duration + 4π × bounce)`); `UIView.animate(duration: 0.6, bounce: 0.2)`, `CASpringAnimation(perceptualDuration: 0.6, bounce: 0.2)`; example values. | confirmed on page (the damping lines really are printed that way; the notes' decision to follow Flutter's form stands) | https://developer.apple.com/videos/play/wwdc2023/10158/ |
| 14 | WWDC18 803: swipe hysteresis "usually 10 points in iOS"; 100% damping for tap, 80% for swipe-to-dismiss; double-tap delays a tap "by about half a second"; projection uses `UIScrollView.DecelerationRate`. | confirmed on page | https://developer.apple.com/videos/play/wwdc2018/803/ |
| 15 | `UIScrollView.DecelerationRate.normal` = 0.998, `.fast` = 0.99; projection `position + (velocity / 1000) × rate / (1 − rate)` (factor 499 at normal, 99 at fast); rubber-band constant 0.55. | confirmed by snippet only, and only from community pages. Apple's `DecelerationRate` pages give no numbers ("The default deceleration rate for a scroll view."), so the numeric values are not on an Apple page. Snippets add that the WWDC form approximates the exact `−1 / (1000 × ln(rate))` factor. | https://medium.com/@esskeetit/scrolling-mechanics-of-uiscrollview-142adee1142c ; https://gist.github.com/originell/6961057 ; https://developer.apple.com/documentation/uikit/uiscrollview/decelerationrate-swift.struct/normal |
| 16 | NN/g: most animations 100–500 ms; checkbox or toggle feedback about 100 ms. The 200–300 ms modal and 400 ms upper figures. | 100–500 ms and 100 ms: confirmed by snippet. 200–300 ms, 400 ms and the 300-in / 200–250-out example: unverified (not in any NN/g excerpt). | https://www.nngroup.com/articles/animation-duration/ |
| 17 | Impeller: issue #194832 (compose of shader over blur backdrop regressed; 7–8 ms → over 20 ms; affected 3.41.3 to 3.47.7), #196728 (colour filter outside blur costs more), PR #199180, #199216 (GLES render targets stay allocated in background). | Existence and subject of all four: confirmed by snippet. The frame-time figures and the 3.41.3–3.47.7 range: unverified; one summary says the issue's reproduction names Flutter 3.41.2 with Impeller and attributes the regression to PR #181743. PR #199180 is reported as a draft, and a sibling PR #199181 is also part of the fix, so do not assume the fix has shipped. | https://github.com/flutter/flutter/issues/194832 ; https://github.com/flutter/flutter/issues/196728 ; https://github.com/flutter/flutter/pull/199180 ; https://github.com/flutter/flutter/issues/199216 |
| 18 | 120 Hz: issue #192600 (60 Hz cap on Xiaomi/HyperOS, Poco, Samsung, OnePlus; missing `android:appCategory`), #160952 (`flutter_displaymode`). | Existence and wording: confirmed by snippet. Added facts from snippets: #192600 was closed as a duplicate of #160952 on 11 Sep 2026, and a commenter there reports `android:appCategory` does not help on their device (the cap is decided per package). Treat the manifest change as an experiment, not a fix. The Poco F5 `flutter_displaymode` result: unverified. | https://github.com/flutter/flutter/issues/192600 ; https://github.com/flutter/flutter/issues/160952 |

**Corrections made in the text above**

1. Legacy SwiftUI `.spring()` default response 0.55 → 0.5 (question 1 finding and the question 3 worked-table row: duration 0.50, stiffness 157.9, damping 20.73).
2. SwiftUI preset numbers changed from "probable, not printed by Apple" to confirmed on Apple's pages (question 1 findings, inference and gap; question 3 table labels).
3. Material spring usage quotes replaced with the wording actually in MDC-Android's Motion.md.
4. `motor` quote changed to "carries over its current position and velocity".

No number in the proposed token table changed: none of its rows used the 0.55 value.

**Still unverified after this pass**

- `DecelerationRate` 0.998 / 0.99, the projection function body and the rubber-band constant 0.55 on any Apple source.
- NN/g figures beyond the two in its excerpt; the page itself.
- Frame-time numbers, affected-version range and fix status for the Impeller issues; the Poco F5 result; whether `android:appCategory` lifts the 60 Hz cap.
- Whether the Flutter values read on `master` are identical on the 3.47 stable branch.
- Everything the notes already mark [MEMORY] (HIG text, Doherty threshold, response-time limits, reduce-motion handling, shader warm-up, `saveLayer` guidance) was not part of this pass.
