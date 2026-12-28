# Haptic and audio feedback design (named feedback vocabulary, Android first, iOS later)

Research date: 28 December 2026. Evidence labels used throughout:

- **[READ]** = I read the claim on the source page (or its raw source file / JSON endpoint).
- **[SNIPPET]** = the claim comes only from a search-result summary; the page itself could not be opened from this environment.
- Hosts that were blocked here and therefore could not be read directly: `api.flutter.dev`, `source.android.com`, `m2.material.io`, `design.google`, Medium. Flutter facts were read from the framework and engine source on GitHub instead.

---

## 1. Apple guidance: HIG "Playing haptics", UIFeedbackGenerator, Core Haptics, pairing and overuse rules

### Takeaway
Apple's rules are qualitative, not numeric: use system patterns only for their documented meaning, keep haptics short and tied to discrete events, pair them with matching visuals and sound, make them optional, and prefer feedback people "miss when it's turned off" over feedback they notice. The design frame from WWDC is three words: causality, harmony, utility.

### Cited Findings

**HIG best practices [READ]** — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) (read through its JSON data endpoint; change log shows last edits 7 May 2024 for Apple Pencil Pro and 21 June 2023 for visionOS):
- "Use system-provided haptic patterns according to their documented meanings." If the documented use does not fit, use a generic pattern or build a custom one; do not reuse a pattern to mean something else.
- "Use haptics consistently", so that each pattern has one cause. A pattern that is used for failure must never be reused for a positive outcome.
- "Prefer using haptics to complement other feedback", and "match the intensity and sharpness of a haptic with the intensity and sharpness of the animation it accompanies". Sound can be synchronised with haptics.
- "Avoid overusing haptics." "Often, the best haptic experience is one that people may not be conscious of, but miss when it's turned off."
- "In most apps, prefer playing short haptics that complement discrete events." Long-running haptics "dilute the meaning of the feedback".
- "Make haptics optional. Let people turn off or mute haptics."
- Haptics can disturb the camera, gyroscope and microphone.

**System haptic meanings on iOS [READ]** — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics):
- Notification: success ("a task or action has completed"), warning, error.
- Impact: light, medium, heavy (collision between small / medium / large objects), rigid (hard, inflexible objects), soft (soft, flexible objects). Described as "a tap when a view snaps into place or a thud when two heavy objects collide".
- Selection: "a UI element's values are changing".
- watchOS has a separate set that maps well to a tracker app's vocabulary: Start ("when starting a timer or another activity"), Stop, Success, Failure, Retry, Up ("an important value increased above a significant threshold"), Down, Click ("communicate progress at predefined intervals"; overuse "diminishes its utility").

**Custom haptics [READ]** — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics); [Core Haptics documentation](https://developer.apple.com/documentation/corehaptics):
- Two building blocks: transient ("brief and compact", "taps or impulses") and continuous ("sustained vibrations"). Two modifiers: intensity (strength) and sharpness (soft, rounded, organic versus crisp, precise, mechanical).
- Core Haptics is available from iOS 13.0, supports transient, continuous and audio events, and loads AHAP files ("a JSON-like representation of synced haptics and audio"). Apple says custom haptics are "less common" in non-game apps but can "provide a richer, more delightful experience".
- WWDC21 states custom haptics need iPhone 8 or newer and the simulator produces none — [WWDC21 session 10278](https://developer.apple.com/videos/play/wwdc2021/10278) [READ].

**UIFeedbackGenerator [READ]** — [UIFeedbackGenerator](https://developer.apple.com/documentation/uikit/uifeedbackgenerator), [prepare()](https://developer.apple.com/documentation/uikit/uifeedbackgenerator/prepare()):
- Concrete subclasses: `UIImpactFeedbackGenerator`, `UISelectionFeedbackGenerator`, `UINotificationFeedbackGenerator`, `UICanvasFeedbackGenerator` (object snapping to a guide or ruler on a canvas). The plain `init()` is marked deprecated in favour of the view-attached initialiser `init(view:)`.
- `prepare()` puts the Taptic Engine in a low-latency state for "a short period of time" ("typically seconds"). Calling it immediately before triggering "does not improve latency". After a trigger the engine goes idle, so call `prepare()` again if more feedback is likely "within the next few seconds". Apple gives no exact number of seconds.

**Design principles from WWDC [READ]** — [WWDC21 10278, Practice audio haptic design](https://developer.apple.com/videos/play/wwdc2021/10278); [WWDC19 810, Designing audio-haptic experiences](https://developer.apple.com/videos/play/wwdc2019/810):
- Causality: it must be obvious what caused the feedback. Harmony: "it should feel the way it looks, and the way it sounds". Utility: "Don't add feedback just because you can."
- Sound and haptics are "two instruments" that must share tempo but need not copy each other: Apple Pay uses two simple taps rather than tracing the sound's waveform.
- Match character: a sharp transient suits a chime with a sharp attack; a ramping continuous haptic suits a smooth sound. In the WWDC21 demo, three transients over continuous audio "failed harmony" and were replaced by a continuous haptic.
- For tight sync, put the audio inside the haptic pattern (AHAP `AudioCustom` event) so one player drives both on one timeline.
- Latency between the visual and its feedback "clearly breaks" the illusion (no number given).
- The only durations published in these sessions are incidental (a 500 ms shield animation, a 2 s looping texture with about 100 events). No intensity or sharpness values are published.

**Audio rules that bind haptic-plus-sound designs [READ]** — [Apple HIG, Playing audio](https://developer.apple.com/design/human-interface-guidelines/playing-audio):
- In silent mode people expect "nonessential sounds to be silenced", explicitly including "keyboard clicks, sound effects" and "other audible feedback".
- Audio session categories: Ambient and Solo Ambient respond to the Ring/Silent switch; Ambient also mixes with other apps' audio. Playback does not respond to the switch.
- visionOS section (general craft advice): to avoid repetitive feedback, "randomize a sound file's pitch and volume during playback" instead of making many files.

### Inferences
- The white-on-black, lit-from-above tile style implies hard, small objects, so `rigid` and `light` are the "house" impacts; `soft` fits liquid-glass sheets settling. This follows the HIG rule of matching sharpness to the visual.
- Apple's Watch vocabulary (Start, Stop, Up, Down, Click) is the closest official precedent for timer start/stop and "value crossed a threshold" milestones.
- On iOS the app should call `prepare()` at gesture start (drag begins, long-press begins, timeline scrub begins), not at trigger time.

### Gaps
- Apple publishes no intensity, sharpness or millisecond values for the system patterns. The only numbers found are third-party approximations (see section 3).
- Whether system haptics are suppressed in Low Power Mode or by specific settings is not stated on the pages read. I did not confirm it.
- I did not check for newer WWDC 2025 or 2026 haptics sessions; none surfaced in search.

---

## 2. Android guidance: principles, HapticFeedbackConstants, VibrationEffect, primitives, capability detection, weak devices

### Takeaway
Google's rule is "less is more" and "given the choice of buzzy haptics or no haptics for touch feedback, choose no haptics". Use `HapticFeedbackConstants` through `View.performHapticFeedback` first (no permission, automatic fallback), composition primitives second (must be capability-checked or the whole effect is silent), and never `createOneShot` for touch feedback. A new timeline API, `VibrationEffect.Builder`, with automatic fallback is documented for "Android 16 (26Q4)" and changes the long-term plan.

### Cited Findings

**Design principles [READ]** — [Android haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles):
- "Less is more. Too much vibration can be annoying and even numbing", and may lead "the user to quickly turn off all haptics".
- Three classes: clear (crisp, discrete, like a button), rich (expressive, needs wider-bandwidth actuators, "supported by fewer devices, so it's important to have a fallback strategy"), buzzy (noisy, ringing, tingling after-effect; typical of low-end actuators).
- "Given the choice of buzzy haptics or no haptics for touch feedback, choose no haptics."
- Strength should follow importance and inversely follow frequency: "very frequent events, like scrolling or moving a text handle, should be very subtle"; "refreshing a page or submitting a form should be stronger than changing a toggle". Effects may grow "stronger as the interaction reaches a target", for example by increasing tick amplitude while dragging towards a snap.
- "We strongly recommend co-design of visual, audio, and haptic effects." Out-of-sync haptics can make the user think "the haptic actuator [is] broken".
- "A good keyclick haptic feedback signal should last between 10 to 20 milliseconds", but an actuator "may continue to ring for another 20 to 50 milliseconds after a 20-millisecond input", which is why one-shot vibrations are discouraged.

**API ladder and fallback behaviour [READ]** — [Android haptics APIs](https://developer.android.com/develop/ui/views/haptics/haptics-apis); [Add haptic feedback to events](https://developer.android.com/develop/ui/views/haptics/haptic-feedback):
- `HapticFeedbackConstants` via `View.performHapticFeedback`: recommended, "widest support", no `VIBRATE` permission, honours the system touch-feedback setting, and "there is no need to provide fallback behavior". The only check is the constant's API level.
- Predefined `VibrationEffect` (API 29+): needs `VIBRATE`; falls back to a platform pattern when the device has no tuned version. `areEffectsSupported` only tells you whether a device-tuned version exists.
- `VibrationEffect.Composition` primitives (API 30+): "doesn't have automatic platform fallbacks. If a composition contains even a single primitive that isn't supported by the device, the entire VibrationEffect.Composition will fail to play". Check with `Vibrator.arePrimitivesSupported` / `areAllPrimitivesSupported`; on Android 11 the check returns true for everything, and per-primitive checking is only reliable from Android 12 (API 31).
- One-shot and waveform: "strongly discourage[d]", "often too loud for regular haptic feedback". On devices without amplitude control "non-zero amplitude values are rounded up to 100%", so check `Vibrator.hasAmplitudeControl()`; apps using graded amplitudes "should consider disabling them" on such devices.
- "If an effect isn't available, consider falling back to nothing rather than a discordant alternative."
- User setting: custom vibrations should check `Settings.System.HAPTIC_FEEDBACK_ENABLED` (0 means off). `FLAG_IGNORE_GLOBAL_SETTING` is deprecated since API 33: "only privileged apps can ignore user settings for touch feedback" — [HapticFeedbackConstants reference](https://developer.android.com/reference/android/view/HapticFeedbackConstants) [READ].
- Envelope effects (`BasicEnvelopeBuilder`, `WaveformEnvelopeBuilder`) need `Vibrator.areEnvelopeEffectsSupported()`; unsupported envelopes "are ignored". Devices that support them handle at least 16 control points and report a minimum control-point duration of 20 ms or less. The frequency profile API is stated as available from Android 16 (API 36) — [Actuators primer](https://developer.android.com/develop/ui/views/haptics/actuators) [READ]. *(Source corrected in the verification pass: the "at least 16 control points", "20 ms or less" and "are ignored" statements are on the [Android haptics APIs](https://developer.android.com/develop/ui/views/haptics/haptics-apis) page, not the Actuators primer; only the Android 16 / API 36 frequency-profile sentence is on the Actuators primer.)*
- **Recent change, flag:** the docs now say "Starting in Android 16 (26Q4), `VibrationEffect.Builder` is the preferred API" for compositions. It schedules `Preset` elements (`PRESET_CLICK`, `PRESET_TICK`, `PRESET_LOW_TICK`, scale 0.0 to 1.0) and envelopes on a millisecond timeline and has "built-in automatic fallback", so no per-device checks are needed (except for `WaveformEnvelopeBuilder`). The reference page lists `getEvents()` and `parseFromXml()` as "Added in version 37.2" — [VibrationEffect reference](https://developer.android.com/reference/android/os/VibrationEffect) [READ]. The exact API level of `VibrationEffect.Builder` itself was not read; treat "Android 16 (26Q4)" as the documented wording and verify against the SDK you compile with.

**HapticFeedbackConstants and API levels [READ]** — [HapticFeedbackConstants reference](https://developer.android.com/reference/android/view/HapticFeedbackConstants):

| Constant | Added in API | Documented meaning |
|---|---|---|
| `LONG_PRESS` | 3 | long press that results in an action |
| `VIRTUAL_KEY` | 5 | press on a virtual on-screen key |
| `KEYBOARD_TAP` | 8 | soft keyboard key press |
| `CLOCK_TICK` | 21 | hour or minute tick of a clock |
| `CONTEXT_CLICK` | 23 | context click |
| `KEYBOARD_PRESS`, `KEYBOARD_RELEASE`, `VIRTUAL_KEY_RELEASE`, `TEXT_HANDLE_MOVE` | 27 | key press / release, text handle move |
| `CONFIRM` | 30 | "confirmation or successful completion of a user interaction" |
| `REJECT` | 30 | "rejection or failure of a user interaction" |
| `GESTURE_START`, `GESTURE_END` | 30 | start / finish of a gesture |
| `TOGGLE_ON`, `TOGGLE_OFF` | 34 | switch toggled on / off |
| `SEGMENT_TICK` | 34 | "items in a list or discrete points on a slider" |
| `SEGMENT_FREQUENT_TICK` | 34 | many choices (minutes, percentages); "expected to be very soft"; "if the device can't make a suitably soft vibration, then it may not make any vibration" |
| `GESTURE_THRESHOLD_ACTIVATE`, `GESTURE_THRESHOLD_DEACTIVATE` | 34 | swipe or drag such as pull-to-refresh crossing, or re-crossing, the activation threshold |
| `DRAG_START` | 34 | "the drag target has just been picked up" |
| `NO_HAPTICS` | 34 | skip feedback |

- Google's own description of feel: "the general expectation for a CONFIRM effect is a short and light vibration while a REJECT might be a stronger feedback to signal failure" — [Add haptic feedback to events](https://developer.android.com/develop/ui/views/haptics/haptic-feedback) [READ].
- `DRAG_CROSSING` (asked about in the brief) does not appear on the current reference page. I could not confirm it as a public constant.

**Predefined effects [READ]** — [VibrationEffect reference](https://developer.android.com/reference/android/os/VibrationEffect): `EFFECT_CLICK` ("use this effect as a baseline"), `EFFECT_TICK` (weaker than click), `EFFECT_HEAVY_CLICK` (stronger than click), `EFFECT_DOUBLE_CLICK`; all API 29. `createOneShot` / `createWaveform` are API 26; amplitude range 1 to 255 or `DEFAULT_AMPLITUDE`.

**Composition primitives [READ]** — [VibrationEffect.Composition reference](https://developer.android.com/reference/android/os/VibrationEffect.Composition); duration estimates from [VibrationEffect.getEvents()](https://developer.android.com/reference/android/os/VibrationEffect), which cites AOSP "recommended primitive duration targets" and warns "actual primitive durations may differ between devices":

| Primitive | API | Description | Estimated duration |
|---|---|---|---|
| `PRIMITIVE_CLICK` | 30 | "sharp, crisp click" | 12 ms |
| `PRIMITIVE_TICK` | 30 | "light crisp sensation intended to be used repetitively for dynamic feedback" | 5 ms |
| `PRIMITIVE_LOW_TICK` | 31 | low-frequency version of tick, also for repetitive dynamic feedback | 12 ms |
| `PRIMITIVE_QUICK_RISE` | 30 | "quick upward movement against gravity" | 150 ms |
| `PRIMITIVE_SLOW_RISE` | 30 | "slow upward movement against gravity" | 500 ms |
| `PRIMITIVE_QUICK_FALL` | 30 | "quick downwards movement with gravity" | 100 ms |
| `PRIMITIVE_THUD` | 31 | downward movement "followed by extra energy of hitting and reverberation" | 300 ms |
| `PRIMITIVE_SPIN` | 31 | "spinning momentum" | 150 ms |

- API 36 adds `addPrimitive(id, scale, delay, delayType)` with `DELAY_TYPE_PAUSE` (gap after the previous primitive ends) and `DELAY_TYPE_RELATIVE_START_OFFSET` (fixed offset from the previous primitive's start; overlapping primitives are dropped).

**Composition tuning rules [READ]** — [Create custom haptic effects](https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects):
- Scale 0.0 means "minimum perceivable vibration, not off".
- "Use scales that differ by a ratio of 1.4 or more"; "don't try to create more than three intensity levels of the same primitive"; use 0.5, 0.7 and 1.0 for low, medium, high.
- "A 5 to 10 ms gap between two primitives is too short to be detectable. Use a gap on the order of 50 ms or longer."
- Spin: 0 ms gap between two spins feels tight; 10 to 50 ms feels looser; "don't use a gap that is longer than 100 ms".
- "People always notice the rising portion more than the falling portion."
- Google's sample patterns: Resist (LOW_TICK with scale proportional to drag offset and dynamic spacing), Expand (SLOW_RISE then QUICK_FALL at 0.3 scale), Wobble (SPIN pairs at 0.8 and 0.6 scale with plus or minus 0.1 random variation), Bounce (THUD scaled per bounce). Code lives in the [platform-samples haptics sample](https://github.com/android/platform-samples/tree/main/samples/user-interface/haptics) (linked from the page; repository not opened).

**Actuator physics, which explains weak or buzzy devices [READ]** — [Actuators primer](https://developer.android.com/develop/ui/views/haptics/actuators):
- Most Android phones use linear resonant actuators. Resonance around 200 to 300 Hz feels "smooth, sharp, and penetrating"; around 150 Hz feels "softer and fuller".
- "Haptic drivers that include overdrive and active braking features can reduce the rise time and ringing of LRAs." Without them a step input shows gradual rise, overshoot and "visible ringing that lasts at least 50ms".
- Output drops quickly as frequency moves away from resonance.

**AOSP hardware targets [SNIPPET]** — [Implement constants and primitives, source.android.com](https://source.android.com/docs/core/interaction/haptics/haptics-constants-primitives): short primitives (CLICK, TICK, LOW_TICK) are "usually less than 20 ms"; TICK targets 5 ms (limit under 20 ms) at about half of CLICK's peak acceleration; LOW_TICK targets 12 ms (limit under 30 ms) at about 0.25 G (limits 0.2 to 0.5 G). Translated versions of the page disagree on frequency targets. Not read directly.

**Xiaomi and Samsung specifics [SNIPPET, weak evidence]**
- A community project porting HyperOS haptics notes that MIUI / HyperOS route standard view haptics through their own policy layer with "dynamic effects", per-app overrides and custom handling of `CLOCK_TICK` and `TEXT_HANDLE_MOVE` — [hyperos_haptic_ports on GitHub](https://github.com/promikailamin/hyperos_haptic_ports). Third-party project, not an official statement.
- XiaomiTime reported a HyperOS haptic bug in which the global haptics switch and app haptic calls were prioritised wrongly, later patched — [XiaomiTime](https://xiaomitime.com/the-annoying-haptic-bug-in-latest-hyperos-builds-is-finally-solved-88015/).
- Samsung exposes separate "Vibration intensity" sliders (call, notification, system, media) under Settings, Sounds and vibration, according to generic how-to pages surfaced by search. No primary Samsung developer source was found.

### Inferences
- Why haptics feel weak or absent on budget Xiaomi / Redmi and Samsung A-series phones, assembled from the official mechanics above (not from a device-specific source): (1) cheaper actuators and drivers without overdrive or active braking turn a 10 to 20 ms click into a 50 ms-plus buzz; (2) `SEGMENT_FREQUENT_TICK`-class effects are allowed to be silent when the device cannot play them softly; (3) compositions go completely silent if one primitive is unsupported; (4) without amplitude control every graded amplitude becomes 100% or off; (5) `performHapticFeedback` obeys the system touch-feedback switch and OEM intensity sliders, which many users set to low or off; (6) OEM skins remap constants. The correct response is a capability tier, not a louder waveform.
- Proposed capability tiers, detected once at start-up through a platform channel:
  - Tier A (rich): `areAllPrimitivesSupported(CLICK, TICK, LOW_TICK, THUD, QUICK_RISE, QUICK_FALL)` is true and `hasAmplitudeControl()` is true. Use compositions.
  - Tier B (clear): primitives missing but API 29+. Use `HapticFeedbackConstants` plus predefined `EFFECT_TICK` / `EFFECT_CLICK` / `EFFECT_HEAVY_CLICK` only.
  - Tier C (basic): no amplitude control or pre-API-29. Use `HapticFeedbackConstants` only for confirm / reject / long-press, and drop all high-frequency ticks (scrubbing, pickers), following "choose no haptics" over buzz.
- With `minSdk` below 34, `TOGGLE_ON/OFF`, `SEGMENT_TICK`, `GESTURE_THRESHOLD_*` and `DRAG_START` need a fallback mapping (suggested: `CLOCK_TICK` for ticks, `VIRTUAL_KEY` for toggles, `LONG_PRESS` for drag start, `CONTEXT_CLICK` for threshold). This mapping is my recommendation, not a documented Google mapping.

### Gaps
- No primary, device-specific explanation of Xiaomi / Redmi or Samsung haptic weakness was found, and no data on which popular Redmi or Galaxy A models report `hasAmplitudeControl() == false` or lack primitives. This needs testing on real devices.
- `source.android.com` (haptics UX design, HAL requirements, OEM assessment) could not be opened; its numbers above are snippet-only.
- I did not find an official Android touch-to-haptic latency target.
- The precise API level for `VibrationEffect.Builder` / `Preset` and what "version 37.2" means on the reference page were not confirmed.

---

## 3. Flutter: what `HapticFeedback` maps to, its limits, packages, and when to write a platform channel

### Takeaway
Flutter's built-in `HapticFeedback` now has eight calls (three notification types were added between 3.38 and 3.41), but on Android it still reaches only seven old `HapticFeedbackConstants` and none of the API 34 ones, no primitives, no amplitude and no capability query. For this app the sound route is a small custom Android channel (Kotlin) that exposes the named vocabulary, with the `haptic_feedback` package (1.0.0, requires Flutter 3.47) as a good ready-made base or reference.

### Cited Findings

**Built-in `HapticFeedback` [READ from source]** — [flutter/flutter `haptic_feedback.dart`](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/services/haptic_feedback.dart); [engine `PlatformPlugin.java`](https://github.com/flutter/flutter/blob/master/engine/src/flutter/shell/platform/android/io/flutter/plugin/platform/PlatformPlugin.java):

| Dart call | iOS | Android |
|---|---|---|
| `vibrate()` | `kSystemSoundID_Vibrate` | `LONG_PRESS` |
| `lightImpact()` | `UIImpactFeedbackGenerator` light | `VIRTUAL_KEY` |
| `mediumImpact()` | impact medium | `KEYBOARD_TAP` |
| `heavyImpact()` | impact heavy | `CONTEXT_CLICK` (API 23+) |
| `selectionClick()` | `UISelectionFeedbackGenerator` | `CLOCK_TICK` |
| `successNotification()` | notification success | `CONFIRM` (API 30+, otherwise nothing) |
| `warningNotification()` | notification warning | `KEYBOARD_TAP` (API 30+, otherwise nothing) |
| `errorNotification()` | notification error | `REJECT` (API 30+, otherwise nothing) |

- The class doc says: "This API is intentionally terse since it calls default platform behavior. It is not suitable for precise control of the system's haptic feedback module."
- The three notification methods are absent from the file at tag 3.38.0 and present at tag 3.41.0 (checked by fetching the file at tags 3.35.0, 3.38.0, 3.41.0, 3.44.0, 3.47.0). The originating change is "Add haptic notifications support (#177721)" — [Flutter commit mirror](https://flutter.googlesource.com/mirrors/flutter/+/c0e052941af58233d0b962e26fcfc03c8fb1124f%5E%21) [SNIPPET for the PR title].
- All Android calls go through `decorView.performHapticFeedback`, so they need no permission and obey the system touch-feedback setting (engine source, [READ]).
- Limits visible in the source: no `rigid` / `soft`, no intensity argument, no `prepare()`, no `TOGGLE_ON/OFF`, `SEGMENT_TICK`, `GESTURE_THRESHOLD_*`, `DRAG_START`, no primitives, no capability query.

**Packages (versions and dates read from the pub.dev API on 28 Dec 2026) [READ]**

| Package | Latest | Published | What it does | Notes |
|---|---|---|---|---|
| [haptic_feedback](https://pub.dev/packages/haptic_feedback) | 1.0.0 | 2026-12-15 | iOS system types (success, warning, error, light, medium, heavy, rigid, soft, selection) emulated on Android | 136 likes, about 52k downloads / 30 days. Requires Flutter 3.47, Android API 24, iOS 15, AGP 9 built-in Kotlin. Has `Haptics.prepare()` (iOS only), `canVibrate()`, `useAndroidHapticConstants`, `HapticsUsage`. Actively maintained. |
| [gaimon](https://pub.dev/packages/gaimon) | 1.5.1 | 2026-10-02 | Same nine types plus `.pattern()` AHAP playback on iOS and AHAP-to-waveform conversion on Android | 139 likes. Roadmap still lists AttackTime, DecayTime and "Sustained Events" as unsupported on Android. iPhone 8 or newer for patterns. |
| [vibration](https://pub.dev/packages/vibration) | 3.3.0 | 2026-12-05 | Raw duration / pattern / amplitude vibration | 942 likes, about 523k downloads / 30 days. It is the one-shot / waveform route that Google discourages for touch feedback. |
| [pulsar_haptics](https://pub.dev/packages/pulsar_haptics) | 0.1.1 | 2026-08-17 | Software Mansion "Pulsar": presets, pattern composer with amplitude / frequency envelopes, realtime composer for gesture-driven haptics | 19 likes, pre-1.0. Promising for scrubbing textures; young. |
| [advanced_haptics](https://pub.dev/packages/advanced_haptics) | 1.2.0 | 2026-09-12 | Waveforms and Core Haptics `.ahap` files | 5 likes, low adoption. |
| [core_haptics](https://pub.dev/packages/core_haptics) | 0.0.8 | 2026-01-02 | Type-safe Core Haptics via FFI, falls back to Flutter `HapticFeedback` | pre-1.0. |
| [flutter_vibrate](https://pub.dev/packages/flutter_vibrate) | 1.4.0 | 2026-01-14 | Older haptic + vibration plugin | not evaluated further. |
| [haptic_composer](https://pub.dev/packages/haptic_composer) | 0.0.3 | 2026-01-05 | Presets and pattern builder | very early. |

**How `haptic_feedback` emulates iOS on Android, with numbers [READ]** — [haptic_feedback README](https://github.com/nohli/haptic_feedback) and [HAPTIC_PATTERNS.md](https://github.com/nohli/haptic_feedback/blob/main/HAPTIC_PATTERNS.md). These are the package author's approximations of Apple's patterns, not Apple-published values:

| Type | iOS approximation (start ms / duration ms / intensity) | Android primitives, API 30+ (primitive, scale, delay after previous) |
|---|---|---|
| success | 0 / 55 / 0.7, then 110 / 53 / 1.0 | CLICK 0.7, then CLICK 1.0 after 55 ms |
| warning | 0 / 55 / 0.9, then 146 / 55 / 0.7 | CLICK 0.9, then CLICK 0.7 after 91 ms |
| error | 0 / 51 / 0.8; 96 / 55 / 0.8; 194 / 55 / 1.0; 290 / 68 / 0.6 | CLICK 0.8; CLICK 0.8 after 45 ms; CLICK 1.0 after 43 ms; CLICK 0.6 after 41 ms |
| light | 0 / 55 / 0.6 | TICK 0.6 |
| medium | 0 / 51 / 0.8 | CLICK 0.8 |
| heavy | 0 / 55 / 1.0 | THUD 1.0 |
| rigid | 0 / 34 / 0.9 | CLICK 0.9 |
| soft | 0 / 82 / 0.7 | SPIN 0.7 (TICK on API 30) |
| selection | 0 / 41 / 0.6 | TICK 0.6 |

- Fallback order in the package: native constants (optional), primitives (API 30+), amplitude waveforms (API 26+; amplitude = intensity x 255, for example 0.6 to 153, 1.0 to 255), timing-only patterns on older devices.
- From 0.9.0 it respects Android's touch-feedback setting when it uses `performHapticFeedback`, and fixes timing on devices without amplitude control (changelog, [READ]).

### Inferences
- A custom platform channel is the better route when the app needs any of: `TOGGLE_ON/OFF`, `SEGMENT_TICK`, `SEGMENT_FREQUENT_TICK`, `GESTURE_THRESHOLD_ACTIVATE/DEACTIVATE`, `DRAG_START` (API 34 system-consistent effects); drag-proportional LOW_TICK "resist" textures; capability tiers; one place that checks the user's settings; or later, Core Haptics AHAP with embedded audio on iOS. All of these are outside both the built-in class and most packages.
- Suggested build in Flutter:
  1. One Dart service, for example `Feedback.play(FeedbackToken token, {double intensity = 1})`, with an enum of named tokens. Widgets never call `HapticFeedback` directly.
  2. Android side (Kotlin `MethodChannel`): at start-up return `hasVibrator`, `hasAmplitudeControl`, per-primitive support and SDK level; then for each token choose `performHapticFeedback(constant)` or a pre-built, cached `VibrationEffect` composition. Build compositions once and reuse them.
  3. For continuous gestures (timeline scrub, chart scrub), throttle in Dart: fire only on crossing a data point or grid line, never per frame.
  4. iOS later: `UIFeedbackGenerator` subclasses with `prepare()` on gesture start, plus Core Haptics patterns for the two or three signature moments.
  5. If time is short, start with `haptic_feedback` 1.0.0 (it already matches the project's Flutter 3.47 floor) and add the channel only for API 34 constants and scrubbing.
- Calls across a `MethodChannel` are asynchronous; for ticks tied to scroll position, send the call from the gesture or scroll callback rather than after an animation frame, to keep haptic latency low. No measured Flutter channel latency was found.

### Gaps
- `api.flutter.dev` could not be opened; mappings come from source code on the master branch and release tags, which is stronger evidence, but the exact stable release that first shipped the notification methods (somewhere after 3.38 and at or before 3.41) was not pinned.
- Package quality was judged from READMEs, changelogs and pub.dev metadata only; none was run on a device.
- No package was found that exposes the API 34 `HapticFeedbackConstants` or the new `VibrationEffect.Builder`; I did not search exhaustively.

---

## 4. Concrete haptic patterns: proposed named vocabulary

### Takeaway
No acclaimed app team (Duolingo, Things, Not Boring, Family, Linear) was found to have published exact haptic timings, so the vocabulary below is built from platform-documented meanings and parameters rather than copied from an app. Every row uses only constants, primitives, scales and gaps that the platform documents.

### Cited Findings
- Platform-sanctioned meanings that map straight onto this app: toggles (`TOGGLE_ON` / `TOGGLE_OFF`), list or slider detents (`SEGMENT_TICK`), dense values such as minutes or percentages (`SEGMENT_FREQUENT_TICK`), pull-to-refresh threshold crossing and un-crossing (`GESTURE_THRESHOLD_ACTIVATE` / `DEACTIVATE`), drag pick-up (`DRAG_START`), long press (`LONG_PRESS`), success and failure (`CONFIRM` / `REJECT`) — [HapticFeedbackConstants reference](https://developer.android.com/reference/android/view/HapticFeedbackConstants) [READ].
- Apple's equivalents: selection for changing values, impact for snapping into place, notification success / warning / error for outcomes, and on Watch, Start / Stop for timers — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) [READ].
- Google: increase tick amplitude as a drag approaches its target; refresh and submit should be stronger than toggle and scroll — [Android haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles) [READ].
- Google's tuning limits: three intensity levels (0.5 / 0.7 / 1.0), ratio at least 1.4, gaps at least 50 ms to be felt as separate, primitives' estimated durations as in section 2 — [Create custom haptic effects](https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects), [VibrationEffect reference](https://developer.android.com/reference/android/os/VibrationEffect) [READ].
- Apple Pay confirmation uses "two simple haptic taps" matched to the checkmark animation; the Watch crown uses a precise sharp tick with a very quiet sound; a rapid run of four transients is often perceived as three, which Apple uses to "prime" the skin before an important cue — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810) [READ].
- Community practice (weak evidence, GitHub pull requests surfaced by search): celebration haptics are paired with a single short particle burst, and both are suppressed under Reduce Motion — [example PR](https://github.com/KRoperUK/peard/pull/427) [SNIPPET].

### Inferences
Proposed vocabulary. "Android rich" assumes Tier A from section 2; "Android clear" is the fallback through `performHapticFeedback` (with the API level it needs); "iOS" is the later mapping. Scales, gaps and primitive choices are my design proposals inside the documented limits; they are starting values for device tuning, not published values.

| Token | Where it fires | Android rich (composition) | Android clear (constant) | iOS later |
|---|---|---|---|---|
| `tick` | picker wheel item, stepper step, list detent | TICK 0.5 | `SEGMENT_TICK` (34) else `CLOCK_TICK` (21) | selection |
| `scrubTick` | chart or timeline scrub crossing a data point, zoom level detent | LOW_TICK 0.5; rate-limit to at most one per 50 ms | `SEGMENT_FREQUENT_TICK` (34) else none | selection, or Core Haptics transient with low intensity |
| `selection` | tab change, chip select, segmented control | TICK 0.7 | `VIRTUAL_KEY` (5) | selection |
| `toggleOn` / `toggleOff` | switches, habit check and uncheck | CLICK 0.7 / TICK 0.7 | `TOGGLE_ON` / `TOGGLE_OFF` (34) else `VIRTUAL_KEY` | impact light / impact soft |
| `press` | primary white button down | CLICK 0.5 | `KEYBOARD_PRESS` (27) | impact light |
| `longPress` | context menu opens, tile lifts | CLICK 1.0 | `LONG_PRESS` (3) | impact medium |
| `dragStart` | reorder pick-up | CLICK 0.7 | `DRAG_START` (34) else `LONG_PRESS` | impact medium |
| `dragSnap` | reorder slot crossed, sheet detent reached, timeline branch snapped | TICK 1.0 (slot) or CLICK 0.7 (detent) | `SEGMENT_TICK` (34) / `CLOCK_TICK` | impact rigid |
| `dragDrop` | item released into place | THUD 0.5 | `GESTURE_END` (30) | impact soft |
| `resist` | over-drag, rubber band, pull towards a threshold | LOW_TICK with scale rising 0.2 to 1.0 with drag fraction, spacing shrinking towards the threshold (Google "Resist" sample) | none | Core Haptics continuous with intensity curve |
| `thresholdArm` / `thresholdDisarm` | pull-to-refresh or swipe action armed / un-armed | CLICK 1.0 / TICK 0.5 | `GESTURE_THRESHOLD_ACTIVATE` / `DEACTIVATE` (34) else `CONTEXT_CLICK` | impact medium / impact light |
| `timerStart` | timer starts | QUICK_RISE 0.7, then CLICK 1.0 after 50 ms pause | `CONFIRM` (30) | Core Haptics short ramp plus transient (Watch "Start" analogue) |
| `timerStop` | timer stops | CLICK 1.0, then QUICK_FALL 0.5 | `GESTURE_END` (30) | impact rigid then soft |
| `success` | task completed, entry saved | CLICK 0.7, then CLICK 1.0 after 55 ms (from haptic_feedback's iOS approximation) | `CONFIRM` (30) | notification success |
| `warning` | soft limit, destructive confirm shown | CLICK 0.9, then CLICK 0.7 after 91 ms | `KEYBOARD_TAP` | notification warning |
| `error` | validation failure, rejected action | CLICK 0.8, 0.8, 1.0, 0.6 with 45 / 43 / 41 ms gaps | `REJECT` (30) | notification error |
| `milestone` | streak milestone, goal reached (rare; at most a few times a day) | SLOW_RISE 0.5, QUICK_FALL 0.5, then TICK 1.0 after 100 ms (the example in the Composition reference), or QUICK_RISE 1.0 then THUD 1.0 | `CONFIRM` then, after about 150 ms, `CONFIRM` again | Core Haptics AHAP with embedded audio |
| `celebrate` | weekly review, big achievement (very rare) | SPIN 0.8, SPIN 0.6 with 10 to 50 ms gap, then THUD 1.0 (Google "Wobble" plus "Bounce") | same as milestone | Core Haptics AHAP |

Rules to keep the set tasteful (derived from the cited principles):
- One haptic per user-visible event, fired on the frame the visual change lands (for a spring animation, on the frame the snap target is first reached, not at animation start).
- Frequency budget: `tick` / `scrubTick` are the only tokens allowed more than about once a second; anything composed from RISE, FALL, THUD or SPIN is reserved for outcomes.
- At most three perceptible strength levels across the whole app (0.5 / 0.7 / 1.0).
- On Tier C devices play only `success`, `error`, `longPress`, `thresholdArm`.
- RTL does not change haptics; any left/right asymmetric patterns should follow reading direction if introduced later.

### Gaps
- I found no published, verifiable haptic specifications (timings or intensities) from Duolingo, Things, Not Boring Software, Family, Linear, or Lofelt / Meta guidelines. A Lofelt Medium article ("The Keys to Delivering Better Haptics on Android") and Meta's haptics best-practices page surfaced in search but could not be opened; nothing from them is used.
- The exact patterns iOS system controls play for toggles, pickers and pull-to-refresh are not published by Apple.
- All scale and gap values in the table need tuning on at least one Pixel, one mid-range Samsung and one Redmi device.

---

## 5. UI sound design: when, how loud, sync, silent mode, Flutter playback, licence-safe sources

### Takeaway
Treat sound as off by default or very sparing: both Apple and Google guidance centre on silence, respect for silent mode, and hierarchy. No authoritative numeric loudness or duration norm was found. For Flutter, `flutter_soloud` is the current low-latency choice; `audioplayers`' low-latency mode is now deprecated and `soundpool` is discontinued.

### Cited Findings
- Apple: silent mode must silence "sound effects" and "other audible feedback"; UI sounds therefore belong in the Ambient category, which obeys the Ring/Silent switch and mixes with other apps' audio; system volume governs the final output; never convey important information through sound alone; vary pitch and volume slightly to avoid repetition — [Apple HIG, Playing audio](https://developer.apple.com/design/human-interface-guidelines/playing-audio) [READ]. (The Ambient recommendation for UI sounds is read off Apple's category table; Apple does not state it as a rule.)
- Apple: for exact sync, embed the audio in the haptic pattern so one player drives both; match sharp attacks with transients and smooth sounds with continuous haptics — [WWDC21 10278](https://developer.apple.com/videos/play/wwdc2021/10278), [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810) [READ].
- Google Material: "Building silence into a UI design is just as important as knowing when to apply sound"; each sound "should reflect its level of importance in the UI's hierarchy" — [Material, Applying sound to UI](https://m2.material.io/design/sound/applying-sound-to-ui.html), [Material, Sound choreography](https://m2.material.io/design/sound/sound-choreography.html) [SNIPPET].
- Microsoft Windows UX guide: "use sound only when there is a clear advantage. When in doubt, don't use sound" — [Windows UX guide, Sound](https://learn.microsoft.com/en-us/windows/win32/uxguide/vis-sound) [SNIPPET].
- Android: AOSP describes audio-coupled haptics through OGG files carrying a haptic channel, played with `MediaPlayer` or `SoundPool`, as the path for tight audio-haptic sync; the plain `Vibrator` API has no audio sync — [AOSP UX foundation for haptic framework](https://source.android.com/docs/core/interaction/haptics/haptics-ux-foundation), [Lofelt article](https://medium.com/lofelt/the-keys-to-delivering-better-haptics-on-android-f502403c22e7) [SNIPPET; the Lofelt piece is old].
- A secondary article claims that feedback arriving 150 to 200 ms after a touch is no longer linked to the action — [DEV Community article](https://dev.to/mosmox_studio/haptic-feedback-and-microinteractions-when-vibration-helps-and-when-it-annoys-4ija) [SNIPPET, not a specification].

**Flutter playback options (pub.dev API and repository source) [READ]**

| Package | Latest | Published | Fit for UI sounds |
|---|---|---|---|
| [flutter_soloud](https://pub.dev/packages/flutter_soloud) | 5.6.1 | 2026-12-19 | "Low latency, high performance audio" on SoLoud (C++) and miniaudio via FFI; Android, iOS, web, Linux, macOS, Windows; sounds preloaded with `loadAsset`; permissive licences only by default (MIT, zlib, BSD, Apache 2.0). 626 likes. Best candidate, and it already covers the later desktop targets. |
| [audioplayers](https://pub.dev/packages/audioplayers) | 6.8.1 | 2026-06-27 | **Changed:** `PlayerMode.lowLatency` is marked `@Deprecated`; it "is only supported by the deprecated `audioplayers_android` package" (SoundPool). The default Android implementation `audioplayers_android_exo` "falls back to mediaPlayer". `AudioPool` still pre-loads players "to minimize delays". `AudioContextConfig.respectSilence: true` maps to iOS Ambient and, on Android, `USAGE_NOTIFICATION_RINGTONE` — [player_mode.dart](https://github.com/bluefireteam/audioplayers/blob/main/packages/audioplayers_platform_interface/lib/src/api/player_mode.dart), [audio_context_config.dart](https://github.com/bluefireteam/audioplayers/blob/main/packages/audioplayers_platform_interface/lib/src/api/audio_context_config.dart). |
| [just_audio](https://pub.dev/packages/just_audio) | 0.10.6 | 2026-06-29 | Feature-rich media player (playlists, gapless, streams); Android, iOS, macOS, web. Built for media, not for sub-frame UI clicks. Pair with [audio_session](https://pub.dev/packages/audio_session) (0.2.4) to set category and focus. |
| [soundpool](https://pub.dev/packages/soundpool) | 2.4.1 | 2023-08-25 | Marked discontinued on pub.dev. Do not adopt. |

**Licence-safe sound sources**
- Kenney "Interface Sounds" (100 files) and "UI Audio" (50 files) are CC0; credit is optional — [kenney.nl Interface Sounds](https://kenney.nl/assets/interface-sounds), [kenney.nl UI Audio](https://www.kenney.nl/assets/ui-audio) [SNIPPET].
- OpenGameArt hosts further CC0 GUI packs; licences vary per pack and must be checked individually — [OpenGameArt GUI Sound Effects](https://opengameart.org/content/gui-sound-effects) [SNIPPET].

### Inferences
- Recommended policy for this app: sounds off by default, or limited to four or five earcons that only accompany outcome tokens (`success`, `error`, `timerStart`, `timerStop`, `milestone`). Never attach sound to `tick`, `selection`, `press` or scrubbing.
- Sync design without OS-level coupling: trigger the haptic and the sound from the same Dart call on the same frame as the visual landing; preload every sound into memory at start-up (`flutter_soloud` `loadAsset`) so playback is a handle start, not a file open. Measure real latency on a Redmi and a Galaxy device and, if the sound trails, shorten its attack rather than delaying the haptic.
- Silent mode and volume: on iOS use the Ambient category (through `audio_session` or the engine's own setting). On Android, route UI sounds on a sonification / system-style usage so they follow the ringer mode rather than media volume, and additionally check the ringer mode in the platform channel before playing. Which `AudioAttributes` usage `flutter_soloud` uses on Android, and whether it can be changed, was not confirmed.
- Craft: keep earcons short with a soft attack and no long tail, in a pitch family that matches the white-on-black, glassy visual language; apply a small random pitch and gain variation on repeated sounds (Apple's advice). For bespoke signature sounds, commissioning or designing originals avoids all licence questions.
- Apple and Google system sounds are not openly licensed for bundling; do not ship them. (No source found that grants such use.)

### Gaps
- **No authoritative loudness or duration norms found.** Material's sound pages were not readable, and no primary source gave figures such as LUFS targets or millisecond limits for earcons. Any specific number here would be invented, so none is given.
- **No authoritative audio-haptic latency budget found** from Apple or Google. The 150 to 200 ms figure above is from a secondary blog and concerns touch-to-feedback, not audio-to-haptic offset.
- Licence of Google's Material sound resource pack was not confirmed (commonly described as CC-BY 4.0, but I could not read the page).
- `flutter_soloud` behaviour under iOS silent switch and Android ringer modes was not verified; its measured output latency on budget Android phones was not found.
- `sound_mode` (reads ringer mode) is discontinued on pub.dev (3.1.1, 2025-04-19); a replacement package was not evaluated, so plan on reading `AudioManager.getRingerMode()` in the app's own channel.

---

## 6. User control, system settings to respect, accessibility, battery

### Takeaway
Both platforms require haptics to be optional and to obey system switches; Android enforces this for touch feedback since API 33. A premium app should add its own small panel (haptics on/off or level, sounds on/off) on top, and keep feedback redundant so nothing depends on feel or sound alone.

### Cited Findings
- "Make haptics optional. Let people turn off or mute haptics, and make sure people can still enjoy your app or game without them." — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) [READ].
- "Don't communicate important information through sound alone." — [Apple HIG, Playing audio](https://developer.apple.com/design/human-interface-guidelines/playing-audio) [READ].
- Android: `performHapticFeedback` "honours the user's system setting for enabling touch feedback"; custom `Vibrator` effects should check `HAPTIC_FEEDBACK_ENABLED`; since API 33 only privileged apps may ignore it — [Android haptics APIs](https://developer.android.com/develop/ui/views/haptics/haptics-apis), [HapticFeedbackConstants reference](https://developer.android.com/reference/android/view/HapticFeedbackConstants) [READ].
- Android: tell the system what a vibration is for (touch feedback versus alarm or notification) so "the appropriate user settings are applied"; only attentional haptics may play from the background — [Android haptics APIs](https://developer.android.com/develop/ui/views/haptics/haptics-apis) [READ]. `haptic_feedback` exposes this as `HapticsUsage` (touch, notification, alarm, media and others) on Android 13+ — [haptic_feedback README](https://github.com/nohli/haptic_feedback) [READ].
- Using standard constants "ensures a consistent user interaction experience, which is particularly valuable as an accessibility consideration" — [Android haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles) [READ].
- `Haptics.canVibrate()` "reports hardware capability. A true result does not guarantee that feedback will play: user settings, device state, and hardware support can suppress it" — [haptic_feedback README](https://github.com/nohli/haptic_feedback) [READ].

### Inferences
- Settings users will expect (a "Feedback" section): Haptics: Off / Subtle / Full (Subtle keeps outcomes and long-press, drops ticks and textures); Sounds: Off / On (default Off); optionally "Celebrations" on/off, shared with the motion setting. Show a one-line hint when the system touch-feedback setting is off, since the app cannot override it on Android 13+.
- System signals to respect: Android touch-feedback setting and OEM intensity sliders (automatic when using `performHapticFeedback` or the touch usage), ringer / silent / Do Not Disturb for sounds, iOS Ring/Silent switch through the Ambient category, and the platform reduce-motion / remove-animations setting as a cue to drop `celebrate` and `milestone` flourishes (community practice, not a platform rule).
- Every haptic or sound must have a visible counterpart (state change, checkmark, colour change in the user's data colour), so the app is complete with both turned off.
- Battery: short transient effects of 5 to 20 ms fired on discrete events are a negligible load compared with the display; the cases to avoid are continuous textures and per-frame ticks during long scrubs, and keeping an audio engine active with nothing playing. This is reasoning, not a sourced measurement.

### Gaps
- No primary source with measured battery cost of haptics or of an idle low-latency audio engine was found.
- Whether iOS suppresses `UIFeedbackGenerator` output in Low Power Mode, and exactly which iOS settings (for example System Haptics) gate third-party haptics, was not confirmed on a page I could read.
- No source was found describing what Samsung One UI or Xiaomi HyperOS intensity sliders do to third-party `VibrationEffect` compositions specifically.

---

## Verification pass

Done 28 December 2026 by a second reader trying to refute the claims an engineer would build on directly. Status meanings: **confirmed on page** = re-fetched the source page / raw file / JSON endpoint and read the value there; **confirmed by snippet** = seen only in a search-result summary (host blocked here); **corrected** = the notes were changed; **unverified** = could not be checked from this environment. `source.android.com`, `kenney.nl` and the GitHub API were blocked; `developer.android.com`, `developer.apple.com` JSON endpoints, `raw.githubusercontent.com` and the pub.dev API were readable.

| # | Claim checked | Status | Source |
|---|---|---|---|
| 1 | `HapticFeedbackConstants` API levels, all 23 rows of the section 2 table (`LONG_PRESS` 3, `VIRTUAL_KEY` 5, `KEYBOARD_TAP` 8, `CLOCK_TICK` 21, `CONTEXT_CLICK` 23, `KEYBOARD_PRESS` / `KEYBOARD_RELEASE` / `VIRTUAL_KEY_RELEASE` / `TEXT_HANDLE_MOVE` 27, `CONFIRM` / `REJECT` / `GESTURE_START` / `GESTURE_END` 30, `TOGGLE_ON/OFF`, `SEGMENT_TICK`, `SEGMENT_FREQUENT_TICK`, `GESTURE_THRESHOLD_ACTIVATE/DEACTIVATE`, `DRAG_START`, `NO_HAPTICS` 34); no `DRAG_CROSSING` on the page | confirmed on page | https://developer.android.com/reference/android/view/HapticFeedbackConstants |
| 2 | `FLAG_IGNORE_GLOBAL_SETTING` deprecated in API 33; "only privileged apps can ignore user settings for touch feedback" | confirmed on page | https://developer.android.com/reference/android/view/HapticFeedbackConstants |
| 3 | Predefined `EFFECT_CLICK` / `EFFECT_TICK` / `EFFECT_HEAVY_CLICK` / `EFFECT_DOUBLE_CLICK` are API 29; `createOneShot` is API 26; amplitude "between 1 and 255" or `DEFAULT_AMPLITUDE`; click is the "baseline" | confirmed on page | https://developer.android.com/reference/android/os/VibrationEffect |
| 4 | Composition primitive API levels: `CLICK`, `TICK`, `QUICK_RISE`, `SLOW_RISE`, `QUICK_FALL` 30; `LOW_TICK`, `THUD`, `SPIN` 31 | confirmed on page | https://developer.android.com/reference/android/os/VibrationEffect.Composition |
| 5 | Estimated primitive durations: CLICK 12 ms, TICK 5 ms, LOW_TICK 12 ms, SLOW_RISE 500 ms, QUICK_RISE 150 ms, QUICK_FALL 100 ms, THUD 300 ms, SPIN 150 ms; "actual primitive durations may differ between devices" (listed under `getEvents()`) | confirmed on page | https://developer.android.com/reference/android/os/VibrationEffect |
| 6 | API 36 `addPrimitive(id, scale, delay, delayType)` with `DELAY_TYPE_PAUSE` and `DELAY_TYPE_RELATIVE_START_OFFSET`; overlapping primitives are dropped; reference example SLOW_RISE 0.5, QUICK_FALL 0.5, TICK 1.0 after 100 ms | confirmed on page | https://developer.android.com/reference/android/os/VibrationEffect.Composition |
| 7 | Tuning rules: scale ratio 1.4 or more; at most three levels; 0.5 / 0.7 / 1.0; 5 to 10 ms gap undetectable, use about 50 ms or longer; spin gaps 0 ms / 10 to 50 ms / never above 100 ms; scale 0.0 is minimum perceivable, not off; Expand sample uses 0.3, Wobble uses 0.8 / 0.6 with a random offset in [-0.1, +0.1] | confirmed on page | https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects |
| 8 | Keyclick should last 10 to 20 ms; actuator may ring a further 20 to 50 ms; "choose no haptics" over buzzy haptics | confirmed on page | https://developer.android.com/develop/ui/views/haptics/haptics-principles |
| 9 | LRA resonance 200 to 300 Hz ("smooth, sharp, and penetrating") versus about 150 Hz ("softer and fuller"); ringing "lasts at least 50ms"; overdrive and active braking reduce rise time and ringing | confirmed on page | https://developer.android.com/develop/ui/views/haptics/actuators |
| 10 | A composition with one unsupported primitive plays nothing; per-primitive check is reliable only from Android 12 (API 31), on Android 11 it returns true for all; `performHapticFeedback` needs no permission and no fallback; non-zero amplitudes are rounded up to 100% without amplitude control; `HAPTIC_FEEDBACK_ENABLED` value 0 means off | confirmed on page | https://developer.android.com/develop/ui/views/haptics/haptics-apis |
| 11 | Envelope effects: devices that support them handle at least 16 control points and report a minimum control-point duration of 20 ms or less; unsupported envelopes "are ignored" | **corrected** (values are right; the cited page was wrong: they are on the Haptics APIs page, not the Actuators primer. Citation fixed in section 2) | https://developer.android.com/develop/ui/views/haptics/haptics-apis |
| 12 | "Starting in Android 16 (26Q4), `VibrationEffect.Builder` is the preferred API"; presets `PRESET_CLICK` / `PRESET_LOW_TICK`; built-in automatic fallback except `WaveformEnvelopeBuilder`; `getEvents()` and `parseFromXml()` "Added in version 37.2" | confirmed on page (wording only; the API level of `VibrationEffect.Builder` itself stays unverified, see below) | https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects , https://developer.android.com/reference/android/os/VibrationEffect |
| 13 | Flutter `HapticFeedback` to Android mapping: `vibrate` → `LONG_PRESS`, `lightImpact` → `VIRTUAL_KEY`, `mediumImpact` → `KEYBOARD_TAP`, `heavyImpact` → `CONTEXT_CLICK`, `selectionClick` → `CLOCK_TICK`, success → `CONFIRM`, warning → `KEYBOARD_TAP`, error → `REJECT` (last three only on API 30+, otherwise nothing) | confirmed on page (engine source, master) | https://github.com/flutter/flutter/blob/master/engine/src/flutter/shell/platform/android/io/flutter/plugin/platform/PlatformPlugin.java |
| 14 | The three notification methods are absent from `haptic_feedback.dart` at tag 3.38.0 and present at tag 3.41.0 | confirmed on page (raw files at both tags) | https://github.com/flutter/flutter/blob/3.38.0/packages/flutter/lib/src/services/haptic_feedback.dart , https://github.com/flutter/flutter/blob/3.41.0/packages/flutter/lib/src/services/haptic_feedback.dart |
| 15 | `haptic_feedback` 1.0.0 published 2026-12-15; requires Flutter 3.47, Android API 24, iOS 15, AGP 9 with built-in Kotlin; has `prepare()`, `canVibrate()`, `useAndroidHapticConstants`, `HapticsUsage`; 0.9.0 changelog items | confirmed on page (pub.dev API, README, CHANGELOG) | https://pub.dev/api/packages/haptic_feedback , https://github.com/nohli/haptic_feedback |
| 16 | `haptic_feedback` pattern numbers: every iOS start / duration / intensity value, every Android primitive, scale and delay (55 / 91 / 45 / 43 / 41 ms), SPIN replaced by TICK below API 31, amplitude mapping 0.6 → 153 and 1.0 → 255 | confirmed on page | https://github.com/nohli/haptic_feedback/blob/main/HAPTIC_PATTERNS.md |
| 17 | Audio packages: `flutter_soloud` 5.6.1 (2026-12-19); `audioplayers` 6.8.1 (2026-06-27) with `PlayerMode` marked `@Deprecated` and `lowLatency` falling back to `mediaPlayer` on `audioplayers_android_exo`; `just_audio` 0.10.6 (2026-06-29); `soundpool` 2.4.1 and `sound_mode` 3.1.1 discontinued. Also `gaimon` 1.5.1, `vibration` 3.3.0, `pulsar_haptics` 0.1.1 versions and dates | confirmed on page (pub.dev API, repository source) | https://pub.dev/api/packages/flutter_soloud , https://pub.dev/api/packages/audioplayers , https://github.com/bluefireteam/audioplayers/blob/main/packages/audioplayers_platform_interface/lib/src/api/player_mode.dart , https://pub.dev/api/packages/soundpool , https://pub.dev/api/packages/sound_mode |
| 18 | Apple: Core Haptics available from iOS 13.0; `UIFeedbackGenerator` has `UICanvasFeedbackGenerator` among its subclasses and a deprecated plain `init()`; `prepare()` wording ("short period of time", "typically seconds", "does not improve latency", "within the next few seconds"); HIG quotes and change-log dates (7 May 2024, 21 June 2023) | confirmed on page (JSON endpoints). Two details the notes do not state, for the spec: `init()` is deprecated only from iOS 27.0, so `init(view:)` is the replacement there and `init()` is still valid on older targets; `UICanvasFeedbackGenerator` needs iOS 17.5 | https://developer.apple.com/documentation/corehaptics , https://developer.apple.com/documentation/uikit/uifeedbackgenerator , https://developer.apple.com/documentation/uikit/uifeedbackgenerator/prepare() , https://developer.apple.com/design/human-interface-guidelines/playing-haptics |
| 19 | Kenney "Interface Sounds" is 100 files and "UI Audio" is 50 files, both CC0 | confirmed by snippet (kenney.nl blocked) | https://kenney.nl/assets/interface-sounds , https://www.kenney.nl/assets/ui-audio |
| 20 | AOSP hardware targets: short primitives "usually less than 20 ms"; TICK target 5 ms (limit under 20 ms) at about half of CLICK's peak acceleration; LOW_TICK target 12 ms (limit under 30 ms) at about 0.25 G (limits 0.2 to 0.5 G) | "usually less than 20 ms" confirmed by snippet; **every other number unverified** (two fresh extended searches did not surface them; page blocked) | https://source.android.com/docs/core/interaction/haptics/haptics-constants-primitives |

### Result
- 20 claims checked: 18 confirmed on the source page, 1 confirmed by snippet only (19), 1 mostly unverified (20). None was contradicted.
- 1 correction, and it is a citation, not a value: claim 11.
- No numeric value, API level, constant name or package version in the notes was found to be wrong.

### Still unverified after this pass
- The AOSP per-primitive targets in claim 20 (TICK half of CLICK's acceleration, LOW_TICK 0.25 G with 0.2 to 0.5 G limits, the under-20 ms and under-30 ms limits). The 5 ms and 12 ms durations themselves do match the `getEvents()` estimates in claim 5, which the reference says are taken from those AOSP targets. Do not put the acceleration figures in the spec without reading the page.
- The API level of `VibrationEffect.Builder` / `Preset` and what SDK "version 37.2" corresponds to. Only the documentation wording was confirmed.
- The PR title "Add haptic notifications support (#177721)" and the exact stable release that first shipped the Flutter notification methods (GitHub API blocked; search did not surface it). The tag evidence in claim 14 stands.
- Not re-checked in this pass: WWDC session statements (iPhone 8 requirement, 500 ms / 2 s incidental durations), like and download counts on pub.dev, `audioplayers` `respectSilence` mapping, the Material and Windows sound quotes, the Xiaomi / Samsung items, and the 150 to 200 ms secondary-blog figure.
