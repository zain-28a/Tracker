# Micro-interactions, gestures and screen transitions in acclaimed apps (for the Tracker app, Flutter 3.47, Android first)

Research date: 28 December 2026.

**How to read the evidence tags**

- **[READ]** = the source page itself was fetched in this session (through a fetch tool that summarises pages with a small model; quotes are as that tool returned them, and one formula it returned looks garbled, flagged below).
- **[SNIPPET]** = the claim comes only from a web-search result summary; the source page was *not* opened. Treat as unverified.
- **[PROPOSED]** = my own starting value or design judgement, not a sourced fact. Tune on device.

**Network limits in this session.** Fetch worked for `developer.apple.com`, `developer.android.com` and `pub.dev`. Fetch failed (host not allowed) for `benji.org`, `culturedcode.com`, `www.nngroup.com` and `docs.flutter.dev`; everything attributed to those sites is [SNIPPET]. To verify them the hosts must be allowed in the session's network settings.

---

## 1. Which apps are repeatedly cited for interaction craft, and what exactly do they do?

### Takeaway
Apple's own award citations reward a small, repeatable set of mechanics rather than spectacle: one-gesture reachability (iA Writer's swipe right for library, left for preview), haptics tied to a specific physical object (PowerWash nozzle, (Not Boring) Camera dials, Denim), sound paired with each transition (CapWords), and from 2026 onward "best-in-class Liquid Glass integration" (Moonlitt, Tide Guide). Designer write-ups (Family, Not Boring, Duolingo, Things) add the rebuildable details: trays that change height per step, labels that morph instead of swapping, a button face that sinks onto its own lip, and a draggable "plus" that inserts where it is dropped.

### Cited Findings

**Apple Design Awards, Interaction and Delight & Fun, 2023 to 2026 (all [READ] on Apple's award pages)**

- 2026 Interaction app winner: Moonlitt (Flipping Hues), cited for "best-in-class Liquid Glass integration, and easy onboarding". Finalists: The Outsiders (from the Gentler Streak team; "Training Readiness Score, a beautiful data visualization") and Tide Guide ("integrates the new design and Liquid Glass, adding extra polish to data presentation and custom animations"; "palette is even designed to match the color of the sky throughout the day"). Tide Guide also won Visuals and Graphics. — [Apple Design Awards 2026](https://developer.apple.com/design/awards/)
- 2026: (Not Boring) Camera is a Visuals and Graphics finalist: "all giant buttons and haptic scroll wheels that make it fun to dial in focal points and precision settings". PowerWash Simulator is cited for "specific haptic feedback for each hose nozzle". Is This Seat Taken? is cited because "Tapping objects in each scene produces playful and unexpected responses, and the interface hides its own Easter eggs". Structured is a 2026 Inclusivity finalist. — [Apple Design Awards 2026](https://developer.apple.com/design/awards/)
- 2025 Interaction: app winner Taobao (visionOS; "smooth interactions, transitions, and intuitive controls"); finalists iA Writer ("swiping right to access your library and left to preview a document") and Mela ("Timers integrate with the Dynamic Island"). Delight and Fun: CapWords ("each flash card transition is accompanied by a real-world sound"); Denim ("custom haptics, intelligent cropping, and cool depth effects"). Opal is a 2025 Social Impact finalist. — [Apple Design Awards 2025](https://developer.apple.com/design/awards/2025/)
- 2024 Interaction: winners Crouton ("effortless series of interactions mean people can keep their focus on the counter rather than their screen") and Rytmos ("simple drag gestures"); finalists include Arc Search and Procreate Dreams ("every interaction ... feels polished"). Gentler Streak won Social Impact ("subtle and consistently pleasing design language"; Monthly Summary "less about hard comparisons and more about progress"). Copilot Money is an Innovation finalist. Apple's category definition: "intuitive interfaces and effortless controls that are perfectly tailored to their platform." — [Apple Design Awards 2024](https://developer.apple.com/design/awards/2024/)
- 2023 Interaction: Flighty won, cited for "incredible Live Activities and Dynamic Island integration", "key information where you need it most" and "a look that mirrors time-honored airport design conventions". Duolingo won Delight and Fun (redesign, quests, streak). Gentler Streak was a Visuals and Graphics finalist. — [Apple Design Awards 2023](https://developer.apple.com/design/awards/2023/)

**Named apps: mechanics from designer write-ups**

- Things 3, Magic Plus: the add button is draggable; "Drag the Magic Plus Button anywhere you'd like in a list, and your new to-do will be inserted where you drop it"; dropping on an Inbox target in the bottom-left corner sends it to the Inbox from any list; dragging to the left edge of a project creates a heading; in Upcoming it can be dropped on a day. Multi-select: "select multiple headings with a swipe to the left, then drag and drop them". [SNIPPET] — [Cultured Code support](https://culturedcode.com/things/support/articles/2803582/); [Curtis McHale](https://curtismchale.ca/2020/10/26/magic-button-things-3)
- Things 3.25 for Mac reportedly added touch gestures for a touchscreen MacBook Pro (November 2026). [SNIPPET, recent, not confirmed on source] — [MacRumors](https://macrumors.com/2026/11/24/things-3-25-for-mac-gains-touch-gestures)
- Family wallet: three stated principles, simplicity, fluidity, delight. The "tray" system reveals features in context (approving a swap opens a tray from the swap screen itself) and enforces rules such as "varying tray heights for clear progression" and adaptive theming. Buttons morph their label ("Continue" to "Confirm") to flag a critical step. Delight is framed as emotional experience, not entertainment. [SNIPPET from a repost; the original at benji.org could not be fetched] — [repost of Benji Taylor's "Family Values"](https://news.lavx.hu/article/redefining-crypto-ux-how-family-wallet-masters-simplicity-fluidity-and-delight)
- Not Boring apps: "designed like a game using 3D, animation, physics, haptics, and sounds"; the Habits checkbox is "an interactive event replete with explosive 3D animations, custom sounds, and playful haptics", authored in Blender and built in SceneKit; sound changes with scroll direction between the three menus; skins restyle the whole app. Andy Allen says many users report "it's the sound design that makes it for them". [SNIPPET] — [Apple, Behind the Design: (Not Boring) Habits](https://developer.apple.com/news/?id=9ab1g4r3); [Andy Allen on X](https://x.com/asallen/status/1783544581415661874); [andy.works](https://www.andy.works/)
- Duolingo button: the face "physically compresses downwards, flattening its 3D depth"; a community Rive rebuild puts the face on a second shape "moved down 9 points: that gap is the 3D lip". [SNIPPET; community reconstructions, not Duolingo's own spec] — [60fps.design](https://60fps.design/shots/duolingo-button-tactile-interaction); [Rive Masterclass](https://www.rivemasterclass.com/rive-animations/duo-circle)
- Gentler Streak: "playful story recaps, featuring staggered reveals, springy card navigation, and dynamic color changes on sliders and progress indicators". [SNIPPET] — [60fps.design](https://60fps.design/apps/gentler-streak)
- Copilot Money: a design-system scrape lists 400 ms as the dominant micro-interaction duration; reviewers say "charts animate smoothly". [SNIPPET; third-party scrape, low confidence] — [stylr.dev](https://stylr.dev/styles/copilot-money); [stackswitch review](https://stackswitch.app/review/copilot-money)
- Telegram swipe-to-reply: rubber-band drag, one haptic at the threshold, spring return. A third-party pull request that claims to read Telegram's source gives iOS thresholds of 45 and 60 points, a rubber band of "100 × 0.4" with a cap of 180, one heavy impact when progress reaches 1, and 50 dp with a keyboard-tap haptic on Android. [SNIPPET; one contributor's reading, unverified] — [GitHub PR](https://github.com/razzant/ouroboros/pull/2052)
- Airbnb (May 2025 redesign): animated 3D icons shipped in a custom "Lava" micro-video format with alpha, Display P3 and a custom renderer on web, iOS and Android. [SNIPPET; secondary sources only] — [Medium deep dive](https://medium.com/@waldobear002/airbnbs-new-lava-icon-format-a-technical-deep-dive-b2604626c7e0)

**Apple's own foundation that these apps build on (WWDC18 "Designing Fluid Interfaces", [READ])**

- Respond on touch down, confirm on touch up: "the button should highlight immediately when I touch down on it... But, we shouldn't confirm the tap until my touch goes up." Dragging off cancels; dragging back re-highlights. Add an invisible margin around tap targets. — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Swipe recognition hysteresis "is usually 10 points in iOS". Content stays attached to the finger and keeps its grab offset ("never use the center of the image as the dragging point"). — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Springs are described by damping (100% = no overshoot) and response. "We recommend starting with 100% damping." Music uses 100% damping for tap-to-present and 80% for swipe-to-dismiss, because "if the gesture ... itself has momentum, then you should reward that momentum with a little bit of overshoot." — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Choose the resting point by projecting momentum, not by nearest position; reuse the scroll deceleration rate. Enter and exit along the same path. Double-tap recognisers add about half a second of delay to single taps. — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)

### Inferences

Catalogue with fit judgement for the Tracker (verdicts are [PROPOSED]):

| Pattern | Where it comes from | Fit for the Tracker |
|---|---|---|
| Draggable "plus" that inserts at the drop point, with corner drop targets | Things 3 | **Strong.** Drop on a timeline branch, a day, or a tracker tile. Signature gesture; always keep plain tap as the default path. |
| Tray sheets whose height changes per step, with a label that morphs instead of a second sheet | Family | **Strong.** Matches Apple's rule "display only one sheet at a time" (section 2). Use for add tracker, log entry, timer setup. |
| Press that sinks a lit, 3D tile onto its shadow lip | Duolingo, Not Boring | **Strong** for bento tiles, since they are already lit from above. Reserve the deepest travel for the primary white button. |
| Per-object haptic vocabulary plus optional sound | Not Boring, PowerWash, Denim, CapWords | **Strong**, with a user toggle and with caution on Android device variance (section 7). |
| One-gesture reach to neighbours (swipe right = library, left = preview) | iA Writer | **Medium.** Conflicts with edge-swipe back and with the horizontal timeline; mirror for Arabic. |
| Explosive 3D completion event on a checkbox | Not Boring Habits | **Use once per meaningful milestone**, not on every check (see section 6 on frequency). |
| Data colour that follows context (sky colour through the day) | Tide Guide | **Weak** here: the brief reserves colour for the user's data. |
| Swipe-to-reply style rubber band with one threshold haptic | Telegram | **Strong** as the general recipe for every threshold gesture (swipe actions, pull to add). |

- The awards say little about parameters; the repeatable lesson is restraint plus platform fit. The 2026 citations show Liquid Glass integration quality is now itself an award criterion on Apple platforms.

### Gaps
- No rebuildable mechanics were found in this session for Apple Fitness rings, Apple Weather, Apple Clock, Linear mobile, Arc Search, Amie, Structured, Opal or Flighty beyond the award citations. Searches returned nothing specific; I am not reporting details from memory.
- Family's original article and Cultured Code's gesture page could not be opened, so the tray rules and Magic Plus details rest on snippets.
- No primary source for Telegram's thresholds, Duolingo's press travel, or Airbnb's transition specifications.
- The 2025 and 2026 award pages do not explain jury reasoning beyond the citation paragraph.

---

## 2. Sheets and navigation: detents, interactive dismissal, zoom transitions, shared elements, predictive back, interruptibility

### Takeaway
Both platforms now publish usable numbers. Apple: partial-height sheets in iOS 26 are inset glass that turns opaque and anchors to the edges at full height, detents are medium (about half) and large plus custom, and zoom transitions are "continuously interactive" and can be grabbed at any moment. Android: predictive back scales the surface to 90% with an 8 dp edge margin, fades content through at 35% progress, and uses published interpolators. Flutter 3.47 gives predictive back by default on Android, but it is a per-route builder with known visual gaps, and the first-party Cupertino sheet has no confirmed detent support.

### Cited Findings

**iOS sheets**

- Detents: "The system defines two detents: large is the height of a fully expanded sheet and medium is about half of the fully expanded height. Sheets can have one or more custom detent values." A resizable sheet "expands when people scroll its contents or drag the grabber"; the grabber can be tapped "to cycle through the detents". [READ] — [HIG Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets.md)
- "Support swiping to dismiss a sheet... If people have unsaved changes in the sheet when they begin swiping to dismiss it, use an action sheet to let them confirm." "Display only one sheet at a time from the main interface." Sheets on iPhone can be nonmodal (Notes formatting sheet). Button placement guidance was updated on 24 March 2026 (Cancel leading, Done trailing; never Cancel, Done and Back together). [READ] — [HIG Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets.md)
- iOS 26: "partial height sheets are inset by default with a Liquid Glass background. At smaller heights, the bottom edges pull in, nesting in the curved edges of the display. When transitioning to a full height sheet, the glass background gradually transitions, becoming opaque and anchoring to the edge of the screen." Example detents in Apple's code: `[.height(180), .medium, .large]`. [READ] — [WWDC25 session 323](https://developer.apple.com/videos/play/wwdc2025/323/)
- "Sheets can also directly morph out of buttons that present them" (toolbar item as `matchedTransitionSource`, sheet content with `.navigationTransition(.zoom(sourceID:in:))`). [READ] — [WWDC25 session 323](https://developer.apple.com/videos/play/wwdc2025/323/)
- When a sheet is dragged upward, "Liquid Glass subtly recedes, becoming more opaque and gently growing in size"; for interrupting tasks "pair Liquid Glass with a dimming layer". Action sheets now "spring from the action itself". [READ] — [WWDC25 session 356](https://developer.apple.com/videos/play/wwdc2025/356/)

**Zoom transition (iOS 18) and interruptibility**

- "The cell you tap morphs into the incoming view"; it is "continuously interactive, allowing you to grab and drag it around, from the beginning or during the transition." Use it "in places where you have a large cell to zoom from". The same API works for `fullScreenCover` and `sheet`. [READ] — [WWDC24 session 10145](https://developer.apple.com/videos/play/wwdc2024/10145/)
- Interruption model: "the system never cancels an interrupted push. Instead, the push is always converted into a pop." "Just call push, regardless of whether a transition is running or not." "Keep temporary transition state to a minimum." Gesture handoff: an interactive spring while dragging, then a normal spring on release, preserves velocity. [READ] — [WWDC24 session 10145](https://developer.apple.com/videos/play/wwdc2024/10145/)
- The transcript does not describe pinch or swipe-down dismissal of zoom transitions; it mentions only the back button and "an interactive swipe". [READ] — [WWDC24 session 10145](https://developer.apple.com/videos/play/wwdc2024/10145/)

**Spring vocabulary for all of the above**

- Apple's two-parameter spring: perceptual duration (seconds) and bounce (−1 to 1). Bounce 0 is the general default; about 0.15 is "a little more brisk"; about 0.3 has "noticeable bounciness"; "be cautious about using values higher than around 0.4". Apple's sample values: `.spring(duration: 0.5)`, `.spring(duration: 0.5, bounce: 0.15)`, `.spring(duration: 0.6, bounce: 0.2)`. Add bounce for motion "that plays at the end of a gesture". [READ] — [WWDC23 session 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Conversion: mass = 1, stiffness = (2π ÷ duration)². [READ] — [WWDC23 session 10158](https://developer.apple.com/videos/play/wwdc2023/10158/). Damping (corrected in the verification pass): for bounce ≥ 0, damping = ((1 − bounce) × 4π) ÷ duration. The session page's text still prints the garbled "1 − 4π × bounce ÷ duration", which is dimensionally inconsistent; do not use it. The corrected form is the one Flutter's own `SpringDescription.withDurationAndBounce` implements (damping ratio = 1 − bounce, damping = ratio × 2√(mass × stiffness)). The negative-bounce case is unverified: sources disagree, so avoid negative bounce or use Flutter's constructor.
- Springs are "the only type of animation that maintains continuity both for static cases and cases with an initial velocity"; an interrupted spring carries its current velocity to the new target. Do not wait for settling duration before allowing the next interaction. [READ] — [WWDC23 session 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)

**Android predictive back (official design numbers, all [READ])**

- Full-screen surface: exit scale 100% → 90%; enter scale 110% → 100%; exit fade reaches 0% and enter fade starts at the **35% progress threshold** ("At the 35% mark, neither screen is showing"). Interpolator for the quick exit: (.1, .1, 0, 1), "to match the interpolator used for the SystemUI animations". — [Android predictive back design](https://developer.android.com/design/ui/mobile/guides/patterns/predictive-back)
- Shared-element (detached surface) preview: surface scales to a minimum of 90%; margins 5% of width each side; leave an **8 dp** gap from the screen edge; maximum X shift = ((screen width ÷ 20) − 8) dp; maximum Y shift = ((available height ÷ 20) − 8) dp, mapped with a decelerate interpolator. — [Android predictive back design](https://developer.android.com/design/ui/mobile/guides/patterns/predictive-back)
- Gesture progress must not be used linearly: feed it through `STANDARD_DECELERATE` or `PathInterpolator(0f, 0f, 0f, 1f)` "so that the gesture is more apparent in the beginning". — [Android predictive back design](https://developer.android.com/design/ui/mobile/guides/patterns/predictive-back)
- Fling to commit: the system "absorbs that velocity by momentarily animating the surface toward its maximum preview state before running the commit animation". Cancel: the surface "swiftly" returns to edge-to-edge. A "subtle overshoot to absorb some of the spring tension" is suggested when a detail collapses back into a list item. The design should not suggest that back dismisses the item in the swipe direction. Do not place touch targets fully under the system gesture insets. — [Android predictive back design](https://developer.android.com/design/ui/mobile/guides/patterns/predictive-back)
- The official page gives no corner radius. Third-party reports conflict: one says AOSP's cross-activity animation uses a constant 32 dp radius; another measured 7.5 dp and a minimum scale of 0.86 on "Android 17". [SNIPPET, conflicting, unverified] — [Metrolist PR](https://github.com/MetrolistGroup/Metrolist/pull/5954); [v3ray PR](https://github.com/303562915/v3ray/pull/103)

**Flutter status**

- `PredictiveBackPageTransitionsBuilder` is now the default Android page transition; outside a back gesture it falls back to `FadeForwardsPageTransitionsBuilder`; older Android versions fall back to fade-forwards. Docs page last updated 29 September 2026. [SNIPPET for the docs page; verification pass confirmed in the Flutter source that the default is `ZoomPageTransitionsBuilder` at tag 3.35.0 and `PredictiveBackPageTransitionsBuilder` from tag 3.38.0 through 3.47.0, so the first stable release with the new default is 3.38. Predictive back itself needs Android 14 ("U") or later.] — [Flutter breaking change note](https://docs.flutter.dev/release/breaking-changes/default-android-page-transition)
- Known gaps: an issue filed 23 December 2026 reports that the builder "differs visibly from Android 16 cross-activity back animation", including a cancel animation that jumps vertically (closed as duplicate of tracking issue #153577). A design issue states predictive back "is modeled as a per-page transition builder, which cannot coordinate route pairs or nested navigators", leaving `CupertinoPageRoute` unable to take part on Android. A pull request adds device corner radii to the transitions. [SNIPPET] — [issue 199240](https://github.com/flutter/flutter/issues/199240); [issue 195562](https://github.com/flutter/flutter/issues/195562); [PR 181326](https://github.com/flutter/flutter/pull/181326)
- `CupertinoSheetRoute` / `showCupertinoSheet` arrived in Flutter 3.29 with drag-to-dismiss and nested navigation; `enableDrag` came in 3.32; 3.44 added `scrollableBuilder` so inner scrolling coordinates with the sheet drag, and deprecated `builder` (corrected in the verification pass: `showCupertinoSheet`'s `pageBuilder` was already deprecated earlier, "after v3.33.0-0.2.pre", and is marked deprecated at tag 3.35.0). The sheet source has no detent API at any tag through 3.47.0. [SNIPPET for the blog posts; versions confirmed in the Flutter source] — [What's new in Flutter 3.29](https://flutter.dev/blog/whats-new-in-flutter-3-29); [3.32](https://flutter.dev/blog/whats-new-in-flutter-3-32); [3.44](https://flutter.dev/blog/whats-new-in-flutter-3-44)
- A packages-repo fix titled "Fix predictive back transition during CupertinoSheet drag" exists, which shows the two gestures interact. [SNIPPET] — [flutter/packages PR 12705](https://github.com/flutter/packages/pull/12705)
- `smooth_sheets` 1.4.0 (published about 35 days before 28 Dec 2026, publisher norelease.dev): `SheetSnapGrid` snapping, `PagedSheet` (a navigation stack inside one sheet, works with go_router), `SheetKeyboardDismissBehavior`, and iOS-style `CupertinoModalSheetRoute`/`CupertinoModalSheetPage`. Predictive back is not mentioned on its page. [READ] — [pub.dev smooth_sheets](https://pub.dev/packages/smooth_sheets)
- `modal_bottom_sheet` 3.0.0 was published about 2 years ago; iOS 13-style sheet with previous-route scaling; its roadmap lists initial size as unsupported and hero animations as unsupported. [READ] — [pub.dev modal_bottom_sheet](https://pub.dev/packages/modal_bottom_sheet)
- `heroine` 0.7.2+2 (publisher whynotmake.it, about 40 days old; 1.0.0-dev.3 prerelease): spring-based hero flights, `DragDismissable`, `HeroineVelocity` to hand gesture velocity to the flight, `continuouslyTrackTarget` for mid-flight redirect. Stated limit (wording corrected in the verification pass to the page's own): "When a route is popped via a user gesture (like iOS back swipe), `Heroine` will not perform any transition animation." [READ] — [pub.dev heroine](https://pub.dev/packages/heroine)
- `animations` 3.0.0 (flutter.dev, about 4 months old): container transform, shared axis, fade through, fade. Page gives no durations. [READ] — [pub.dev animations](https://pub.dev/packages/animations)
- `motor` 2.0.0 (whynotmake.it, about 18 days old): `CupertinoMotion` presets `.smooth()`, `.snappy()`, `.bouncy()`, `.interactive()`; default is 0.5 s with no bounce; custom `CupertinoMotion(duration:, bounce:)`; velocity tracking on by default; per-dimension simulations for `Offset`, `Size`, `Rect`. [READ] — [pub.dev motor](https://pub.dev/packages/motor)

### Inferences

Recommended builds ([PROPOSED] unless a number is cited above):

1. **Tracker sheet ("tray")**: inset glass card at partial height with side and bottom margins, detents at a compact custom height, about half, and full; at full height the glass cross-fades to opaque black and the margins go to zero (Apple's rule above). Drive position with a spring of duration 0.5, bounce 0 on tap-open and bounce about 0.15 to 0.2 on finger release (Apple's 100% / 80% damping rule). Pick the detent by projected position, not nearest. Build on `smooth_sheets` (`SheetSnapGrid`, `PagedSheet` for multi-step trays) with a custom glass background; the first-party Cupertino sheet has no confirmed detents.
2. **Tile to detail zoom** (bento tile opens tracker detail): a spring-driven shared-element morph that can be grabbed mid-flight and dragged back. `heroine` gives spring flights, drag-dismiss and velocity handoff; note its stated limit that gesture-driven pops skip the animation, so the Android back gesture needs custom work.
3. **Android back**: keep the framework default for ordinary pushes. For the tile-zoom routes, implement the official detached-surface spec yourself: scale to 0.90, 8 dp margin, X shift ((width ÷ 20) − 8) dp, decelerate-mapped progress, then collapse into the tile with a slight overshoot. For a spring with duration 0.5 s and bounce 0, mass 1 gives stiffness ≈ 158 and critical damping ≈ 25.1 (computed from Apple's stiffness formula; damping is 2√stiffness).
4. **RTL**: Android's back gesture works from both edges, so the preview shift direction must follow the swipe edge, not the text direction. An iOS-style edge-swipe back should start from the right edge in Arabic. Test both.
5. Never stack two sheets; morph the content of one tray (Family) and follow Apple's "one sheet at a time".

### Gaps
- No Apple-published pixel values were found for the iOS 26 sheet inset margin, sheet corner radius, the dismissal velocity threshold, or the zoom transition's spring.
- Resolved in the verification pass: predictive back became the Android default in stable 3.38 (Flutter source). Still open: whether 3.47 specifically still has the cancel-jump defect.
- Could not confirm whether `smooth_sheets` handles Android predictive back. (Resolved in the verification pass: `CupertinoSheetRoute` has no detents in the 3.47.0 source.)
- AOSP corner radius for the predictive-back preview is unresolved (32 dp versus 7.5 dp reports).
- Resolved in the verification pass: Flutter's `SpringDescription.withDurationAndBounce({Duration duration = 500 ms, double bounce = 0.0})` exists in the framework source (`packages/flutter/lib/src/physics/spring_simulation.dart`) and uses mass 1, stiffness = 4π² ÷ duration², damping ratio = 1 − bounce for positive bounce.

---

## 3. List interactions: swipe actions, reorder, pull to refresh / pull to add, context menus with preview, multi-select by drag

### Takeaway
The best-documented recipe is the same for every threshold gesture: track the finger one to one after about 10 points of hysteresis, rubber-band past the limit, fire exactly one haptic when the commit threshold is crossed, and spring back or commit using release velocity. Flutter covers swipe actions and reorder with maintained packages, but native-feeling context menus with a preview and Things-style pull-to-add are custom work on Android.

### Cited Findings

- iOS swipe hysteresis is "usually 10 points"; avoid end-only swipe recognisers for live feedback; detect competing gestures in parallel and cancel the losers. [READ] — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Rubber-banding: the interface should be "gradually and softly letting you know that there's nothing there" while still tracking, then use "elasticity to pull back". [READ] — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- Telegram-style threshold swipe (reported): rubber band, single haptic at threshold, spring return; iOS thresholds reported as 45 and 60 points, Android 50 dp. [SNIPPET, unverified] — [GitHub PR](https://github.com/razzant/ouroboros/pull/2052)
- Things: swipe left on rows to enter multi-select, then drag the group; long-press a heading to lift and move it; on iPad, drag to-dos between lists and "insert them exactly in the desired spot". [SNIPPET] — [Cultured Code support](https://culturedcode.com/things/support/articles/2803582/)
- Haptic meanings to map onto list gestures: Selection = "a UI element's values are changing"; Impact light/medium/heavy = collision of small/medium/large objects; Rigid and Soft variants; Success/Warning/Error = outcome of a task. "Avoid overusing haptics... the best haptic experience is one that people may not be conscious of, but miss when it's turned off." [READ] — [HIG Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics.md)
- `flutter_slidable` 5.3.0 was published 4 days before 28 Dec 2026. Motions: `BehindMotion`, `DrawerMotion`, `ScrollMotion`, `StretchMotion`. `DismissiblePane` gives full-swipe commit with `onDismissed`, `confirmDismiss`, `closeOnCancel`. Default `extentRatio` 0.5. Right-to-left is supported through start and end panes. "Version 5 requires Flutter 3.47 and an app that uses material_ui." Default thresholds are not stated on the page. [READ] — [pub.dev flutter_slidable](https://pub.dev/packages/flutter_slidable)
- Flutter's built-in `Dismissible` uses a private fallback `_kDismissThreshold = 0.4` (40% of extent) for any direction missing from `dismissThresholds`. [SNIPPET originally; confirmed in the Flutter source in the verification pass] — [Dismissible.dismissThresholds](https://api.flutter.dev/flutter/widgets/Dismissible/dismissThresholds.html); [dismissible.dart](https://codebrowser.dev/flutter/flutter/packages/flutter/lib/src/widgets/dismissible.dart.html)
- `super_context_menu` 0.9.1 was published about 18 months ago (prerelease 0.10.0-dev.2): native system context menu on iOS, Flutter-drawn menu on Android, custom lift image and preview, can transition into native drag and drop; uses Rust internally (precompiled binaries are downloaded if Rust is absent; build integration installs NDK targets). [READ] — [pub.dev super_context_menu](https://pub.dev/packages/super_context_menu)
- `pull_down_button` 0.10.2 is **discontinued** (published 2 years ago); its page names `cupertino_ui` as the replacement and warns that it only visually approximates the native menu and that blur is not guaranteed. [READ] — [pub.dev pull_down_button](https://pub.dev/packages/pull_down_button)
- `cupertino_ui` 1.1.8 (flutter.dev, about 21 days old) is the Cupertino library "decoupled from the flutter/flutter repository"; its page lists `CupertinoContextMenu` and `CupertinoSlidingSegmentedControl`; it does not mention Liquid Glass or iOS 26 styles. [READ] — [pub.dev cupertino_ui](https://pub.dev/packages/cupertino_ui)
- iOS 26 menus: "the bubble simply pops open to reveal the content contained within... keeps everything right where you just tapped"; larger glass surfaces get "deeper, richer shadows" and "more pronounced lensing". Menus should use a symbol once per group of related actions. [READ] — [WWDC25 session 219](https://developer.apple.com/videos/play/wwdc2025/219/); [WWDC25 session 356](https://developer.apple.com/videos/play/wwdc2025/356/)

### Inferences

Recommended builds ([PROPOSED] values marked):

1. **Swipe actions on entries and tasks**: `flutter_slidable` with `StretchMotion` or `BehindMotion` and a `DismissiblePane` for full-swipe commit. Fire one selection haptic when the full-swipe threshold is crossed in either direction and visually "arm" the action (icon scales, pane fills). Start values to tune: reveal when dragged past roughly a third of the pane, full-swipe commit near half the row width [PROPOSED; the package's defaults could not be read]. Use start/end panes so Arabic mirrors automatically.
2. **Drag to reorder**: Flutter's `ReorderableListView` with a custom `proxyDecorator` for the lift (scale up slightly, stronger top light and deeper shadow on the 3D tile), a medium impact haptic on lift and a light one on each slot change [PROPOSED; these Flutter API names are from memory and were not re-verified in this session]. Neighbours should move with a spring, not a fixed curve.
3. **Pull to add / Magic Plus**: custom. An overscroll-driven header for pull-to-add, and a draggable floating add button (an `OverlayEntry` following the pointer with a live insertion gap in the list, plus an Inbox drop target in the bottom corner on the leading side). No package was found that does this.
4. **Long-press preview menu on Android**: custom overlay route: lift the tile (scale slightly up, blur and dim the rest), pop the menu from the tile's edge with a spring, and let the same press continue into a drag. `super_context_menu` is an option but is 18 months stale and adds a Rust toolchain; treat it as a risk.
5. **Multi-select by drag**: custom gesture recogniser over the list; one selection haptic per row crossed.

### Gaps
- No Apple-published numbers for iOS swipe-action reveal and full-swipe thresholds, long-press duration for context menus, or the lift scale used when reordering were found. Do not treat any such number as official.
- `flutter_slidable` default `openThreshold`, `closeThreshold` and `dismissThreshold` values were not on the package page.
- Pull-to-refresh distances (iOS or Material) were not researched to a primary source in this session.
- `ReorderableListView.proxyDecorator`, `ReorderableDragStartListener` and `CupertinoContextMenu` behaviour were not verified (search returned nothing; `api.flutter.dev` not fetched).

---

## 4. Press feedback: scale and opacity, press-in versus release, morphing buttons, sliding thumbs, Liquid Glass touch response

### Takeaway
Apple's rules are precise in behaviour though not in pixels: highlight instantly on touch down, confirm on touch up, let the control "lift" into glass while touched, light it from under the fingertip with a glow that spreads to neighbouring glass, and morph between controls instead of cross-fading. Liquid Glass's `interactive` behaviour is officially "scaling, bouncing, and shimmering". None of these come with published scale factors, so the numbers must be tuned by eye.

### Cited Findings

- Touch down highlights immediately; touch up confirms; dragging off cancels and dragging back re-arms; give targets an extra invisible margin. [READ] — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- "Liquid Glass responds to interaction by instantly flexing and energizing with light"; it has "an inherent gel-like flexibility". "Elements can even lift up into Liquid Glass temporarily... This lets the resting state stay visually quiet, while it comes to life on touch." [READ] — [WWDC25 session 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Glow: "the material illuminates from within... Starting right under your fingertips, the glow spreads throughout the element and onto any Liquid Glass elements nearby." [READ] — [WWDC25 session 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Appearance and disappearance: "Instead of fading, Liquid Glass objects materialize in and out by gradually modulating the light bending and lensing." Between states, glass "dynamically morphs between the controls in each context". [READ] — [WWDC25 session 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- `.glassEffect(.regular.interactive())`: "Glass reacts to user interaction by scaling, bouncing, and shimmering, matching the effect provided by toolbar buttons and sliders." Button styles `.glass` and `.glassProminent`. Morphing between glass shapes uses `GlassEffectContainer` plus `glassEffectID`; "glass can not sample other glass", so nearby glass must share one container. [READ] — [WWDC25 session 323](https://developer.apple.com/videos/play/wwdc2025/323/)
- "Controls like toggles, segmented pickers, and sliders now transform into liquid glass during interaction." A transparent lens is used "where the transparent liquid lens can be seen through to precisely observe the value underneath it." [READ] — [WWDC25 session 323](https://developer.apple.com/videos/play/wwdc2025/323/); [WWDC25 session 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Touch gets a stronger response than pointer: "the movement of Liquid Glass responds to direct touch interaction with greater emphasis... but produces a more subdued effect when a person interacts using a trackpad." [READ] — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- Tint only primary actions: "Avoid tinting all your elements... If you want to imbue color into your app, do it in the content layer instead." Regular and Clear glass variants "should never be mixed". [READ] — [WWDC25 session 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Accessibility behaviour to copy: Reduce Transparency makes glass "frostier"; Increase Contrast makes elements "predominantly black or white" with a contrasting border; Reduce Motion "decreases the intensity of some effects and disables any elastic properties". [READ] — [WWDC25 session 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Shape rule for nested press targets: fixed, capsule (radius = half the height) and concentric (parent radius minus padding) shapes. [READ] — [WWDC25 session 356](https://developer.apple.com/videos/play/wwdc2025/356/)
- 3D button press: the face sinks onto a lower shape; a community rebuild uses a 9-point lip. [SNIPPET] — [Rive Masterclass](https://www.rivemasterclass.com/rive-animations/duo-circle)
- Family morphs a button's label ("Continue" → "Confirm") to mark a critical step instead of presenting a new control. [SNIPPET] — [repost of Family Values](https://news.lavx.hu/article/redefining-crypto-ux-how-family-wallet-masters-simplicity-fluidity-and-delight)
- Simple feedback such as a checkbox or toggle should take roughly 100 ms. [SNIPPET] — [NN/g animation duration](https://nngroup.com/articles/animation-duration)

### Inferences

Recommended press system for the Tracker ([PROPOSED] numbers; no official scale factors exist in the sources):

- **Bento tile**: on pointer down, immediately (no delay) spring to scale about 0.97, lower the top-edge highlight and shorten the drop shadow so the tile reads as pushed into the black surface. On release, spring back with a small overshoot (bounce about 0.2 to 0.3, staying under Apple's 0.4 caution). Press-in should be faster than release: a short stiff spring in, a softer one out. If the finger is released before the press-in finishes, let the press-in complete to a minimum depth so quick taps still show feedback.
- **Primary white button**: Duolingo-style sink of a few logical pixels onto a grey lip plus a rigid impact haptic on down; label morph (cross-blur of old and new text) for state changes such as Start → Stop.
- **Glass bars and sheet controls**: scale up slightly while touched (Apple says glass "lifts"), add a radial highlight centred on the touch point that follows the finger and bleeds into adjacent glass elements, and remove elasticity when the system "reduce motion" setting is on.
- **Segmented control and toggles**: a sliding thumb that becomes a clear lens while dragged, with a selection haptic per segment crossed. `CupertinoSlidingSegmentedControl` (in `cupertino_ui`) gives the sliding mechanics; the glass lens during drag is custom shader work.
- Build: one shared `Pressable` widget using a `Listener` for raw pointer down (not `onTap`, which waits), driven by a spring controller (`motor`'s `CupertinoMotion` presets, or Flutter's own spring simulation). The touch-point glow is an extra uniform in the existing glass fragment shader.

### Gaps
- Apple publishes no scale factor, glow radius, or timing for Liquid Glass press response. Any number is an eyeballed estimate.
- Emil Kowalski's often-quoted press scale and "keep UI animation under about 300 ms" guidance could not be opened or confirmed in this session (search returned only titles). Not cited as fact.
- Material 3 Expressive spring token values (stiffness and damping) were not found.
- Whether any Flutter glass package reproduces the touch glow and morph was outside this topic and not checked here.

---

## 5. Text input and quick capture

### Takeaway
The documented pattern is Todoist's: as the parser recognises a date, project or label in the typed sentence, it highlights that span live, and the recognised part is removed from the saved title. Evidence for the other named apps is thin, so this section is mostly a design proposal built on that one confirmed behaviour.

### Cited Findings

- Todoist Quick Add: "as Todoist recognizes each piece, it highlights it and removes it from the task name." Clones add a suggestion list that opens under the field while `#` or `@` is being typed. [SNIPPET; from a third-party guide and GitHub projects, not Todoist's own page] — [usecarly guide](https://www.usecarly.com/blog/how-to-use-natural-language-in-todoist/); [GitHub example](https://github.com/MonkeyDNaara/MorgenMachIch/issues/203)
- iOS 26 places search at the bottom: "iOS now includes a dedicated Search tab at the bottom, making it quicker to access and easier to reach." Tab bars can carry a persistent accessory view; screen-specific actions do not belong there. [READ] — [WWDC25 session 356](https://developer.apple.com/videos/play/wwdc2025/356/)
- A nonmodal sheet can stay open while the user keeps working in the parent view (Notes formatting sheet). [READ] — [HIG Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets.md)
- `smooth_sheets` exposes `SheetKeyboardDismissBehavior` to control when dragging the sheet dismisses the keyboard. [READ] — [pub.dev smooth_sheets](https://pub.dev/packages/smooth_sheets)
- `heroine`'s `continuouslyTrackTarget` redirects a flight if the target moves, "such as when the keyboard appears". [READ] — [pub.dev heroine](https://pub.dev/packages/heroine)

### Inferences

- **Quick-add field** ([PROPOSED]): a single text field in a compact tray above the keyboard. Parse on every change; recognised spans (date, time, duration, tracker name, tag, number plus unit) get a tinted rounded background in the tracker's own colour, which respects the "colour only for user data" rule. Each new token should animate in once (a short spring scale from about 0.9 with a selection haptic) and never re-animate while typing continues. Show the parsed result as chips under the field so the user can tap to correct.
- Flutter build: override `TextEditingController.buildTextSpan` to style recognised ranges; for the rounded backgrounds, paint behind the text using the paragraph's box metrics. Arabic needs separate handling: the parser must accept Arabic-Indic digits and Arabic date words, and highlighted ranges in mixed-direction text can split into several boxes, so paint per box.
- **Keyboard-attached toolbar**: a glass strip pinned to the keyboard's top inset with the few most likely actions (date, tracker, timer, tag). Animate it with the keyboard's own inset rather than a separate animation so the two never drift.
- **Command palette on mobile**: reachable from the bottom (Apple's bottom search placement), opened as a tray, with recent actions first. Worth it only once the app has enough commands; for the first version the quick-add field can double as the palette.

### Gaps
- No verified sources in this session for Fantastical's parser animation, Things' quick entry, Linear mobile's command menu, Amie's capture, or Arc Search's input behaviour.
- No Android-specific guidance was found on synchronising a toolbar with the keyboard animation on Xiaomi and Samsung keyboards; needs device testing.
- Todoist's behaviour was not read on Todoist's own help page.

---

## 6. Gimmicks, fatigue and what critics say about overdone motion

### Takeaway
The strongest critics are Apple itself and NN/g, and they agree: animate rarely-seen moments, not frequent ones, keep feedback brief, let people interrupt, and make motion and haptics optional. NN/g's review of iOS 26 specifically attacks glass that reduces legibility and "controls [that] insist on animating themselves", which is a direct warning for a pure-black app with a refractive top bar, bottom bar and sheets.

### Cited Findings

- "Add motion purposefully... Don't add motion for the sake of adding motion. Gratuitous or excessive animation can distract people and may make them feel disconnected or physically uncomfortable." [READ] — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- "In apps, generally avoid adding motion to UI interactions that occur frequently." "Let people cancel motion... don't make people wait for an animation to complete before they can do anything, especially if they have to experience the animation more than once." "Aim for brevity and precision in feedback animations." "Make motion optional." [READ] — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- "Avoid showing objects that oscillate in a sustained way", in particular around 0.2 Hz (stated for visionOS). [READ] — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- Haptics: "Sometimes a haptic can feel just right when it happens occasionally, but become tiresome when it plays frequently." "Make haptics optional." Use system patterns only for their documented meaning; keep a consistent cause-and-effect mapping; match haptic sharpness and intensity to the animation. [READ] — [HIG Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics.md)
- Bounce above about 0.4 "may feel too exaggerated for a UI element"; bounce should be reserved for motion that ends a gesture. [READ] — [WWDC23 session 10158](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Explain a gesture up front only if it is used often; hidden gestures need a visible alternative or a hint (Safari's tab close animation hints at swipe). [READ] — [WWDC18 session 803](https://developer.apple.com/videos/play/wwdc2018/803/)
- NN/g: general duration range 100 to 500 ms; find the shortest duration that is not jarring; animations are "far more often too long than too short"; about 100 ms for simple feedback, 200 to 300 ms for larger changes such as a modal; "the more frequent the animation, the more subtle and shorter you'll want it to be"; moving elements attract attention and so distract from the primary goal. [SNIPPET; nngroup.com could not be fetched] — [NN/g animation duration](https://nngroup.com/articles/animation-duration); [NN/g animation usability](https://www.nngroup.com/articles/animation-usability/)
- NN/g on iOS 26, article titled "Liquid Glass Is Cracked, and Usability Suffers in iOS 26": the visual language "obscures content instead of letting it take the spotlight"; text over text is illegible; "controls insist on animating themselves"; Apple "is prioritizing spectacle over usability". [SNIPPET] — [NN/g Liquid Glass](https://www.nngroup.com/articles/liquid-glass/)
- User backlash at launch: low-contrast text over busy backgrounds and lag on older iPhones. Apple toned glass down in beta 3 and partly restored it in beta 4; iOS 26.1 added a Clear or Tinted setting; a Liquid Glass revamp and a transparency slider were announced for iOS 27 at WWDC 2026. [SNIPPET; the iOS 27 items are recent and unconfirmed here] — [MacRumors](https://www.macrumors.com/2025/09/17/ios-26-liquid-glass-critiques/); [Wikipedia: Liquid Glass](https://en.wikipedia.org/wiki/Liquid_Glass); [PhoneArena](https://www.phonearena.com/news/liquid-glass-returns-to-ios-26-toned-down-but-with-original-vision_id172532)
- Emil Kowalski: easing "is the most important part of any animation"; in a banking app "no animation would be better for a functional graph"; swap a bounce for a fade under reduced-motion preference. [SNIPPET] — [Good vs great animations](https://emilkowal.ski/ui/good-vs-great-animations)
- Family frames delight as emotional experience, not entertainment. [SNIPPET] — [repost of Family Values](https://news.lavx.hu/article/redefining-crypto-ux-how-family-wallet-masters-simplicity-fluidity-and-delight)

### Inferences

A budget rule for an "over the top but tasteful" app ([PROPOSED]):

- **Every time (dozens per day)**: press feedback, toggles, tab switches, logging an entry. Keep to about 100 to 200 ms equivalents, no bounce or a barely visible one, no sound by default, light haptic at most.
- **Several times a day**: opening a sheet, tile-to-detail zoom, swipe actions, reorder. Springs around 0.4 to 0.5 s perceptual duration, bounce only after a finger release, one haptic per threshold.
- **Rare (weekly or less)**: goal reached, streak milestone, first-run, a completed timeline branch. This is where the spectacular material belongs: particle or 3D bursts, sound, a haptic pattern. Even here, make it skippable by touch.
- Patterns most at risk of being called gimmicks here: glass lensing over scrolling text in the top and bottom bars (legibility), a confetti-class event on every check-off, long staggered list entrances on every screen visit, parallax or gyroscope tilt on tiles, sound on by default, and continuous shimmer or idle oscillation.
- The pure black background helps: Apple's guidance says Clear glass needs a dimming layer and bright bold content on top, and dark content under glass switches the edge effect to subtle dimming. Keep a setting for reduced transparency (frostier, near-opaque bars) and honour the system reduce-motion and animator-scale settings from day one.
- Charts in the analytics dashboard should animate on first appearance and on user-driven changes only, not on every return to the screen.

### Gaps
- NN/g's exact wording and any study data behind the Liquid Glass critique were not read on the page.
- No quantitative research on motion fatigue (for example retention or task-time effects) was found.
- The iOS 27 glass changes are reported only by secondary sources.

---

## 7. Flutter feasibility for each top pattern

### Takeaway
Most of the catalogue is buildable in Flutter 3.47, but the ecosystem has just shifted: Material and Cupertino now live in separate packages (`material_ui`, `cupertino_ui`), `flutter_slidable` 5 requires that setup, `pull_down_button` is discontinued, and `super_context_menu` and `modal_bottom_sheet` are stale. The signature pieces (glass touch glow and morphing, Magic Plus, Android context-menu preview, predictive back for custom zoom routes) are custom work.

### Cited Findings

- `cupertino_ui` 1.1.8, publisher flutter.dev, about 21 days old: the Cupertino library "has been decoupled from the flutter/flutter repository into its new home here in flutter/packages". [READ] — [pub.dev cupertino_ui](https://pub.dev/packages/cupertino_ui)
- `flutter_slidable` 5.3.0: "Version 5 requires Flutter 3.47 and an app that uses material_ui." [READ] — [pub.dev flutter_slidable](https://pub.dev/packages/flutter_slidable)
- `pull_down_button` is discontinued in favour of `cupertino_ui`. [READ] — [pub.dev pull_down_button](https://pub.dev/packages/pull_down_button)
- `smooth_sheets` 1.4.0 (about 35 days old), `heroine` 0.7.2+2 (about 40 days old), `motor` 2.0.0 (about 18 days old) and `animations` 3.0.0 (about 4 months old) are all recently published; `modal_bottom_sheet` 3.0.0 (about 2 years) and `super_context_menu` 0.9.1 (about 18 months) are not. [READ] — [smooth_sheets](https://pub.dev/packages/smooth_sheets); [heroine](https://pub.dev/packages/heroine); [motor](https://pub.dev/packages/motor); [animations](https://pub.dev/packages/animations); [modal_bottom_sheet](https://pub.dev/packages/modal_bottom_sheet); [super_context_menu](https://pub.dev/packages/super_context_menu)
- Predictive back is the default Android transition but is a per-route builder that "cannot coordinate route pairs or nested navigators"; a visible mismatch with the system animation was reported on 23 December 2026. [SNIPPET] — [issue 195562](https://github.com/flutter/flutter/issues/195562); [issue 199240](https://github.com/flutter/flutter/issues/199240)
- Haptics: the `haptic_feedback` package requires Flutter 3.47 or newer and Android API 24 or newer, can route through native Android haptic constants when `useAndroidHapticConstants: true` (off by default; corrected in the verification pass: with constants on, light maps to `VIRTUAL_KEY` and selection to `CLOCK_TICK`; the `TICK` mapping for light belongs to the default haptic-primitives strategy on API 30 or newer) and surfaces failures as a `PlatformException` with code `VIBRATION_ERROR`. [SNIPPET] — [pub.dev haptic_feedback](https://pub.dev/packages/haptic_feedback)
- Xiaomi: a GitHub issue reports that on HyperOS linear-motor devices the system keyboard's crisp vibration goes through a private system utility rather than the standard Android constants, and that standard constants can feel "sticky" by comparison. [SNIPPET; single third-party report] — [CyIME issue 1285](https://github.com/Cyletix/CyIME/issues/1285)

### Inferences

Feasibility table (verdicts are [PROPOSED]; package facts are cited above):

| Pattern | Flutter route | Effort |
|---|---|---|
| Springs everywhere with velocity handoff | `motor` (`CupertinoMotion` presets, velocity tracking) or the framework's spring simulation | Low |
| Press system for tiles and buttons | Custom `Pressable` on raw pointer events plus spring | Low |
| Tray sheet with detents, paged content, glass to opaque | `smooth_sheets` plus custom glass background and margin animation | Medium |
| iOS-style stacked modal with parent scaling | `smooth_sheets` `CupertinoModalSheetRoute`, or first-party `CupertinoSheetRoute` (no confirmed detents) | Low to medium |
| Tile to detail zoom, grab mid-flight | `heroine` (spring flights, `DragDismissable`, `HeroineVelocity`); `animations` container transform as the simpler non-interactive fallback | Medium |
| Predictive back on standard pushes | Built in (default on Android) | None |
| Predictive back on the custom zoom route | Custom, following the official 90% / 8 dp / decelerate spec | High |
| Swipe actions with full-swipe commit, RTL | `flutter_slidable` 5.3 (needs `material_ui`) | Low |
| Drag to reorder with lift | Built-in reorderable list plus custom proxy decoration | Low to medium |
| Sliding segmented control | `CupertinoSlidingSegmentedControl` in `cupertino_ui`; glass lens while dragging is custom | Low, plus shader work |
| Pull-down menus | `cupertino_ui` replacement for the discontinued `pull_down_button` (exact widget name not confirmed), or custom glass popover that grows from the tapped button | Medium |
| Context menu with preview on Android | Custom overlay; `super_context_menu` is stale | High |
| Magic Plus drag-to-insert, pull to add | Custom | High |
| Natural-language field with live tokens | Custom `buildTextSpan` plus painter | Medium |
| Liquid Glass touch glow, lift, morph between controls | Custom fragment shader uniforms on Impeller; one shared backdrop group for adjacent glass (mirrors Apple's "glass can not sample other glass") | High |
| Haptic vocabulary | `haptic_feedback` or a small platform channel to Android's vibration effects; build a per-device fallback table | Medium |

- Order of work I would recommend: (1) spring and press foundation, (2) tray sheets, (3) swipe and reorder, (4) tile zoom with back-gesture support, (5) glass touch response, (6) Magic Plus and the quick-add parser, (7) rare celebration moments.
- Android device risk: backdrop sampling for glass plus simultaneous springs is the heaviest combination on mid-range Redmi phones. Provide a quality tier that swaps refraction for a static frosted fill during fast scroll or when frames drop. Haptics must be tested on real Xiaomi and Samsung hardware, because the same Android constant can feel very different or be disabled by system settings.

### Gaps
- Not verified: the exact contents of `cupertino_ui` (whether it includes the sheet route and a pull-down menu), `material_ui`'s package page, and the minimum Flutter version for `cupertino_ui`.
- Not verified: Impeller performance of backdrop-sampling shaders on Xiaomi/Redmi and Samsung mid-range devices in Flutter 3.47. No benchmarks were found in this session.
- Whether `haptic_feedback` or any other package exposes custom amplitude and waveforms on Android was not confirmed.
- I found no package that implements Things-style drag-to-insert or Apple-style glass morphing with touch glow for Flutter; absence of evidence only, since the search was not exhaustive.

---

## Verification pass

Date: 28 December 2026. Eighteen claims that an engineer would build on directly were re-checked with fresh fetches and searches, trying to refute each one.

**Status meanings**

- **confirmed on page** = the source page or source file itself was opened in this pass and contains the claim. Apple and Android pages were read through the summarising fetch tool; pub.dev pages and Flutter source files were downloaded raw and searched.
- **confirmed by snippet** = only a search-result summary supports it; the page was not opened.
- **corrected** = the notes were wrong or imprecise and the text above was edited.
- **unverified** = could not be checked.

Hosts that could not be reached in this pass: `api.flutter.dev`, `docs.flutter.dev`, `www.kvin.me`. Flutter facts were therefore checked against the framework source on `raw.githubusercontent.com` at release tags.

| # | Claim | Status | Source |
|---|---|---|---|
| 1 | iOS swipe hysteresis "is usually 10 points" | confirmed on page | https://developer.apple.com/videos/play/wwdc2018/803/ |
| 2 | Start with 100% damping; Music uses 100% for tap-to-present, 80% for swipe-to-dismiss; double-tap delays single taps "by about half a second" | confirmed on page | https://developer.apple.com/videos/play/wwdc2018/803/ |
| 3 | Spring bounce guidance (0; about 0.15; about 0.3; caution above about 0.4), sample values `.spring(duration: 0.5)`, `(0.5, 0.15)`, `(0.6, 0.2)`, and mass = 1, stiffness = (2π ÷ duration)² | confirmed on page | https://developer.apple.com/videos/play/wwdc2023/10158/ |
| 4 | Damping formula from duration and bounce | **corrected**: for bounce ≥ 0 it is ((1 − bounce) × 4π) ÷ duration. Apple's page text prints a garbled version. The corrected form is confirmed by snippet (Kevin Grajeda's article) and matches Flutter's source. The negative-bounce case remains unverified | https://www.kvin.me/posts/effortless-ui-spring-animations (snippet only); https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/physics/spring_simulation.dart |
| 5 | Duration 0.5 s, bounce 0, mass 1 gives stiffness ≈ 158 and damping ≈ 25.1 | confirmed by recomputation (157.91 and 25.13) | computed from rows 3 and 4 |
| 6 | Flutter has `SpringDescription.withDurationAndBounce` (was "from memory") | confirmed on page (framework source); defaults 500 ms and bounce 0 | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/physics/spring_simulation.dart |
| 7 | Android predictive back numbers: exit scale 100% → 90%, enter 110% → 100%, fade-through at 35% progress, interpolator (.1, .1, 0, 1), 5% margins, 8 dp edge gap, X shift ((screen width ÷ 20) − 8) dp, Y shift ((available screen height ÷ 20) − 8) dp, `STANDARD_DECELERATE` or `PathInterpolator(0f, 0f, 0f, 1f)` | confirmed on page. Flutter's own builder uses the same constants (`_kMinScale = 0.90`, `_kMargin = 8.0`, division factor 20) | https://developer.android.com/design/ui/mobile/guides/patterns/predictive-back; https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/material/predictive_back_page_transitions_builder.dart |
| 8 | iOS sheet detents: large = fully expanded, medium = "about half", plus custom; grabber tap cycles detents; button guidance updated 24 March 2026 | confirmed on page | https://developer.apple.com/design/human-interface-guidelines/sheets.md |
| 9 | iOS 26 SwiftUI names: `.presentationDetents([.height(180), .medium, .large])`, `.glassEffect(.regular.interactive())`, `.buttonStyle(.glass)` / `.glassProminent`, `GlassEffectContainer`, `glassEffectID`, `matchedTransitionSource` with `.navigationTransition(.zoom(sourceID:in:))`; "glass can not sample other glass" | confirmed on page | https://developer.apple.com/videos/play/wwdc2025/323/ |
| 10 | Zoom transition is new in iOS 18, "continuously interactive", works with `fullScreenCover` and `sheet`; "the system never cancels an interrupted push" | confirmed on page. Note: the 2024 session's code sample uses the pre-release name `navigationTransitionStyle`; the shipping name is `navigationTransition`, as in row 9 | https://developer.apple.com/videos/play/wwdc2024/10145/ |
| 11 | `PredictiveBackPageTransitionsBuilder` is the default Android page transition and falls back to `FadeForwardsPageTransitionsBuilder` | confirmed on page (framework source). The open question of which stable release is now answered: default is Zoom at tag 3.35.0 and predictive back from 3.38.0 through 3.47.0. A search snippet of the docs page agrees (landed 3.37.0-0.0.pre, stable 3.38) | https://raw.githubusercontent.com/flutter/flutter/3.38.0/packages/flutter/lib/src/material/page_transitions_theme.dart; https://docs.flutter.dev/release/breaking-changes/default-android-page-transition (snippet only) |
| 12 | `CupertinoSheetRoute` arrived in 3.29, `enableDrag` in 3.32, `scrollableBuilder` in 3.44 with `builder`/`pageBuilder` deprecated | versions confirmed on page (source file absent at tag 3.27.0, present at 3.29.0; `enableDrag` first at 3.32.0; `scrollableBuilder` first at 3.44.0). **corrected**: `pageBuilder` was deprecated earlier (already at 3.35.0); only `builder` was deprecated in 3.44. No detent API through 3.47.0 | https://raw.githubusercontent.com/flutter/flutter/3.44.0/packages/flutter/lib/src/cupertino/sheet.dart |
| 13 | `Dismissible` falls back to `_kDismissThreshold = 0.4` | confirmed on page (framework source, was snippet only) | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/widgets/dismissible.dart |
| 14 | `flutter_slidable` 5.3.0: four motions, default `extentRatio` 0.5, "Version 5 requires Flutter 3.47 and an app that uses material_ui", no default thresholds stated | confirmed on page | https://pub.dev/packages/flutter_slidable |
| 15 | `smooth_sheets` 1.4.0 (norelease.dev): `SheetSnapGrid`, `PagedSheet`, `SheetKeyboardDismissBehavior`, `CupertinoModalSheetRoute`/`Page`, go_router support, no mention of predictive back | confirmed on page | https://pub.dev/packages/smooth_sheets |
| 16 | `heroine` 0.7.2+2 (prerelease 1.0.0-dev.3): `DragDismissable`, `HeroineVelocity`, `continuouslyTrackTarget`; gesture pops get no heroine animation | names and behaviour confirmed on page. **corrected**: the quoted sentence was a paraphrase, replaced with the page's wording | https://pub.dev/packages/heroine |
| 17 | `motor` 2.0.0 (whynotmake.it): `CupertinoMotion` presets `.smooth()`, `.snappy()`, `.bouncy()`, `.interactive()`; default 0.5 s, no bounce | confirmed on page. The page gives no numeric duration or bounce for the named presets | https://pub.dev/packages/motor |
| 18 | `haptic_feedback`: needs Flutter 3.47 and Android API 24; can use native Android constants; light maps to TICK; errors arrive as `PlatformException` code `VIBRATION_ERROR` | requirements and error code confirmed on page (version 1.0.0, achim.io). **corrected**: with native constants on, light maps to `VIRTUAL_KEY`; `TICK` is the default primitives strategy (API 30 or newer). Native constants are off by default | https://pub.dev/packages/haptic_feedback |

**Corrections made in the text above:** rows 4, 12, 16 and 18. Three gaps in section 2 were also marked resolved (stable version for the predictive-back default, no detents in `CupertinoSheetRoute` at 3.47, existence of `withDurationAndBounce`), and the `Dismissible` threshold tag in section 3 was upgraded.

**Still unverified after this pass**

- Apple's damping formula for negative bounce (sources disagree; the session slide itself was not seen).
- The positive-bounce damping formula was not seen on an Apple page; it rests on a snippet plus Flutter's matching implementation.
- Whether Flutter 3.47 still has the predictive-back cancel-jump defect (issue 199240).
- The docs.flutter.dev wording for the default-transition change (host not reachable; snippet only).
- Not re-checked in this pass, still as tagged by the researcher: Telegram swipe thresholds (45/60 points, 50 dp), the Duolingo 9-point lip, Copilot's 400 ms, NN/g durations (100 to 500 ms), the AOSP predictive-back corner radius, and the Xiaomi haptics report.
