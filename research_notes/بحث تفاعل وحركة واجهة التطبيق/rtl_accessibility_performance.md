# Arabic RTL motion, accessibility, and the evidence on delight versus fatigue

Research date: 28 December 2026. Target stack: Flutter 3.47 (Impeller), Android first.

**How to read the source labels**

- **[READ]** — I read the text on the source itself (Apple HIG markdown pages, Flutter framework/engine source at tag `3.47.0` or `master` on GitHub, the Flutter docs source in `flutter/website`, the WCAG source in `w3c/wcag`).
- **[SNIPPET]** — the claim comes only from a web-search result summary. The source page was **not** opened, because this session's network blocks it (`m2.material.io`, `m3.material.io`, `api.flutter.dev`, `www.nngroup.com`, `www.w3.org`, `web.dev` all failed). Treat wording and numbers as unverified.
- Anything under **Inferences** is my own reasoning or a proposed default, not a sourced fact. Proposed millisecond values there are starting points to tune on device, not measured optima.

Version note: the Flutter repository's stable changelog now lists **3.50.x** above 3.47.x, so 3.47 is no longer the newest stable line ([CHANGELOG.md, READ](https://github.com/flutter/flutter/blob/stable/CHANGELOG.md)). Everything below marked `3.47.0` was checked against that tag.

---

## 1. RTL: which motions and gestures mirror in Arabic, which never mirror, and what Flutter does for you

### Takeaway
Mirror anything that expresses *reading order, navigation order or forward progress* (back, next, page pushes, swipe actions, sliders, linear progress, ordered carousels); never mirror *universal marks, real-world objects, real directions, digits inside a number, or media transport*. Flutter's stock widgets (Cupertino page route and its back swipe, `PageView`, `Dismissible`, `Slider`, `LinearProgressIndicator`, auto-mirrored icons, `flutter_slidable`) already follow `Directionality`; everything you draw or offset yourself (`Offset` tweens, `Transform.translate`, `CustomPainter` charts and the timeline, shader/gradient directions) does not.

### Cited Findings

**Apple (all READ on the current HIG page, © 2026)**

- "Flip controls that show progress from one value to another… it makes sense to flip controls like sliders and progress indicators in the RTL context," and also reverse the glyphs that mark the start and end values. — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "Flip controls that help people navigate or access items in a fixed order. For example, in the RTL context, a back button must point to the right so the flow of screens matches the reading order." Next/previous buttons flip too. — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "Preserve the direction of a control that refers to an actual direction or points to an onscreen area." A control meaning "to the right" always points right. — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "Don't reverse the order of numerals in a specific number." "Reverse the order of numerals that show progress or a counting direction; never flip the numerals themselves" (for example, the 1–5 labels under a rating control run from the right). — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "Flip an interface icon that shows forward or backward motion" (example: speaker with sound waves). "Flip interface icons that represent text or reading direction." — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "Don't flip logos or universal signs and marks… People expect universal symbols and marks like the checkmark to have a consistent appearance, so avoid flipping them." — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "In general, avoid flipping interface icons that depict real-world objects… clocks work the same everywhere, so a traditional clock interface icon needs to look the same regardless of language direction." Right-handed tools (pencil) are not flipped either. — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "Reverse the positions of images when their order is meaningful" (chronological, alphabetical, favourite order); do not flip photographs or artwork themselves. — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- "Align a paragraph based on its language, not on the current context" (paragraph = three or more lines); one- and two-line blocks follow the interface direction. — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- Arabic or Hebrew next to all-caps Latin looks small; "it often works well to increase the RTL font size by about 2 points." — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- The current Apple page says nothing explicit about media playback controls. An older Apple internationalisation document is reported to list "video controls and timeline indicators" among things that should not flip. **[SNIPPET]** — [Apple, Supporting Right-to-Left Languages (archive)](https://developer.apple.com/library/ios/documentation/MacOSX/Conceptual/BPInternational/SupportingRight-To-LeftLanguages/SupportingRight-To-LeftLanguages.html)

**Material (all SNIPPET — material.io hosts are blocked here)**

- Back and forward buttons are "the most important icons for mirroring"; "anything depicting the passage of time should be mirrored." **[SNIPPET]** — [Material 2, Bidirectionality](https://m2.material.io/design/usability/bidirectionality.html)
- Media playback buttons and the media progress bar are not mirrored: "The direction of these elements represents the direction of the tape, not the direction of time." **[SNIPPET]** — [Material 2, Bidirectionality](https://m2.material.io/design/usability/bidirectionality.html)
- "While the linear representation of time is mirrored in RTL, the circular direction of time is not" — clocks and circular motion stay clockwise. **[SNIPPET]** — [Material 1, Bidirectionality](https://m1.material.io/usability/bidirectionality.html)
- A volume-style slider "should progress RTL, and the sound waves should emerge from the right." **[SNIPPET]** — [Material 1, Bidirectionality](https://m1.material.io/usability/bidirectionality.html)
- Material 3: "RTL swiping and gestures should mirror their counterparts in LTR. RTL predictive back features should mirror those found in a LTR context." **[SNIPPET]** — [Material 3, Bidirectionality & RTL](https://m3.material.io/foundations/layout/bidirectionality-rtl)
- Material 3 is reported to say graphs and charts keep LTR directionality for Persian and Urdu, and that timelines and media controls keep LTR for Hebrew. No statement specific to Arabic charts was returned. **[SNIPPET]** — [Material 3, Bidirectionality & RTL](https://m3.material.io/foundations/layout/bidirectionality-rtl)
- Design systems disagree on media icons: an older Wikimedia Codex version said to mirror play/pause/rewind, and a GNOME/GTK issue argues about the same point. **[SNIPPET]** — [Wikimedia Codex, Bidirectionality](https://doc.wikimedia.org/codex/main/style-guide/bidirectionality.html); [GTK issue 2469](https://gitlab.gnome.org/GNOME/gtk/-/issues/2469)

**Flutter behaviour (all READ in source)**

- `CupertinoPageRoute` transitions read `Directionality.of(context)` and pass `textDirection` to the slide, so in Arabic the new page enters from the left and the old page parallaxes one third to the right. Constants: full transition 500 ms (`kTransitionDuration`), incoming tween from `Offset(1,0)`, outgoing page moves to `Offset(-1/3, 0)`. — [cupertino/route.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/cupertino/route.dart)
- The Cupertino back swipe is mirrored: the drag strip sits on the right edge in RTL (`MediaQuery.padding.right`), the drag delta is negated for RTL, strip width is `max(padding, 20.0)` logical pixels, fling threshold is 1.0 screen-widths per second, and a released swipe settles in 350 ms (`_kDroppedSwipePageAnimationDuration`). — [cupertino/route.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/cupertino/route.dart)
- In 3.47.0 the default Material `PageTransitionsTheme` maps Android to `PredictiveBackPageTransitionsBuilder`, iOS and macOS to `CupertinoPageTransitionsBuilder`, Windows and Linux to `ZoomPageTransitionsBuilder`. — [material/page_transitions_theme.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/material/page_transitions_theme.dart)
- Predictive back in Flutter follows the *physical* edge the system reports (`SwipeEdge.left` / `SwipeEdge.right`), not the text direction; it scales the page down to a minimum of 0.90 with an 8.0 px margin, and the commit phase uses 0.95 scale and 100 ms. — [material/predictive_back_page_transitions_builder.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/material/predictive_back_page_transitions_builder.dart)
- `Dismissible` resolves `DismissDirection.startToEnd` / `endToStart` through `Directionality`: in RTL a leftward drag (negative extent) is `startToEnd`. — [widgets/dismissible.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/dismissible.dart)
- `flutter_slidable`: `useTextDirection` defaults to `true`; with a horizontal axis the `startActionPane` / `endActionPane` are chosen by the ambient `TextDirection`. — [flutter_slidable slidable.dart](https://github.com/letsar/flutter_slidable/blob/master/lib/src/slidable.dart)
- Horizontal `PageView`, `ListView`, `GridView`, `SingleChildScrollView` take their axis direction from `Directionality` (RTL ⇒ `AxisDirection.left`), unless `reverse` flips it again. — [widgets/basic.dart (`getAxisDirectionFromAxisReverseAndDirectionality`)](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/basic.dart); [widgets/page_view.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/page_view.dart)
- Material `Slider` inverts its visual position (`1.0 - value`) and drag delta in RTL; `LinearProgressIndicator` reads `Directionality` and paints from the right. — [material/slider.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/material/slider.dart); [material/progress_indicator.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/material/progress_indicator.dart)
- `Icon` horizontally flips only icons whose `IconData.matchTextDirection` is true (for example back arrows); all other icons are left alone. — [widgets/icon.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/icon.dart)
- `SlideTransition` does **not** mirror by default: "If `textDirection` is null, the x offset is applied in the coordinate system of the canvas"; it mirrors only when you pass `textDirection`. — [widgets/transitions.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/transitions.dart)

### Inferences

Mirroring table for this app (derived from the rules above; rows marked * are my judgement where sources are silent or split):

| Element | Arabic behaviour | Basis |
|---|---|---|
| Page push / pop | Mirror (enter from left, leave to left) | Apple "navigate in a fixed order"; Flutter Cupertino route does it |
| Edge back swipe | Mirror (starts at right edge) | Flutter Cupertino route; Material 3 snippet |
| Android predictive back | Follows the edge the finger used | Flutter source |
| Swipe actions on rows | Mirror (start/end, not left/right) | `Dismissible`, `flutter_slidable` |
| Linear progress, sliders, rating, steppers | Mirror; digits keep their order | Apple |
| Tab bar order, carousels, onboarding pages, segmented controls | Mirror order | Apple "items in a fixed order" |
| Circular progress, timer rings, clock faces, spinners | Never mirror; always clockwise | Material 1 snippet; Apple clocks |
| Checkmark draw-on, plus, search, close | Never mirror | Apple universal marks |
| Play / pause / seek on any audio or video | Never mirror | Material 2 snippet; older Apple doc snippet |
| Stopwatch digits `12:34.5` | Never reorder | Apple numerals rule |
| Light on bento tiles, glass specular highlight, drop shadows | Never mirror * | A light "from above" is a physical direction, like Apple's real-direction rule |
| Zoomable branching timeline (user's own history) | Mirror the time axis: earlier on the right, later on the left * | Material "linear representation of time is mirrored"; conflicts with Material 3 snippet for Hebrew timelines |
| Charts with a time x-axis | Open decision * — see Gaps | Sources split |
| Toasts / sheets that slide vertically | Unchanged | No horizontal meaning |
| Parallax or tilt driven by the gyroscope | Never mirror * | Refers to a real direction |

How to build it in Flutter:

- Write a single helper, for example `double dirSign(BuildContext c) => Directionality.of(c) == TextDirection.rtl ? -1 : 1;`, and multiply every hand-written horizontal offset, velocity and drag delta by it. Never type a raw `Offset(positive, 0)` for a "forward" motion.
- Use the directional variants everywhere: `AlignmentDirectional`, `EdgeInsetsDirectional`, `BorderRadiusDirectional`, `PositionedDirectional`, and pass `textDirection: Directionality.of(context)` to every `SlideTransition`.
- For custom icons that imply forward/back, wrap them the way `Icon` does internally: `Transform(transform: Matrix4.identity()..scaleByDouble(-1, 1, 1, 1), alignment: Alignment.center)` only when RTL. Keep a written allow-list of icons that must not flip (check, clock, play, pause, search, plus, pencil).
- `CustomPainter` charts and the timeline get no help from the framework. Pass `TextDirection` into the painter and convert logical x to canvas x in one function (`x = rtl ? size.width - lx : lx`), so pan, pinch focal point, fling velocity and hit-testing all go through the same mapping.
- Wrap anything that must stay LTR (media transport, a stopwatch readout, a phone number) in `Directionality(textDirection: TextDirection.ltr, ...)` rather than fighting the layout.
- Hero/shared-element flights and bottom sheets are direction-neutral; no change needed.
- Because predictive back follows the physical edge on Android while the Cupertino swipe follows reading direction, pick one model per platform and do not mix them: on Android keep the system predictive back; on iOS use the mirrored Cupertino swipe.
- Add golden tests and one integration test per gesture under `Directionality(textDirection: TextDirection.rtl)`; RTL motion bugs are almost always a forgotten sign.

### Gaps
- I could not open any material.io page, so every Material rule above is from search snippets. The Material 3 text on charts, timelines and gestures in particular should be re-read before it is quoted.
- No primary source states which way a **time-series chart x-axis** should run in Arabic. Material 1 says linear time mirrors; the Material 3 snippet says charts keep LTR for Persian/Urdu and timelines keep LTR for Hebrew. This is a product decision for the owner, ideally settled by testing with Arabic users; whichever way is chosen, charts and the timeline should agree with each other.
- I did not verify whether `InteractiveViewer`, `DraggableScrollableSheet` or `ReorderableListView` have any RTL-specific behaviour.
- I did not confirm Xiaomi HyperOS / Samsung One UI system back-gesture behaviour in RTL (both edges versus one edge).

---

## 2. Animating Arabic text

### Takeaway
Arabic is a joined script shaped as a whole run, so any effect that splits text into separately positioned letters, or adds tracking, breaks the joins; animate whole words, whole lines, or a mask over an untouched text layout instead. For counting numbers, decide the digit system once per locale, use tabular figures, and animate with transforms rather than by changing font size.

### Cited Findings
- Per-letter animation breaks joins: "Arabic letters join cursively, but each is its own glyph, so under by: letter each steps on its own and the joins break while the letters move." **[SNIPPET]** — [Montagent issue 694](https://github.com/MBehtemam/Montagent/issues/694)
- Letter-spacing "pulls joined letters apart"; word-by-word reveals can also scramble mixed Arabic/Latin order (example given: "Galaxy S25 Ultra" becoming "Ultra S25 Galaxy"). **[SNIPPET]** — [remotion-arabic](https://github.com/abs10v/remotion-arabic)
- A fix merged into a popular web text-animation library switches from per-character to per-word splitting when Arabic is present, keeps each Arabic word in one unbroken span, uses grapheme segmentation, and drops negative tracking for Arabic. **[SNIPPET]** — [magicui PR 1101](https://github.com/magicuidesign/magicui/pull/1101)
- A practitioner kit recommends "animate words, never letters", set direction to RTL, and no letter-spacing on Arabic. **[SNIPPET]** — [arabic-motion-graphics-skill](https://github.com/sudadom/arabic-motion-graphics-skill/issues/1)
- Six Arabic letters never connect to the following letter, so a word naturally splits into joined runs. **[SNIPPET]** — [Nimatype, Arabic Script](https://nimatype.com/learn/world-arabic.aspx)
- A handwriting-style alternative exists that draws glyph outlines right to left following the joins (web, not Flutter). **[SNIPPET]** — [arabic-ink](https://github.com/fawaz-alesayi/arabic-ink)
- "Hebrew text uses Western Arabic numerals, whereas Arabic text might use either Western or Eastern Arabic numerals. The use… varies among countries and regions and even among areas within the same country or region." Apps that are not number-centric "can generally rely on system-provided number representations." **[READ]** — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- Digits inside one number never reverse, in any language. **[READ]** — [Apple HIG, Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- `FontFeature.tabularFigures()` maps to the OpenType `tnum` feature (fixed-width digits). It changes spacing only, not which digit characters are shown. **[SNIPPET]** — [Flutter API, FontFeature.tabularFigures](https://api.flutter.dev/flutter/dart-ui/FontFeature/FontFeature.tabularFigures.html)
- In Dart's `intl`, locale `ar` formats with Western digits (`.` decimal, `,` group) while `ar_EG` uses Arabic-Indic digits and Arabic separators; `ar_MA` has no data and silently falls back to `ar`. **[SNIPPET]**, and consistent with what I read in the `intl` data file, where one Arabic entry has `ZERO_DIGIT: '0'` and another has `ZERO_DIGIT: '\u0660'` with separators `\u066B` / `\u066C`. — [dev.to, Flutter RTL: shipping Arabic without layout bugs](https://dev.to/oussama_berhili/flutter-rtl-shipping-arabic-without-layout-bugs-5hfk); [intl number_symbols_data.dart](https://github.com/dart-lang/i18n/blob/main/pkgs/intl/lib/number_symbols_data.dart)
- `DateFormat` prints native digits when the locale defines them, and `useNativeDigits = false` turns that off. **[SNIPPET]** — [dev.to, Flutter RTL](https://dev.to/oussama_berhili/flutter-rtl-shipping-arabic-without-layout-bugs-5hfk)

### Inferences
Safe ways to animate Arabic text in Flutter (ordered from safest):

1. **Whole-block fade plus small rise.** Lay the text out once; animate `Opacity`/`FadeTransition` and a `Transform.translate` of a few pixels on the whole `Text`. Shaping never changes.
2. **Line stagger.** Use `TextPainter.computeLineMetrics()` to get line boxes, then reveal each line with its own clip or fade. Proposed stagger: 30–50 ms per line, at most 3–4 lines staggered, the rest appear together.
3. **Word stagger.** Split on whitespace only, keep each word as one `TextSpan`/widget in a `Wrap` with `textDirection: rtl`. For mixed Arabic/Latin strings, do not reorder: lay out the full string first and reveal by rectangles from `TextPainter.getBoxesForSelection`, so bidi order stays whatever the layout engine decided.
4. **Mask wipe from the right.** Keep one fully laid-out `Text` and animate a `ShaderMask` (linear gradient with a soft edge) or `ClipRect` whose reveal edge travels from the right edge to the left in Arabic and left to right in English. This gives a "typing" feel with zero shaping risk.
5. **Never** per-letter stagger, per-letter colour spans that change during an animation, or non-zero `letterSpacing` on Arabic. Typewriter effects that append one code point at a time are also risky: the last letter changes shape (final → medial form) when the next letter arrives, which reads as flicker. If a typewriter feel is required, use the mask wipe.

Counting numerals:

- Pick the digit system once per locale and never mix within a screen. A reasonable default for this product is Western digits (0–9) in both languages, with an Arabic-Indic option in settings, because Gulf/Levant/North-Africa usage differs and the app is number-heavy. This is a product choice, not a sourced rule.
- Apply `fontFeatures: [FontFeature.tabularFigures()]` on every animated number and every column of figures so width does not jitter while counting. Check that the chosen Arabic font actually ships `tnum` and, if Arabic-Indic digits are offered, that it has tabular forms for U+0660–0669; otherwise digits come from a fallback font with different metrics.
- For rolling-digit ("odometer") effects, animate each digit in its own fixed-width, clipped slot and keep the whole number inside `Directionality(textDirection: TextDirection.ltr)` so digit order and the position of separators never flip. Signs, percent marks and currency text sit outside that LTR island.
- Count-up duration should not scale with magnitude; proposed 400–600 ms with an ease-out, and skip the count entirely when the change is the result of the user's own tap on a frequently used control (see section 4).

Font fallback and line height during size animation:

- Do not animate `fontSize`. It re-shapes and re-lays out the paragraph every frame, glyph positions snap to different sub-pixel positions, and line height changes push neighbours. Lay out once at the final size and animate `Transform.scale` (with the correct `alignment`: `centerRight`-style via `AlignmentDirectional.centerStart` in RTL).
- Mixed Arabic + Latin + digits often come from two or three fonts with different ascent/descent, so a line's height changes when a number appears. Fix line height with `StrutStyle(forceStrutHeight: true, height: …)` and list fallbacks explicitly in `fontFamilyFallback` so the same font always wins.
- Arabic needs more vertical room than Latin (tall alef/lam, deep descenders, diacritics). Give Arabic text styles a larger `height` than the English ones and never clip a text box tightly during a scale animation.
- Apple's "about 2 points larger" rule for Arabic next to all-caps Latin is a good default for paired labels.

### Gaps
- All sources on letter-by-letter breakage are GitHub issues/READMEs from web or video tools, read only as snippets. I found no Flutter-specific primary document describing how `letterSpacing` interacts with Arabic shaping in Impeller's text stack; the advice to keep it at zero is inferred from the general rule.
- I did not confirm which Arabic UI fonts ship tabular Arabic-Indic digits.
- I did not open the W3C Arabic Layout Requirements (alreq) text on numerals or kashida.
- The `zeroDigit` override in `intl`'s `NumberFormat` was not verified.

---

## 3. Accessibility: reduced-motion signals, WCAG, vestibular triggers, and what the reduced variant keeps

### Takeaway
Flutter 3.47 exposes two separate signals — `disableAnimations` (Android "Remove animations"; the framework automatically shortens ordinary `AnimationController`s to 5 % of their duration) and `reduceMotion` (iOS Reduce Motion; nothing is automatic; **in 3.47 it is readable only through `dart:ui` `AccessibilityFeatures.reduceMotion`, the `MediaQuery` field arrives in 3.50 — corrected, see Verification pass**) — and no signal at all for Reduce Transparency. A good reduced variant is not "no animation": it replaces movement, zoom, parallax and bounce with short cross-fades and keeps colour, opacity, haptics and state feedback.

### Cited Findings

**Flutter flags (READ in source)**

- `MediaQueryData.disableAnimations`: "This corresponds to Android's 'Remove animations' accessibility setting. On iOS, reduced motion is exposed separately via `AccessibilityFeatures.reduceMotion` and does not set this flag." It is read from the engine via `SemanticsBinding.disableAnimations`, is used by `AnimationController`, and "cannot be overridden using `MediaQuery`." — [widgets/media_query.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/media_query.dart)
- `MediaQueryData.reduceMotion` (**Flutter 3.50.0 and later only; not in 3.47.x — corrected**): "Whether the platform is requesting that animations be reduced or replaced with cross-fades in preference to motion effects. This corresponds to the iOS 'Reduce Motion' accessibility setting. Unlike `disableAnimations`, this flag does not automatically alter framework animations… for example by substituting a cross-fade for a slide transition." — [widgets/media_query.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/media_query.dart)
- **Corrected in the verification pass.** `MediaQueryData.reduceMotion` is **not** in `media_query.dart` at tag `3.47.0`, `3.47.1` or `3.47.7` (the only match there is a doc-comment mention of `dart:ui.AccessibilityFeatures.reduceMotion`); the field is present at `3.50.0`, `3.50.4`, `stable` and `master`. So it is **new in 3.50**, as the third-party tutorial says, and the Flutter 3.50.0 release notes list it. On 3.47 read `View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion` instead. (The original note said "present at 3.47.0 … new in 3.47 … tutorial contradicted by the source"; that was wrong.) — [media_query.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/media_query.dart); [media_query.dart @3.50.0](https://github.com/flutter/flutter/blob/3.50.0/packages/flutter/lib/src/widgets/media_query.dart); tutorial: [flutterfever.com (SNIPPET)](https://flutterfever.com/flutter-tutorial/modern-flutter/reduced-motion/)
- At `3.47.0` there are static helpers `MediaQuery.disableAnimationsOf`, `accessibleNavigationOf`, `highContrastOf`; there is no `reduceMotionOf` helper at 3.47.0 because the field itself does not exist there (corrected); `MediaQuery.reduceMotionOf` and `maybeReduceMotionOf` exist from 3.50.0. — [media_query.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/media_query.dart)
- `dart:ui` `AccessibilityFeatures` flags: `accessibleNavigation` (TalkBack / VoiceOver running), `invertColors`, `disableAnimations`, `boldText` (iOS and Android API 31+), `reduceMotion` ("certain animations be simplified and parallax effects removed. Only supported on iOS"), `highContrast` (iOS and Android API 34+), `onOffSwitchLabels` (iOS), `supportsAnnounce`, `autoPlayAnimatedImages` (iOS), `autoPlayVideos` (iOS), `deterministicCursor` (iOS). There is **no reduce-transparency flag**. — [engine lib/ui/window.dart](https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/ui/window.dart)
- `accessibleNavigation` means a screen reader is changing the interaction model; "features such as timeouts should be disabled or have minimum durations increased." It is not a motion preference. — [widgets/media_query.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/media_query.dart)
- On Android the engine sets `disableAnimations` by watching **`Settings.Global.TRANSITION_ANIMATION_SCALE`** and comparing it to `0.0f` — not `ANIMATOR_DURATION_SCALE`. The Android enum marks `REDUCE_MOTION` as "NOT SUPPORTED". — [AccessibilityBridge.java @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/engine/src/flutter/shell/platform/android/io/flutter/view/AccessibilityBridge.java)
- When `disableAnimations` is true, an `AnimationController` with `AnimationBehavior.normal` runs with its duration multiplied by **0.05**; `fling()` multiplies velocity by 200 ("arbitrary… chosen because it worked for the drawer widget"). — [animation/animation_controller.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/animation/animation_controller.dart)
- `AnimationBehavior.preserve` "is the default for repeating animations in order to prevent them from flashing rapidly on the screen", and it is the default for `AnimationController.unbounded`. So **looping animations (shimmer, breathing glow, spinners) are not stopped by the system setting**; the app must stop them. — [animation/animation_controller.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/animation/animation_controller.dart)
- For tests and debugging, `debugSemanticsDisableAnimations` overrides the flag. — [semantics/binding.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/semantics/binding.dart)
- Flutter's accessibility guide asks for tappable targets of at least 48×48 and names WCAG 2 as the reference standard. — [Flutter docs source, accessibility](https://github.com/flutter/website/blob/main/sites/docs/src/content/ui/accessibility/index.md)

**Android system setting (SNIPPET)**

- Android does not expose "Remove animations" directly; apps commonly read `Settings.Global.ANIMATOR_DURATION_SCALE` (0 when removed) or `ValueAnimator.areAnimatorsEnabled()` as a proxy. **[SNIPPET]** — [dev.to, Android animations and reduced motion](https://dev.to/eevajonnapanula/android-animations-and-reduced-motion-2em2)
- A React Native issue reports that the "Remove animations" toggle and the animator-scale value do not always match as apps observe them. **[SNIPPET]** — [React Native issue (mirror)](https://lightrun.com/answers/facebook-react-native-android-remove-animations-setting-isnt-reflected-when-using-accessibilityinfo)

**Apple (READ)**

- "Be cautious with fast-moving and blinking animations… it can be distracting, cause dizziness, and in some cases even result in epileptic episodes." With Reduce Motion on, "ensure your app… responds by reducing automatic and repetitive animations, including zooming, scaling, and peripheral motion." — [Apple HIG, Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- Apple's listed practices for reduced motion: "Tightening animation springs to reduce bounce effects; Tracking animations directly with people's gestures; Avoiding animating depth changes in z-axis layers; Replacing transitions in x-, y-, and z-axes with fades to avoid motion; Avoiding animating into and out of blurs." — [Apple HIG, Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- "Make motion optional… avoid using it as the only way to communicate important information," and supplement with haptics and audio. — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- "Avoid showing objects that oscillate in a sustained way… avoid showing an oscillation that has a frequency of around 0.2 Hz because people can be very sensitive to this frequency" (written for visionOS). Motion at the periphery of vision is especially uncomfortable. — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- Liquid Glass variants "can differ in response to certain system settings, like… accessibility settings that reduce transparency or increase contrast." Apple also says: "Use Liquid Glass effects sparingly" on custom controls and "Don't use Liquid Glass in the content layer." — [Apple HIG, Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- If default contrast is not sufficient, provide a higher-contrast scheme when Increase Contrast is on. — [Apple HIG, Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)

**WCAG 2.2 (READ in the W3C source repository)**

- **2.3.3 Animation from Interactions (AAA):** "Motion animation triggered by interaction can be disabled, unless the animation is essential to the functionality or the information being conveyed." — [WCAG SC source](https://github.com/w3c/wcag/blob/main/guidelines/sc/21/animation-from-interactions.html)
- Definition of *motion animation*: "addition of steps between conditions to create the illusion of movement or to give a sense of a smooth transition… Motion animation does not include changes – such as changes of color or opacity – that do not alter the perceived size, shape, position, or distance/depth of the element." — [WCAG term source](https://github.com/w3c/wcag/blob/main/guidelines/terms/21/motion-animation.html)
- Understanding 2.3.3: vestibular reactions "include dizziness, nausea and headaches"; "Triggered reactions include nausea, migraine headaches, and potentially needing bed rest to recover." Parallax ("backgrounds move at a different rate to foregrounds") is named as often non-essential. Movement directly caused by the user's scrolling is essential and allowed. Acceptable solutions: avoid unnecessary animation, provide a control to turn it off, or honour the OS reduce-motion feature. — [Understanding 2.3.3 source](https://github.com/w3c/wcag/blob/main/understanding/21/animation-from-interactions.html)
- **2.2.2 Pause, Stop, Hide (A):** for moving, blinking or scrolling information that "(1) starts automatically, (2) lasts more than five seconds, and (3) is presented in parallel with other content, there is a mechanism for the user to pause, stop, or hide it" unless essential. A loading animation can be essential "if interaction cannot occur during that phase for all users." — [WCAG SC source](https://github.com/w3c/wcag/blob/main/guidelines/sc/20/pause-stop-hide.html)
- Understanding 2.2.2: "Five seconds was chosen because it is long enough to get a user's attention, but not so long that a user cannot wait out the distraction." — [Understanding 2.2.2 source](https://github.com/w3c/wcag/blob/main/understanding/20/pause-stop-hide.html)
- **2.3.1 Three Flashes or Below Threshold (A):** nothing "flashes more than three times in any one second period", or the flash is below the general and red flash thresholds. A general flash is "a pair of opposing changes in relative luminance of 10% or more of the maximum relative luminance (1.0) where the relative luminance of the darker image is below 0.80"; the area threshold is 25 % of any 10-degree visual field (approximated as a 341×256 px block). — [WCAG SC source](https://github.com/w3c/wcag/blob/main/guidelines/sc/20/three-flashes-or-below-threshold.html); [threshold definition](https://github.com/w3c/wcag/blob/main/guidelines/terms/20/general-flash-and-red-flash-thresholds.html)
- A W3C working-group wiki draft (not normative) proposed treating animation as significant when it runs more than 3 seconds or is tied to a user action and "affects more than 1/3 of the viewport". **[SNIPPET]** — [W3C WAI-GL wiki](https://www.w3.org/WAI/GL/wiki/Animation_caused_by_user_interaction)

**Web practice (SNIPPET)**

- web.dev frames the media query as a way to "design a motion-reduced variant" rather than remove everything. **[SNIPPET]** — [web.dev, prefers-reduced-motion](https://web.dev/articles/prefers-reduced-motion)
- Smashing Magazine's test: can the animation "become a non-motion effect like an opacity fade or crossfade"? Example: a looping bounce replaced by a fade-in. **[SNIPPET]** — [Smashing Magazine, Designing with reduced motion](https://www.smashingmagazine.com/2020/09/design-reduced-motion-sensitivities)

### Inferences

One motion policy object for the whole app (build note):

- Create an `InheritedWidget`/provider `MotionPolicy` with three levels: `full`, `reduced`, `minimal`.
  - `reduced` when iOS Reduce Motion is on — on Flutter 3.47 read `View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion`; from 3.50 use `MediaQuery.reduceMotionOf(context)` (corrected: the `MediaQuery` field does not exist in 3.47) — or when the user picks it in the app's own settings.
  - `minimal` when `MediaQuery.disableAnimationsOf(context)` is true (Android "Remove animations").
  - Always offer an in-app switch as well. Android has no "reduce" level that Flutter can read (the engine marks it unsupported), so Android users who want less motion but not zero have no other way to ask; an in-app control also satisfies WCAG 2.3.3 directly.
- Every animation in the app asks the policy for its spec instead of hard-coding one, so the reduced variant is designed once per motion *type* (page change, sheet, tile press, number change, chart reveal, celebration) rather than once per screen.

What each level does (proposed defaults):

| Motion type | Full | Reduced | Minimal (system removed animations) |
|---|---|---|---|
| Page push/pop | Slide with parallax | Cross-fade, 150–200 ms | Framework already cuts to 5 % of duration; leave it |
| Sheets | Spring up with overshoot | Fade + critically damped rise of a few px, no overshoot | Instant |
| Tile press (3D tilt/scale) | Scale and tilt | Brightness/opacity change only | Brightness change only |
| Timeline zoom / pan | Animated zoom to target | Finger-driven zoom stays (user controls it); programmatic "zoom to" becomes a cross-fade | Jump cut |
| Parallax, gyroscope tilt, glass refraction wobble | On | Off | Off |
| Chart draw-in, count-up numbers | On | Fade in final state; numbers change with a 100–150 ms cross-fade | Final state immediately |
| Shimmer, breathing glow, any loop | On | Static placeholder; loops off | Off (must be done by hand — see below) |
| Celebrations (streak, goal reached) | Particles etc. | Static badge + haptic | Static badge + haptic |
| Haptics, colour change, checkmark state | On | On | On |

- **Loops need manual handling.** Because `repeat()` controllers default to `AnimationBehavior.preserve`, shimmer, glow and spinner loops keep running under "Remove animations". Check the policy and do not start them (or `stop()` them) in `reduced` and `minimal`.
- **Do not double-shorten.** Under `disableAnimations` the framework already multiplies ordinary controller durations by 0.05; if the app also swaps in "short" durations, some transitions become invisible flicker. In `minimal`, prefer to jump to the end state.
- **Physics simulations.** Custom `SpringSimulation`s driven with `animateWith` are your own code path; I did not verify whether the framework scales them, so treat them as not handled and branch on the policy explicitly.
- **Android detection caveat.** Flutter watches the *transition* scale. A user (or an OEM battery mode) that zeroes only "Animator duration scale" in developer options will not set Flutter's flag. If this matters, add a small platform channel that also reads `ANIMATOR_DURATION_SCALE`. I could not confirm how MIUI/HyperOS or One UI battery savers alter these scales.
- **Reduce Transparency / glass.** Flutter has no flag. On iOS add a platform channel for the system "Reduce Transparency" state (UIKit exposes it; I did not re-verify the API name in this session). On Android there is no system equivalent that I could confirm, so use `MediaQuery.highContrastOf(context)` (Android 14+/iOS) plus an in-app "solid bars" option. The fallback for glass bars and sheets is an opaque near-black surface with a 1 px light top edge — which is also the cheap rendering path for weak GPUs (section 6).
- **Vestibular rules of thumb for a black, glassy, zooming UI:** keep large-area motion (anything covering more than about a third of the screen, borrowing the non-normative W3C draft figure) to navigation the user asked for; never run parallax or zoom automatically; keep sustained oscillation off (Apple's 0.2 Hz warning is for headsets, but a slow "breathing" full-width glow is the same family); avoid animating into and out of heavy blur under Reduce Motion (Apple lists this explicitly, and it bears directly on liquid-glass sheets).
- **Flash safety on pure black.** White-on-black is the maximum luminance swing, so a pulsing white element easily meets the "general flash" definition. Keep any pulse well under 3 per second and small; a success flash should happen once.
- **2.2.2 in app terms.** Anything that moves on its own for more than 5 s next to other content (an animated background, a looping hero illustration, an idle shimmer) needs an off switch or must stop by itself. A running timer's own display is essential and exempt.
- **Screen reader active (`accessibleNavigation`).** Extend or remove auto-dismiss timeouts (toasts, undo bars), do not auto-advance carousels, and announce the result of an animation (new value, completed state) through semantics, because the motion itself carries nothing for these users.

### Gaps
- I could not open the Flutter API pages or web.dev; Flutter facts were verified in source instead, web.dev is snippet-only.
- I did not locate the iOS engine code that sets `reduceMotion`, so the mapping to the iOS setting rests on the framework doc comment (which states it plainly; note that comment is in the 3.50/master file, not 3.47 — at 3.47.0 the only statement is the `dart:ui` comment "Only supported on iOS").
- Whether Android's "Remove animations" toggle sets all three scales (window, transition, animator) to 0 on every OEM skin was not confirmed from a primary Android source.
- No primary source was found for a Reduce-Transparency equivalent on Android.
- No quantitative prevalence figures for vestibular disorders were collected.

---

## 4. Evidence on delight versus fatigue

### Takeaway
Both platform guidance and usability research point the same way: animation earns its keep when it is brief, explains a change, and can be interrupted, and it turns into a cost as frequency and duration rise. I found solid guidance and a few older studies, but no long-term study that measures annoyance with UI transitions over weeks of use — that part of the "evidence" is practitioner consensus.

### Cited Findings
- "In apps, generally avoid adding motion to UI interactions that occur frequently… you generally want to avoid making people spend extra time paying attention to unnecessary motion every time they interact with it." **[READ]** — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- "Let people cancel motion. As much as possible, don't make people wait for an animation to complete before they can do anything, especially if they have to experience the animation more than once." **[READ]** — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- "Add motion purposefully… Gratuitous or excessive animation can distract people and may make them feel disconnected or physically uncomfortable." **[READ]** — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- "Aim for brevity and precision in feedback animations. When animated feedback is brief and precise, it tends to feel lightweight and unobtrusive, and it can often convey information more effectively than prominent animation." **[READ]** — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- Feedback motion should follow the gesture: a view revealed by sliding down should not be dismissed sideways. **[READ]** — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- Liquid Glass "responds to direct touch interaction with greater emphasis… but produces a more subdued effect when a person interacts using a trackpad" — Apple itself scales motion to the input method. **[READ]** — [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- NN/g: most UI animations fall in 100–500 ms; aim for the shortest time that is not jarring; simple feedback such as a toggle about 100 ms; modal-size transitions 200–300 ms; around 500 ms animations "start to feel like a real drag" (this wording appeared in one search summary and was not reproduced in a second search; treat the phrase as unconfirmed); long animations are "very likely to be annoying with repetition." **[SNIPPET]** — [NN/g, Executing UX Animations: Duration and Motion Characteristics](https://www.nngroup.com/articles/animation-duration/)
- NN/g describes animations as able to be "distracting, annoying, and dizzying", and says repeatedly encountered animations lengthen task time. **[SNIPPET]** — [NN/g, Animation for Attention and Comprehension](https://www.nngroup.com/articles/animation-usability/); [NN/g video, UX Animations](https://www.nngroup.com/videos/ux-animations)
- MIT's interface-design course: "consider likely frequency in a typical visit. Keep frequent animations very short." **[SNIPPET]** — [MIT 6.S063 Design for the Web, Animation & Feedback](https://designftw.mit.edu/lectures/animation/index.html)
- Emil Kowalski ("You Don't Need Animations"): for something used hundreds of times a day the best choice can be no animation; keyboard-initiated actions should not animate. The article itself was not opened; the "100+ times daily" phrasing comes from third-party summaries. **[SNIPPET]** — [emilkowal.ski, You Don't Need Animations](https://emilkowal.ski/ui/you-dont-need-animations)
- A 2010 mobile study (Huhtala et al.) found transitions with zoom effects and early timing were perceived as faster, and found no significant preference for constant response time. **[SNIPPET]** — [Animated UI transitions and perception of time (ResearchGate)](https://www.researchgate.net/publication/44967658_Animated_UI_transitions_and_perception_of_time_A_user_study_on_animated_effects_on_a_mobile_screen)
- A 1998 University of Maryland HCIL report found animation had no significant effect on some task types but adds time because it takes time to play; a related finding reported in the same result set is that users preferred animation over none but liked it less when total animation time was long. **[SNIPPET]** — [HCIL CS-TR-3964](https://www.cs.umd.edu/projects/hcil/jazz/learn/papers/CS-TR-3964.pdf)
- A multi-year study of animation during web visual search found on-off-on animation hurt more than animation present from the start, and participants reported "getting used to" it — evidence of habituation to distraction, not of lasting delight. **[SNIPPET]** — [AMCIS 2003, The Impact of Animation on Visual Search Tasks](https://aisel.aisnet.org/cgi/viewcontent.cgi?article=1758&context=amcis2003)

### Inferences
A frequency ladder for this app (proposed; the principle is sourced, the numbers are mine and sit inside NN/g's 100–500 ms band):

| How often the user does it | Examples in this app | Motion budget |
|---|---|---|
| Many times per session | Tick a task, log a tracker value, start/stop a timer, switch tabs, type | Feedback within one or two frames; total ≤ 100–150 ms; no overshoot that delays reading; haptic does most of the work |
| A few times per session | Open a tile, push a page, open a sheet, change a chart range | 200–350 ms, spring allowed, always interruptible |
| A few times per week | Create a tracker, reorder the dashboard, zoom the timeline to a new era | Up to about 400–500 ms, richer choreography acceptable |
| Rare, earned moments | First run, goal reached, long streak, year in review | The "over the top" budget lives here; can exceed 500 ms, must be skippable by tap, and must not repeat for the same event |

Rules that follow from the cited guidance:

- **Spend the spectacle on rare events and on materials, not on frequent actions.** Depth, lighting and glass refraction are *static* richness: they look expensive on the hundredth view without costing the user time. Motion spectacle should be reserved for the bottom two rows.
- **Nothing blocks input.** Every transition must accept the next tap or drag mid-flight (Apple: "Let people cancel motion"). In Flutter that means driving transitions with controllers that can be re-targeted (`animateTo`/`animateWith` from the current value and velocity), not chaining `await controller.forward()` before enabling the UI, and never wrapping the screen in `AbsorbPointer` for the duration of an animation.
- **Decay repeated delight.** If a celebration plays for a daily event, show the full version the first time and a reduced version afterwards (for example full on first completion of the day, a 150 ms tick afterwards). This is an inference from the frequency principle; I found no study that quantifies the decay.
- **Exits are shorter than entrances,** and things the user dismisses should leave faster than things they summoned. This is standard practitioner advice; I did not capture a primary quote for it in this session, so treat it as a convention.
- **Give the user the dial.** An in-app "Motion: Full / Reduced" control is cheap once the policy object from section 3 exists, and it is the honest answer to the fact that nobody can predict fatigue for a specific person.
- **Measure it.** Because long-term evidence is thin, instrument "interrupted animation" events (user tapped again before the animation ended) per motion type. A high interruption rate on a frequent action is the signal that the animation is too long.

### Gaps
- NN/g pages were not readable; their figures above are snippet-only and should be checked before being quoted.
- I found **no longitudinal study** that tracks satisfaction or annoyance with UI transition animations across repeated daily use. The habituation paper concerns distracting web animation during search, and the security-warning habituation literature is only an analogy.
- Emil Kowalski's article was not opened; wording is second-hand.
- I did not retrieve Material 3 motion duration/easing tokens or the WWDC "Designing Fluid Interfaces" session; another researcher's notes may cover them.

---

## 5. Perceived performance

### Takeaway
The classic limits still frame the design: respond within about 0.1 s for the action to feel direct, stay under about 1 s to keep the user's flow, and show progress only when a wait is real. For a local-first tracker almost everything should be an optimistic, immediate state change, with skeletons reserved for genuinely slow full-screen loads and spinners for small isolated waits.

### Cited Findings
- Nielsen's three response-time limits (0.1 s, 1 s, 10 s) from *Usability Engineering* (1993) are still presented by NN/g as governing; at 0.1 s users "feel like they're doing something themselves"; between 1 and 10 s users "feel at the mercy of the computer." **[SNIPPET]** — [NN/g, Response Times: The 3 Important Limits](https://www.nngroup.com/articles/response-times-3-important-limits/); [NN/g video](https://www.nngroup.com/videos/3-response-time-limits-interaction-design/)
- Jakob Nielsen's later write-up places a spinner or skeleton after roughly 1 s of grace in the 1–10 s band and prefers a percent-done bar beyond 10 s. **[SNIPPET]** — [UX Tigers, Progress Indicators](https://www.uxtigers.com/post/progress-indicators)
- NN/g: a skeleton screen is "a placeholder for a loading page… used for full-page loads and reduces the perceived loading time." **[SNIPPET]** — [NN/g, Skeleton Screens 101](https://www.nngroup.com/articles/skeleton-screens/)
- Third-party summaries of NN/g guidance: under 1 s show neither skeleton nor spinner (the flicker is disorienting); spinners suit isolated modules, skeletons suit full-screen transitions; do not use a skeleton for a process such as upload or conversion. **[SNIPPET, secondary]** — [gautamkhorana.com summary](https://gautamkhorana.com/blog/skeleton-loading-vs-spinners/); [NN/g video, Skeleton Screens vs. Progress Bars vs. Spinners](https://www.nngroup.com/videos/skeleton-screens-vs-progress-bars-vs-spinners/)
- Skeletons were perceived as shorter than a blank screen or spinner "but not by much"; shimmer-style motion was perceived as shorter than pulsing. **[SNIPPET, secondary]** — [UX Collective, What you should know about skeleton screens](https://uxdesign.cc/what-you-should-know-about-skeleton-screens-a820c45a571a)
- Some sources suggest waiting about 300–500 ms before showing any indicator. **[SNIPPET, secondary; sources disagree on the exact cutoff]** — [AWS Builder Center](https://builder.aws.com/content/3M2CqltW6KlyigfOOolCKaohj0D/stop-treating-a-spinner-as-a-default-design-loading-feedback-by-how-long-the-wait-is)
- Flutter: "you have 16ms for building, and 16ms for rendering on a 60Hz display. If latency is a concern, build and display a frame in 16ms or less… built in 8ms or less, and rendered in 8ms or less." **[READ]** — [Flutter docs source, performance best practices](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/best-practices.md)
- WCAG treats a loading animation as essential only when "interaction cannot occur during that phase." **[READ]** — [WCAG 2.2.2 source](https://github.com/w3c/wcag/blob/main/guidelines/sc/20/pause-stop-hide.html)

### Inferences
- **Touch-down feedback on the next frame.** At 60 Hz a frame is about 16.7 ms and at 120 Hz about 8.3 ms, so pressed-state feedback (scale, brightness, haptic) should start on pointer *down*, not on tap *up*, and well inside Nielsen's 100 ms. Build note: use `Listener`/`GestureDetector.onTapDown` (or a `WidgetStatesController`) to start the press animation; `onTap` fires only after the gesture arena resolves, and a competing `onDoubleTap` or scrollable ancestor delays it noticeably. Avoid double-tap recognisers on frequently tapped tiles.
- **Optimistic by default.** The app's data is local, so write to the in-memory model and animate the new state immediately, then persist in the background; on failure, roll back with a short reverse animation and an explanatory message with retry. I found no primary source to cite for optimistic UI in this session; this is standard practice presented as inference.
- **Proposed loading ladder** (combining the snippets; verify against NN/g before publishing as "NN/g says"):
  - under about 300 ms: show nothing extra, just the result;
  - about 300 ms to 1 s: keep the previous content and dim or hold it; no spinner flash;
  - 1 to 10 s: skeleton for a full screen whose layout is known (dashboard, analytics), small spinner for one tile or button;
  - over 10 s (export, backup, import): determinate progress with a cancel action.
- **Skeletons on pure black** should be very low contrast (a few percent white) with a slow, small shimmer, mirrored in Arabic (shimmer travels right to left), and switched to a static placeholder under reduced motion (section 3).
- **Start work on touch-down, not after the animation.** Kick off the query or route build when the finger lands, so a 250–300 ms transition hides the load instead of adding to it. Never add an artificial delay so an animation "has time to play".
- **Keep input alive during animation.** Do not block hit-testing during transitions; keep heavy work off the UI isolate (`compute`/isolates for analytics aggregation, database on a background isolate) so a pending animation frame is never starved; pre-cache images and shaders used by the next screen.

### Gaps
- NN/g's response-time and skeleton articles could not be opened; exact thresholds are snippet-level.
- No primary source captured for optimistic UI or for touch-latency perception thresholds below 100 ms.
- No controlled study found comparing skeleton versus spinner specifically in mobile apps with local data.

---

## 6. Performance guardrails for an animation-heavy Flutter app on mid-range Android

### Takeaway
Profile on a real, slow device in profile mode, treat the raster thread as the scarce resource (glass blur, `saveLayer`, opacity and clipping are the named offenders), and make sure nothing ticks when nobody can see it. Flutter's own docs tie lower frame cost directly to battery and thermal behaviour.

### Cited Findings
- "Almost all performance debugging… should be conducted on a physical Android or iOS device, with your Flutter application running in profile mode… You should consider checking performance on the slowest device that your users might reasonably use." **[READ]** — [Flutter docs source, UI performance](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/ui-performance.md)
- "Flutter aims to provide 60 frames per second (fps) performance, or 120 fps on devices that support it… each frame must render approximately every 16ms to avoid jank." **[READ]** — [Flutter docs source, UI performance](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/ui-performance.md)
- The performance overlay shows the raster thread (top) and UI thread (bottom); if the UI graph is red, profile Dart first; if only the raster ("GPU") graph is red, look for "unnecessary calls to `saveLayer`, intersecting opacities with multiple objects, and clips or shadows in specific situations." **[READ]** — [Flutter docs source, UI performance](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/ui-performance.md)
- "If it's a static scene that's being faded, rotated, or otherwise manipulated, a `RepaintBoundary` might help." Clipping tip: "overlay opaque corners onto a square instead of clipping to a rounded rectangle." The inspector's Slow Animations button slows animations 5×. **[READ]** — [Flutter docs source, UI performance](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/ui-performance.md)
- "`saveLayer()` allocates an offscreen buffer"; "excessive calls to `saveLayer()` can cause jank." "Opacity is another expensive operation, as is clipping." Clipping does not call `saveLayer` unless `Clip.antiAliasWithSaveLayer` is requested. Prefer applying opacity directly to an image or colour instead of wrapping in `Opacity`. **[READ]** — [Flutter docs source, performance best practices](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/best-practices.md)
- "Lowering the frame render time below 16ms might not make a visual difference, but it **improves battery life** and thermal issues." Also: consider "the lowest device you are targeting." **[READ]** — [Flutter docs source, performance best practices](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/best-practices.md)
- Intrinsic-size layout passes are a named layout cost; the docs describe how to track them in DevTools. With `AnimatedBuilder`, pass the non-animating subtree as `child` so it is built once. **[READ]** — [Flutter docs source, performance best practices](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/best-practices.md)
- Impeller: "As of the 3.27 release, Impeller is the default rendering engine for both iOS and Android API 29+"; on older Android or devices without Vulkan it "falls back to the legacy OpenGL renderer"; it precompiles shaders at engine build time, removing runtime shader-compilation jank. **[READ; this page may lag behind 3.47 — see Gaps]** — [Flutter docs source, Impeller](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/impeller.md)
- `TickerMode` "enables or disables tickers (and thus animation controllers) in the widget subtree"; it "only works if `AnimationController` objects are created using widget-aware ticker providers" such as `SingleTickerProviderStateMixin`. When disabled, tickers are muted: "time still elapses but callbacks are not invoked." **[READ]** — [widgets/ticker_provider.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/ticker_provider.dart)
- The framework's `Overlay` wraps entries in `TickerMode`, which is how routes covered by an opaque route stop ticking. **[READ, only the presence of `TickerMode` in the file was checked]** — [widgets/overlay.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/overlay.dart)
- `ZoomPageTransitionsBuilder` snapshots the entering and exiting routes by default and animates the snapshots "to improve performance of the transition"; animations inside those routes "may appear frozen" during the transition; `allowSnapshotting` turns this off per route. **[READ]** — [material/page_transitions_theme.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/material/page_transitions_theme.dart)
- `BackdropFilter` is costly because the backdrop must be rendered first and is hard to cache while content scrolls beneath it; guidance from gskinner is to avoid stacking `BackdropFilter` over your own content where an `ImageFilter.blur` on the content would do. **[SNIPPET]** — [gskinner, Flutter: Rendering Optimization Tips](https://blog.gskinner.com/?p=5994)
- Impeller gained a mechanism for sharing backdrop-filter inputs between filters (engine PR 55701). **[SNIPPET — title only]** — [Flutter engine commit](https://dart.googlesource.com/external/github.com/flutter/engine/+/ad9e4fef451a73427285826455db5fbdde502bd7%5E%21/)
- Device-specific Impeller/Vulkan slowdowns have been reported on individual mid-range phones (for example a Motorola Edge 30). **[SNIPPET]** — [flutter/flutter issue 148493](https://github.com/flutter/flutter/issues/148493)
- A blog claims Flutter 3.41 removes the Impeller opt-out on Android. **[SNIPPET, unverified, and the official doc text I read still documents the opt-out]** — [blog.devgenius.io](https://blog.devgenius.io/flutter-3-41-is-forcing-impeller-on-android-your-app-isnt-ready-cc1065d9402f)

### Inferences

Profiling routine:

- Keep two physical reference phones: one low/mid Xiaomi/Redmi and one mid Samsung A-series, both 60 Hz or with 120 Hz forced on and off. Run `flutter run --profile`, turn on the performance overlay, and record DevTools timelines for the five heaviest moments: dashboard scroll under the glass bar, sheet open over content, timeline pinch-zoom, chart range change, page push.
- Budget: at 60 Hz stay under about 8 ms UI + 8 ms raster (Flutter's own latency guidance); at 120 Hz the whole frame is about 8.3 ms, so decide per device tier whether heavy scenes target 120 or lock to 60.
- Use `debugRepaintRainbowEnabled` to find regions repainting every frame and DevTools "highlight saveLayers / offscreen layers" style toggles to count offscreen buffers. Automate one scroll and one transition with `integration_test` + `traceAction` and fail CI on regression of worst-frame and 90th-percentile raster time.
- Re-test after ten minutes of use: thermal throttling on mid-range chips shows up late, and battery-saver modes on MIUI/HyperOS and One UI may cap refresh rate (not verified here).

Likely jank sources in *this* design, and the cheap alternative:

| Effect | Risk | Guardrail |
|---|---|---|
| Liquid-glass top bar, bottom bar and sheets with real refraction (`BackdropFilter` + fragment shader) | Highest raster cost; re-renders backdrop every scroll frame | At most two glass surfaces on screen at once; small blur region (clip tightly); one shared shader; a quality tier switch (full refraction → plain blur → opaque surface with top highlight) chosen from a first-run frame-time probe and from Reduce Transparency / High Contrast |
| Many bento tiles with gradients, inner highlights and shadows | Overdraw, many layers | Bake static tile lighting into one `CustomPainter` per tile behind a `RepaintBoundary`; animate press with `Transform` and a colour change only |
| `Opacity` on large subtrees during transitions | `saveLayer` | `FadeTransition`, or fade colours directly; avoid fading subtrees that contain blur |
| Rounded-corner clipping while animating | Clip cost each frame | Draw rounded shapes (decoration) instead of clipping children where possible |
| Animated blur radius (sheet "focus pull") | Re-blur every frame | Cross-fade between unblurred and one pre-blurred state, or animate opacity of the glass layer instead of sigma |
| Timeline zoom and charts | Repaint of big canvases; text layout per frame | Cache label `TextPainter`s; draw with `drawPoints`/paths reused across frames; drive repaint with a `Listenable` passed to `CustomPainter(repaint:)` so no widget rebuilds; level-of-detail by zoom |
| Count-up numbers | Text layout every frame | Tabular figures and a fixed-width box so only paint changes |
| Layout animations (`AnimatedContainer` on size, `AnimatedSize`) in lists | Relayout of siblings every frame | Prefer transforms; animate size only for single, isolated elements |
| `setState` high in the tree on each tick | Rebuild cost on UI thread | `AnimatedBuilder`/`ListenableBuilder` with a `child`, `ValueListenableBuilder`, or repaint-only painters |

Battery, heat and off-screen work:

- **No perpetual motion by default.** Any `repeat()` controller keeps the engine producing frames at full refresh rate. Idle screens should settle to zero scheduled frames. Allow loops only while something is actually in progress (a running timer ring is fine: update it once per second or drive it at a low rate rather than every frame, unless it is the focused element).
- **Pause what is not visible.** Create controllers with `SingleTickerProviderStateMixin`/`TickerProviderStateMixin` so `TickerMode` can mute them; wrap off-screen tab bodies and collapsed sections in `TickerMode(enabled: false)` (`Offstage` alone appears not to mute tickers — see Gaps), then verify with the overlay that frames stop. For items in long lists, start loops only when visible and stop them in `dispose`/`deactivate`.
- **Stop on background.** Listen with `AppLifecycleListener`/`WidgetsBindingObserver` and stop long-running controllers when the app is not resumed; resume from wall-clock time for timers rather than accumulating ticks.
- **Respect system power state.** On battery saver or a hot device, drop to the "reduced" motion tier and the cheaper glass tier. Reading battery-saver or thermal status needs a plugin or platform channel; I did not verify a specific package, so none is named here.
- **Do not animate under the glass for no reason.** Every repaint beneath a `BackdropFilter` forces the blur to recompute; a looping animation under a glass bar is the most expensive loop possible.
- **Snapshot heavy routes during transitions.** For pushes into heavy screens, animate a snapshot of the outgoing route (the approach `ZoomPageTransitionsBuilder` uses) so glass and charts are not re-rendered per frame for the screen that is leaving.

### Gaps
- The Flutter docs page read for Impeller still describes the state "as of 3.27" (default on Android API 29+, OpenGL fallback, opt-out flag documented). I could not confirm from an official source what changed for Impeller on Android between 3.27 and 3.47 (for example removal of the opt-out, or OpenGL ES backend status), and the "Can I use Impeller?" page was not reachable.
- No measured data was found on battery or thermal cost of continuous animation or `BackdropFilter` on specific Xiaomi/Redmi or Samsung mid-range chips; the only official statement is Flutter's qualitative "improves battery life and thermal issues."
- I did not verify how MIUI/HyperOS and One UI battery or performance modes affect refresh rate or animation scales.
- The cost of custom fragment-shader refraction on Mali/Adreno mid-range GPUs under Impeller was not benchmarked or sourced; it needs an on-device spike before the glass design is locked.
- The `Offstage` doc comment at 3.47.0 points to `TickerMode` as the separate tool "to disable animations in a subtree", which implies `Offstage` alone does not mute tickers. `Visibility` was not confirmed either way. Use `TickerMode` explicitly and check with the performance overlay that frames stop.

---

## Verification pass

Checked 28 December 2026 by a second pass that tried to refute the claims an engineer would build on. Status meanings: **confirmed on page** = the text was fetched and read on the source itself (raw GitHub files at the stated tag, Apple HIG markdown pages); **confirmed by snippet** = only a web-search summary agrees, the page itself is blocked here (`www.nngroup.com`, `api.flutter.dev`, `m3.material.io`); **corrected** = the note was wrong and has been changed in place above; **unverified** = could not be checked.

| # | Claim | Status | Source |
|---|---|---|---|
| 1 | Cupertino route: `kTransitionDuration` 500 ms, incoming from `Offset(1,0)`, outgoing to `Offset(-1/3,0)`; back swipe strip `max(padding, 20.0)`, fling threshold 1.0 screen-widths/s, dropped swipe 350 ms | confirmed on page (tag 3.47.0) | https://raw.githubusercontent.com/flutter/flutter/3.47.0/packages/flutter/lib/src/cupertino/route.dart |
| 2 | Default `PageTransitionsTheme` at 3.47.0: Android → `PredictiveBackPageTransitionsBuilder`, iOS/macOS → Cupertino, Windows/Linux → Zoom | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/3.47.0/packages/flutter/lib/src/material/page_transitions_theme.dart |
| 3 | Predictive back: `_kMinScale` 0.90, `_kMargin` 8.0, `_kScaleCommit` 0.95, `_kCommitDuration` 100 ms, follows `SwipeEdge.left/right` | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/3.47.0/packages/flutter/lib/src/material/predictive_back_page_transitions_builder.dart |
| 4 | `flutter_slidable`: `useTextDirection` defaults to `true` | confirmed on page (master) | https://raw.githubusercontent.com/letsar/flutter_slidable/master/lib/src/slidable.dart |
| 5 | Under `disableAnimations`, `AnimationController` duration × 0.05; `fling()` velocity × 200 ("arbitrary… drawer widget") | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/3.47.0/packages/flutter/lib/src/animation/animation_controller.dart |
| 6 | `AnimationBehavior.preserve` is the default for `AnimationController.unbounded` and "the default for repeating animations"; loops are not shortened by the system setting | confirmed on page. Detail: `repeat()` does not change the controller's `animationBehavior` field, it simply applies no duration scale, so the practical conclusion (loops keep running) holds | same file as row 5 |
| 7 | Android engine sets `disableAnimations` from `Settings.Global.TRANSITION_ANIMATION_SCALE` compared with `0.0f`; `REDUCE_MOTION` is "NOT SUPPORTED" on Android | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/3.47.0/engine/src/flutter/shell/platform/android/io/flutter/view/AccessibilityBridge.java |
| 8 | `MediaQueryData.reduceMotion` is "new in 3.47"; read it as `MediaQuery.of(context).reduceMotion` | **corrected**. The field is absent at tags 3.47.0, 3.47.1 and 3.47.7 and present at 3.50.0, 3.50.4, stable and master, together with `MediaQuery.reduceMotionOf` / `maybeReduceMotionOf`. It is new in **3.50**. On 3.47 use `View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion`. Changed in the section 3 takeaway, three Cited Findings bullets, the `MotionPolicy` build note and one Gaps line. The 3.50 release-note entry is snippet-only | https://raw.githubusercontent.com/flutter/flutter/3.47.0/packages/flutter/lib/src/widgets/media_query.dart ; https://raw.githubusercontent.com/flutter/flutter/3.50.0/packages/flutter/lib/src/widgets/media_query.dart ; https://docs.flutter.dev/release/release-notes/release-notes-3.50.0 (snippet) |
| 9 | `dart:ui` `AccessibilityFeatures`: `boldText` iOS + Android API 31+, `reduceMotion` iOS only, `highContrast` iOS + Android API 34+, `onOffSwitchLabels` / `autoPlayAnimatedImages` / `autoPlayVideos` / `deterministicCursor` iOS only; no reduce-transparency flag | confirmed on page (tag 3.47.0) | https://raw.githubusercontent.com/flutter/flutter/3.47.0/engine/src/flutter/lib/ui/window.dart |
| 10 | WCAG: 2.3.3 is level AAA; 2.2.2 uses "more than five seconds"; general flash = 10 % of max relative luminance with darker image below 0.80; area = 25 % of any 10-degree field; 341 × 256 px estimate | confirmed on page. Detail: the 341 × 256 px figure is stated for content viewed at 1024 × 768 | https://raw.githubusercontent.com/w3c/wcag/main/guidelines/terms/20/general-flash-and-red-flash-thresholds.html ; https://raw.githubusercontent.com/w3c/wcag/main/guidelines/sc/20/pause-stop-hide.html ; https://raw.githubusercontent.com/w3c/wcag/main/guidelines/sc/21/animation-from-interactions.html |
| 11 | Apple HIG: avoid oscillation "around 0.2 Hz" (in the visionOS part of the Motion page); increase RTL font size "by about 2 points" next to all-caps Latin; paragraph = three or more lines | confirmed on page | https://developer.apple.com/design/human-interface-guidelines/motion.md ; https://developer.apple.com/design/human-interface-guidelines/right-to-left.md |
| 12 | NN/g: most animations 100–500 ms; toggle/checkbox feedback about 100 ms; modal-size changes 200–300 ms | confirmed by snippet (two independent searches) | https://www.nngroup.com/articles/animation-duration/ |
| 13 | NN/g exact phrase: at 500 ms animations "start to feel like a real drag" | unverified. One search summary reproduced the sentence, a second could not find the phrase; a qualifier was added to the bullet above. Do not quote it verbatim | https://www.nngroup.com/articles/animation-duration/ |
| 14 | Nielsen's response-time limits 0.1 s / 1 s / 10 s, from *Usability Engineering* (1993) | confirmed by snippet | https://www.nngroup.com/articles/response-times-3-important-limits/ |
| 15 | Impeller: "As of the 3.27 release… default rendering engine for both iOS and Android API 29+"; OpenGL fallback; opt-out "will be removed" in a future release | confirmed on page for the doc text. Whether this is still accurate for 3.47 stays unverified (as the researcher's Gaps already say) | https://raw.githubusercontent.com/flutter/website/main/sites/docs/src/content/perf/impeller.md |
| 16 | Flutter docs: 16 ms build + 16 ms render at 60 Hz, "8ms or less" each for latency; below 16 ms "improves battery life"; Slow Animations = 5×; tappable targets 48×48 | confirmed on page | https://raw.githubusercontent.com/flutter/website/main/sites/docs/src/content/perf/best-practices.md ; https://raw.githubusercontent.com/flutter/website/main/sites/docs/src/content/perf/ui-performance.md ; https://raw.githubusercontent.com/flutter/website/main/sites/docs/src/content/ui/accessibility/index.md |
| 17 | `intl`: `ar` has `ZERO_DIGIT '0'`, `.` and `,`; `ar_EG` has `ZERO_DIGIT '\u0660'`, separators `\u066B` / `\u066C`; no `ar_MA` entry | confirmed on page for the data. That `ar_MA` "silently falls back to `ar`" at run time was not tested (unverified) | https://raw.githubusercontent.com/dart-lang/i18n/main/pkgs/intl/lib/number_symbols_data.dart |
| 18 | `FontFeature.tabularFigures()` = OpenType `tnum` | confirmed by snippet | https://api.flutter.dev/flutter/dart-ui/FontFeature/FontFeature.tabularFigures.html |

Still open after this pass (searched, nothing usable found): whether Android's "Remove animations" toggle writes all three scales (window, transition, animator) to 0 on stock Android and on OEM skins. An extended search returned only how-to articles; no AOSP or Android developer source. The engine reads only the transition scale (row 7), so this decides whether Flutter's `disableAnimations` actually fires on a given phone; test on device with `adb shell settings get global transition_animation_scale` before and after the toggle.

Not rechecked in this pass: all Material (material.io) rules, the gskinner / Impeller PR snippets, the research-study citations in section 4, the skeleton/spinner thresholds in section 5, `Dismissible` / `Slider` / `Icon` / `SlideTransition` RTL behaviour, and `TickerMode` / `Overlay` behaviour. Their original READ / SNIPPET labels stand.
