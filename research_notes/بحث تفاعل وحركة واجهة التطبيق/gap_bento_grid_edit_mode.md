# Customising the bento dashboard: edit mode for a two-dimensional grid of mixed-size tiles, and how to build it in Flutter

Researched 28 December 2026. Evidence tags used throughout:

- **[READ]** = I read the source itself in this session (source code, package README, pub.dev API, Apple documentation JSON, Android developer page).
- **[SNIPPET]** = the claim comes only from a web-search summary; the page was not opened (the hosts `support.apple.com`, `www.w3.org`, `www.macstories.net`, `m3.material.io`, `api.flutter.dev` and `gist.githubusercontent.com` are blocked in this environment).
- **[PROPOSAL]** = my own design recommendation; numbers are starting values to tune on a device, not published values.

Android launcher numbers come from the AOSP Launcher3 code as mirrored by LineageOS (branch `lineage-22.2`, i.e. the Android 15 generation). That is the Pixel/AOSP launcher. **Samsung One UI Home and Xiaomi HyperOS launcher are closed source; none of the AOSP numbers are confirmed for them.**

---

## 1. How the best mixed-size grid editors behave (enter and exit, lift, reflow, resize, add and remove)

### Takeaway
The shared pattern is: long press (on a tile or empty space) enters a visible edit mode; every tile shows a remove badge at a top corner and resizable tiles show one handle at the bottom trailing corner; an add button sits in a top corner; a "Done" button or a tap on empty space leaves. iOS 18 moved from "size menu only" to "drag handle plus size menu", so the best current practice is to offer both. Almost all of the iOS behaviour below is from secondary sources only.

### Cited Findings

**iOS Home Screen (iOS 18, iOS 26)**
- In jiggle mode a handle appears at the widget's lower-right corner; dragging it makes the widget bigger or smaller, limited to the sizes the widget supports. [SNIPPET] — [9to5Mac](https://9to5mac.com/2024/07/16/ios-18-lets-you-change-widget-sizes-right-from-your-home-screen), [iDrop News](https://www.idropnews.com/how-to/how-to-resize-your-iphones-home-screen-widgets-in-ios-18/224738/)
- A second route without edit mode: press and hold the widget and pick from a row of size options in the context menu. [SNIPPET] — [Tom's Guide](https://www.tomsguide.com/phones/iphones/how-to-quickly-resize-a-home-screen-widget-in-ios-18)
- iOS 26: press and hold an empty area to enter jiggle mode, then "Edit" in the upper-left corner offers "Add Widget" and "Customize"; the editing buttons take the Liquid Glass look. Nothing found says the resize or jiggle mechanics changed in iOS 26. [SNIPPET] — [TechCrunch](https://techcrunch.com/2025/09/24/how-to-customize-your-iphone-home-screen-for-ios-26s-liquid-glass/), [apfelpatient](https://www.apfelpatient.com/generally/ios-26-everything-about-the-new-home-screen-with-liquid-glass)
- Apple's widget guidance is about sizes, not editing: "Offer widgets in multiple sizes when doing so adds value… Avoid expanding a smaller widget's content to simply fill a larger area"; "Group your widget's sizes together"; the gallery has an "Add button" below the group of sizes. [READ] — [HIG: Widgets](https://developer.apple.com/design/human-interface-guidelines/widgets)

**iOS Control Center (iOS 18)**
- Enter edit mode by long-pressing empty space or tapping "+" (top left); "Add a Control" opens the gallery; each control shows a "−" at its top-left corner to remove; drag the bottom-right corner of a control to resize; everything jiggles; empty pages are removed automatically once their last control is deleted. [SNIPPET] — [MacRumors guide](https://macrumors.com/guide/ios-18-control-center), [MacRumors how-to](https://www.macrumors.com/how-to/ios-reorder-resize-buttons-control-center/), [9to5Mac](https://9to5mac.com/2024/09/17/customize-use-control-center-in-ios-18/)

**Apple Fitness summary (iOS 18)**
- "Edit Summary" is a button at the bottom of the Summary page; cards then jiggle like the Home Screen; an Add button is at the top-left; cards are removed with a "−" at the card's top-left and reordered by press and drag; the Activity Rings card at the top cannot be moved or deleted. No source describes resizing cards. [SNIPPET] — [iDrop News](https://www.idropnews.com/how-to/how-to-customize-your-iphones-fitness-summary/227225), [iPhone in Canada](https://www.iphoneincanada.ca/2025/01/02/customize-your-fitness-app-summary-tab/); an earlier beta-period article says cards could not be removed: [Digital Trends](https://www.digitaltrends.com/?p=3659576)

**Android AOSP Launcher3 (Pixel generation) — read from source**
- Long press is shortened: the launcher waits `ViewConfiguration.getLongPressTimeout() × 0.75` (`DEFAULT_LONG_PRESS_TIMEOUT_FACTOR = 0.75f`). Android's framework default is 400 ms, so 300 ms at default settings. [READ] — [CheckLongPressHelper.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/CheckLongPressHelper.java), [ViewConfiguration.java](https://github.com/aosp-mirror/platform_frameworks_base/blob/master/core/java/android/view/ViewConfiguration.java)
- Lift: the drag view scales up over `VIEW_ZOOM_DURATION = 150` ms to `(width + finalScaleDps) / width`, i.e. it grows by a fixed number of dp, not by a percentage, so a large widget grows proportionally less than an icon. [READ] — [DragView.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/dragndrop/DragView.java)
- Reflow is two-stage: while the dragged item hovers over occupied cells the launcher first shows a "reorder hint" (`MODE_SHOW_REORDER_HINT`, neighbours nudge with `REORDER_PREVIEW_MAGNITUDE = 0.12f`) and arms an alarm of `REORDER_TIMEOUT = 650` ms; only when the alarm fires do neighbours really move, with `REORDER_ANIMATION_DURATION = 150` ms. [READ] — [Workspace.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/Workspace.java), [CellLayout.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/CellLayout.java)
- Resize uses a frame with four edge handles (`HANDLE_COUNT = 4`: left, top, right, bottom); a span changes only after the drag passes two-thirds of a cell (`RESIZE_THRESHOLD = 0.66f`), and the frame snaps in 150 ms (`SNAP_DURATION_MS = 150`). [READ] — [AppWidgetResizeFrame.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/AppWidgetResizeFrame.java)
- Remove is a drop target; an item must be dragged 30 dp before the button drop targets accept it (`drag_distanceThreshold`). [READ] — [dimens.xml](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/res/values/dimens.xml)

**Xiaomi HyperOS and Samsung One UI**
- HyperOS: long press on a widget opens a menu with a resize option, then frame handles are dragged and confirmed; some widgets show no handles; a short tap opens the app instead of move mode. [SNIPPET, third-party German guide] — [TechBone](https://www.techbone.de/xiaomi/smartphone/widgets-groesse-aendern)
- HyperOS 2 grid options are Standard (4×7) and Dense (5×9). [SNIPPET of Xiaomi's FAQ] — [mi.com FAQ](https://www.mi.com/global/support/faq/details/KA-539390/)
- One UI 7: nothing found on handles, reflow or edit-mode entry. Only peripheral facts: editing is restricted in landscape, and some grid sizes were removed. [SNIPPET] — [Samsung support](https://www.samsung.com/sg/support/mobile-devices/changes-to-the-home-screen-on-the-samsung-galaxy-devices/)

**Web dashboard editors (the reference model for "push and compact")**
- react-grid-layout treats layout as items with x, y, w, h plus a pluggable "compactor" (vertical is the default; horizontal, none and "wrap" also exist), a placeholder showing where the dragged item will land, and `preventCollision`. [READ] — [react-grid-layout README](https://github.com/react-grid-layout/react-grid-layout/blob/master/README.md)

### Inferences
- [PROPOSAL] Behaviour for this app, combining the above:
  - **Enter:** long press on any tile or on empty dashboard space (300–350 ms, see section 2), plus an explicit "Edit dashboard" button at the bottom of the dashboard (the Apple Fitness pattern) so the mode is discoverable without a hidden gesture. Long press on a tile outside edit mode should lift that tile at once and enter edit mode in the same gesture (iOS Home Screen behaviour), so one continuous press can move a tile.
  - **In edit mode:** remove badge ("−") at the top-start corner of every removable tile, one resize handle at the bottom-end corner of every resizable tile, "+" at the top-start of the screen, "Done" at the top-end. Tile content does not respond to taps; a tap on a tile selects it and shows a small size menu (S / M / wide / L) as the no-drag route to resize.
  - **Exit:** "Done", system back, or a tap on empty space. Leaving commits; an "Undo" stays reachable for a few seconds afterwards (section 5).
  - **Reflow:** neighbours move live while dragging (as iOS and web dashboards do), not after a 650 ms dwell as in AOSP Launcher3; 650 ms would feel slow inside an app whose grid has only one purpose.
  - **Resize:** both a handle (direct, impressive) and the size menu (reachable, precise). Sizes are a fixed whitelist, never free-form.
- The Activity Rings precedent (one pinned card that cannot be moved) is a useful pattern if the app wants a fixed hero tile.

### Gaps
- No Apple primary source was read for Home Screen, Control Center or Fitness editing steps (`support.apple.com` blocked). All iOS behaviour here is from press coverage via search summaries.
- How iOS neighbours reflow during a widget resize (order, timing) is not described by any source found.
- Apple Health "Pinned" editing, Notion and Craft boards: no usable source found.
- One UI Home and HyperOS launcher: no reliable description of lift scale, wiggle, reflow or resize found; device observation is needed, and these two matter most for the Android-first audience.

---

## 2. Published or measurable parameters, and platform guidance for doing this without drag

### Takeaway
Apple publishes almost no numbers for edit mode (only the 0.5 s default long press and "about three points" before a drag image appears); the only hard numbers are in open-source code: AOSP Launcher3 and Flutter itself. Both Apple and Google state plainly that drag must have a non-drag alternative, and both platforms' own launchers implement it as accessibility custom actions ("Move", "Resize", "Remove").

### Cited Findings

**Long press**
- UIKit: `UILongPressGestureRecognizer.minimumPressDuration` — "The default duration is 0.5 seconds." [READ] — [Apple docs](https://developer.apple.com/documentation/uikit/uilongpressgesturerecognizer/minimumpressduration)
- Android framework default `DEFAULT_LONG_PRESS_TIMEOUT = 400` ms (user-adjustable system setting); touch slop 8 dp. [READ] — [ViewConfiguration.java](https://github.com/aosp-mirror/platform_frameworks_base/blob/master/core/java/android/view/ViewConfiguration.java)
- AOSP launcher uses 0.75 × that value (300 ms by default). [READ] — [CheckLongPressHelper.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/CheckLongPressHelper.java)
- Flutter 3.47.0: `kLongPressTimeout = 500 ms`, `kTouchSlop = 18.0` logical px, `kPressTimeout = 100 ms`. [READ] — [gestures/constants.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/gestures/constants.dart)
- Package defaults: `sliver_dashboard` `longPressDelay` defaults to `kLongPressTimeout` (500 ms) and its README example uses 350 ms; `reorderable_flex_grid` defaults to 300 ms. [READ] — [sliver_dashboard README](https://github.com/scalz/sliver_dashboard/blob/main/README.md), [reorderable_flex_grid README](https://github.com/sipanpetrosyan/reorderable_flex_grid/blob/main/README.md)

**Lift, drag image, drop**
- Apple: "Display a drag image as soon as people drag a selection about three points. It works well to create a translucent representation of the content people are dragging." On a failed drop "the item can move back from its current location to its source… or it can scale up and fade out". [READ] — [HIG: Drag and drop](https://developer.apple.com/design/human-interface-guidelines/drag-and-drop)
- AOSP launcher: lift zoom 150 ms, growth by fixed dp (see section 1). [READ] — [DragView.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/dragndrop/DragView.java)
- Flutter's default list proxy: `Material` elevation animated 0 → 6 with `Curves.easeInOut`; the animation controllers in the reorderable list are 250 ms. [READ] — [material/reorderable_list.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/material/reorderable_list.dart), [widgets/reorderable_list.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/reorderable_list.dart)

**Jiggle**
- No Apple figure exists in any source found. The closest is a community SwiftUI recreation: rotation of about 2°, two overlapping ease-in-out auto-reversing animations with base durations near 0.14 s and 0.18 s, each randomised slightly so items are out of phase. [SNIPPET; community approximation, not Apple] — [markmals gist](https://gist.github.com/markmals/075273b58a94db20917235fdd5cda3cc)

**Reflow timing**
- AOSP launcher: 650 ms dwell before neighbours commit, 150 ms move animation, hint magnitude 0.12. [READ] — [Workspace.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/Workspace.java), [CellLayout.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/CellLayout.java)
- `sliver_dashboard`: `animateReflow` (default false) with `reflowDuration` 150 ms in the README example; `resizeSettleDuration` 120 ms. [READ] — [sliver_dashboard README](https://github.com/scalz/sliver_dashboard/blob/main/README.md)
- Flutter reorderable list: neighbour displacement 250 ms. [READ] — [widgets/reorderable_list.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/reorderable_list.dart)

**Edge auto-scroll**
- Flutter `EdgeDraggingAutoScroller`: "auto-scroll velocity = (distance of overscroll) * velocityScalar"; overscroll is capped at `overDragMax = 20.0` px per step and each step lasts `1000 / velocityScalar` ms; the reorderable list default scalar is 50 ("Defaults to 50 if not set"). That works out to steps of at most 20 px every 20 ms, about 1000 logical px/s at most, and it starts only when the dragged proxy's edge passes the viewport edge (there is no inset hot zone). [READ; the 1000 px/s figure is my arithmetic from the constants] — [scrollable_helpers.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/scrollable_helpers.dart), [widgets/reorderable_list.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/reorderable_list.dart)
- `sliver_dashboard`: `AutoScrollConfig(edgeExtent: 64, maxSpeed: 1200)` — a 64 px hot zone at each edge, speed growing with depth into the zone up to 1200 logical px/s, applied per frame "so it is smooth at 60, 90 or 120 Hz". (Values as shown in the README example; whether they are the defaults is not stated.) [READ] — [sliver_dashboard README](https://github.com/scalz/sliver_dashboard/blob/main/README.md)
- Apple: "Scroll the contents of a destination when necessary… the content can automatically scroll as people move the item over it." No speed given. [READ] — [HIG: Drag and drop](https://developer.apple.com/design/human-interface-guidelines/drag-and-drop)

**Haptics**
- AOSP launcher plays the token `DRAG_INDICATOR_DISCRETE` each time the highlighted drop cell changes (in `visualizeDropLocation`, when cell or span differs from the last one) and when a folder-create target arms. [READ] — [CellLayout.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/CellLayout.java), [Workspace.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/Workspace.java)
- That token is defined as one `PRIMITIVE_TICK` at scale 0.5 with fallback `EFFECT_TICK`. [READ] — [MSDLRepositoryImpl.kt](https://github.com/LineageOS/android_frameworks_libs_systemui/blob/lineage-22.2/msdllib/src/com/google/android/msdl/data/repository/MSDLRepositoryImpl.kt), [MSDLToken.kt](https://github.com/LineageOS/android_frameworks_libs_systemui/blob/lineage-22.2/msdllib/src/com/google/android/msdl/data/model/MSDLToken.kt)
- Apple: "Impact haptics provide a physical metaphor… people might feel a tap when a view snaps into place"; "Selection haptics provide feedback while the values of a UI element are changing." [READ] — [HIG: Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)
- Flutter 3.47.0 `HapticFeedback` has `lightImpact`, `mediumImpact`, `heavyImpact`, `selectionClick`, `vibrate`, and also `successNotification`, `warningNotification`, `errorNotification`. [READ] — [services/haptic_feedback.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/services/haptic_feedback.dart)

**Reachable without drag**
- Apple: "Offer alternative ways to accomplish drag-and-drop actions. Sometimes, drag-and-drop operations are inconvenient or impossible for people to perform… In iOS and iPadOS, you can use accessibility APIs to identify sources and destinations" (`accessibilityDragSourceDescriptors`, `accessibilityDropPointDescriptors`). Also "Prefer letting people undo a drag-and-drop operation." [READ] — [HIG: Drag and drop](https://developer.apple.com/design/human-interface-guidelines/drag-and-drop)
- Apple: "Offer alternatives to gestures. Make sure your UI's core functionality is accessible through more than one type of physical interaction." With Reduce Motion on, "ensure your app or game responds by reducing automatic and repetitive animations, including zooming, scaling, and peripheral motion." [READ] — [HIG: Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- Apple: custom actions are exposed to VoiceOver "using the Actions rotor". [READ] — [UIAccessibilityCustomAction](https://developer.apple.com/documentation/uikit/uiaccessibilitycustomaction)
- Android: "if your app lets users drag an item to another location… you can provide an alternate way to complete these user flows by exposing the action to accessibility services"; "Custom actions can be used for more complex touchscreen gestures, like swipe to dismiss or drag and drop". [READ] — [Android accessibility principles](https://developer.android.com/guide/topics/ui/accessibility/principles), [Compose semantics](https://developer.android.com/develop/ui/compose/accessibility/semantics)
- AOSP launcher's own accessibility actions: "Move", "Resize" (with sub-actions increase/decrease width and height), "Remove", each with a keyboard shortcut (M, R, X), and spoken confirmations after a move (`item_moved`) and a resize (`widget_resized` with the new spans). [READ] — [LauncherAccessibilityDelegate.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/accessibility/LauncherAccessibilityDelegate.java)
- Flutter's reorderable list does the same with `CustomSemanticsAction`s: move to start, move before (up/left), move after (down/right), move to end. [READ] — [widgets/reorderable_list.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/reorderable_list.dart)
- WCAG 2.2 success criterion 2.5.7 "Dragging Movements" (Level AA): any function operated by dragging must also work with a single pointer without dragging; keyboard support alone does not satisfy it; list reordering with no single-pointer alternative is a listed failure (F108). [SNIPPET] — [W3C Understanding 2.5.7](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements), [F108](https://www.w3.org/WAI/WCAG22/Techniques/failures/F108.html)
- Apple minimum control sizes in the accessibility table: 44×44 pt default, 28×28 pt minimum (iOS). [READ] — [HIG: Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)

### Inferences
- [PROPOSAL] Parameter set for this app (starting values; where a number is borrowed, the source is named):

| Item | Value | Basis |
|---|---|---|
| Long press to lift (outside edit mode) | 300–350 ms; touch slop Flutter's 18 px | AOSP launcher 300 ms; sliver_dashboard example 350 ms; Flutter's 500 ms default feels slow for a signature gesture |
| Lift inside edit mode | Immediate on drag past slop (no long press) | Tiles are already "loose"; AOSP/iOS still use press, but a handle-free immediate drag is what `ReorderableDragStartListener` models |
| Lift scale | Grow by a fixed 8–12 logical px in width (≈1.03–1.06 on a half-width tile, less on a full-width tile), 150 ms or a spring with no bounce | AOSP grows by fixed dp over 150 ms; the absolute scale is my choice |
| Lift lighting | Raise rim-light alpha and widen the under-glow/shadow in step with the same animation value; no tilt larger than the existing 4–6° tile limit | Existing tile recipe in `liquid_glass_depth_flutter.md` |
| Jiggle | ±0.7° on a half-width tile, ±0.4° on a full-width tile, period 0.28–0.36 s, random phase per tile | Community 2°/0.14–0.18 s figure scaled so the edge travel (~1 px) matches an icon: 30 px × tan 2° ≈ 1.05 px; 85 px tile → ≈0.7° |
| Neighbour reflow | Starts when the target slot changes (section 4), 150 ms ease-out or a critically damped spring of similar length | 150 ms in AOSP and sliver_dashboard |
| Edge auto-scroll | Hot zone 64 px inside the visible area *below the glass top bar and above the glass bottom bar*, speed ramps to 1000–1200 px/s | Flutter ≈1000 px/s cap; sliver_dashboard 64 px / 1200 px/s |
| Haptic: lift | existing `dragStart` token | `haptics_and_sound.md` |
| Haptic: slot change | existing `dragSnap` (TICK); AOSP uses TICK at 0.5 for exactly this event; rate-limit to one per 50–80 ms | AOSP MSDL |
| Haptic: drop | existing `dragDrop` token | `haptics_and_sound.md` |
| Haptic: resize step | same as slot change; a firmer one at min/max size | AOSP has a separate "limit" token (`DRAG_THRESHOLD_INDICATOR_LIMIT`) |
| Resize step threshold | Span changes after the handle passes 0.66 of a cell | AOSP `RESIZE_THRESHOLD` |
| Remove badge / handle touch target | ≥44×44 logical px even if drawn smaller | Apple 44 pt |

- Non-drag route, in Flutter: wrap each tile in `Semantics(customSemanticsActions: {...})` with "Move earlier", "Move later", "Move to top", "Make larger", "Make smaller", "Remove"; announce the result. At 3.47.0 `SemanticsService.announce` is deprecated ("after v3.35.0-0.1.pre") and `SemanticsService.sendAnnouncement` exists [READ — [semantics_service.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/semantics/semantics_service.dart)]. For sighted users who cannot drag (the WCAG 2.5.7 case), the tap-to-select tile menu in edit mode offers the same actions as buttons.
- Reduced motion: when `MediaQuery.disableAnimationsOf(context)` is true (exists at 3.47.0 [READ — [media_query.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/media_query.dart)]), drop the jiggle entirely (badges and handles alone signal edit mode), use a short cross-fade or 100 ms move for reflow, and keep haptics. The existing notes record that `reduceMotion` is not in 3.47.

### Gaps
- Apple has published no lift scale, jiggle angle or frequency, reflow spring, or auto-scroll speed that I could find. Treat every iOS number as an approximation.
- Whether Flutter's `kLongPressTimeout` respects Android's user-set "touch and hold delay" was not checked (it is a compile-time constant in the file read; `DeviceGestureSettings` was not inspected).
- The exact dp passed as `finalScaleDps` for widgets in Launcher3 was not traced (a `pre_drag_view_scale` of 6 dp exists in `dimens.xml` but its use was not confirmed).
- WCAG text was not read on the W3C page.
- Material 3 guidance on drag and reorder (`m3.material.io`) could not be reached.

---

## 3. Flutter 3.47 options for 2D reorder with mixed spans and animated reflow

### Takeaway
Flutter 3.47 has no built-in reorderable grid; `ReorderableListView.proxyDecorator` and `ReorderableDragStartListener` exist exactly as assumed, but they only serve one-dimensional lists (and `onReorder` is now deprecated in favour of `onReorderItem`). The one package that covers mixed sizes, resize, reflow, auto-scroll, undo, persistence and screen-reader support together is `sliver_dashboard` (young, single maintainer, RTL undocumented); `flutter_staggered_grid_view` is healthy but layout-only. The realistic choice is between adopting `sliver_dashboard` and building a small custom grid engine with an overlay drag proxy.

### Cited Findings

**Verification of the list APIs on the `3.47.0` tag** (all [READ] from [material/reorderable_list.dart](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/material/reorderable_list.dart) and [widgets/reorderable_list.dart](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/reorderable_list.dart))
- `ReorderableListView.proxyDecorator` exists; type `ReorderItemProxyDecorator = Widget Function(Widget child, int index, Animation<double> animation)`. "The animation will be driven forward from 0.0 to 1.0 while the item is being picked up during a drag operation, and reversed from 1.0 to 0.0 when the item is dropped."
- `ReorderableDragStartListener({key, required child, required index, enabled = true})` exists and starts the drag immediately on pointer down (`ImmediateMultiDragGestureRecognizer`); `ReorderableDelayedDragStartListener` is the long-press variant (`DelayedMultiDragGestureRecognizer`). `buildDefaultDragHandles` (default true) controls whether the framework adds them.
- **Changed recently:** `onReorder` is deprecated — "Use the onReorderItem callback instead. The onReorderItem callback adjusts the newIndex parameter for a removed item at the oldIndex. This feature was deprecated after v3.41.0-0.0.pre." Exactly one of `onReorder` / `onReorderItem` must be given. `cacheExtent` is likewise deprecated in favour of `scrollCacheExtent`.
- Also present: `onReorderStart`, `onReorderEnd`, `autoScrollerVelocityScalar`, `dragBoundaryProvider`, `mouseCursor`.
- There is no `ReorderableGridView` or `SliverReorderableGrid` in the framework files read (`widgets/reorderable_list.dart`, `widgets/scroll_view.dart`).

**Packages** (versions, dates, likes, downloads, SDK constraints all [READ] from the pub.dev API on 28 Dec 2026)

| Package | Latest | Published | Likes / 30-day downloads | What it does | Limits for this job |
|---|---|---|---|---|---|
| [`sliver_dashboard`](https://pub.dev/packages/sliver_dashboard) | 2.11.0 | 25 Nov 2026 (first release 4 Dec 2025; 41 versions) | 31 / 6,279; 160/160 pub points | Sliver-based drag and resize grid: x/y/w/h items, push or swap collisions, vertical/horizontal/none/custom compaction, size whitelist, resize handles, edge auto-scroll, drag feedback builder, edit-mode switch, trash, undo/redo, import/export, keyboard and screen-reader support | One maintainer, one year old, depends on `state_beacon`; reflow is a fixed-duration slide, not a spring; README and changelog contain no mention of RTL or `Directionality`; haptic hook documented only for interaction start |
| [`flutter_staggered_grid_view`](https://pub.dev/packages/flutter_staggered_grid_view) | 0.9.0 | 24 Dec 2026 (since 2018) | 4,782 / 1,578,144 | Layouts only: `StaggeredGrid` with per-tile cell counts, masonry, quilted, etc. 0.8 added `StaggeredGridPlacement.sparse` | No drag, reorder or resize (the README has no such feature) |
| [`flutter_reorderable_grid_view`](https://pub.dev/packages/flutter_reorderable_grid_view) | 5.10.0 | 2 Nov 2026 | 255 / 51,035 | Animated reorder for `GridView`; `ReorderableBuilder.wrap` for a `Wrap` "with children of different sizes"; auto-scroll while dragging; locked indices | Uniform cells for grids; mixed sizes only through `Wrap`; no resize |
| [`reorderable_grid`](https://pub.dev/packages/reorderable_grid) | 1.0.13 | 20 Jan 2026 | 136 / 20,850 | Grid port of the framework's reorderable list | Uniform cells; no resize |
| [`reorderable_flex_grid`](https://pub.dev/packages/reorderable_flex_grid) | 1.1.0 | 3 Dec 2026 (first release 29 Nov 2026) | 6 / 1,055 | Tiles of different widths and heights, long press (300 ms default), `proxyDecorator`, `animationDuration`/`animationCurve`, edge auto-scroll | One month old; no resize; creates its own scroll view |
| [`reorderable_staggered_grid_view`](https://pub.dev/packages/reorderable_staggered_grid_view) | 0.2.1 | 10 Nov 2026 | 15 / 125 | Reorderable staggered grid with `crossAxisCellCount` per item | Very low use; grid is recreated and scroll resets when the column count changes; no resize |
| [`dashboard`](https://pub.dev/packages/dashboard) | 0.0.4 | 2 Dec 2023 | 230 / 1,049 | Older resize/move dashboard | Unmaintained for three years |
| [`flutter_dashboard_grid`](https://pub.dev/packages/flutter_dashboard_grid) | 1.2.0 | 1 Nov 2026 | 0 / 99 | Fork of `dashboard` with edit-mode handles (resize bottom right, delete) | Negligible adoption |
| [`bento_layout`](https://pub.dev/packages/bento_layout) | 0.2.0 | 29 Jun 2026 | 2 / 124 | Bento layout by skyline bin-packing | Layout only |
| [`reorderables`](https://pub.dev/packages/reorderables) | 0.6.0 | 25 Jan 2023 | — | Reorderable wrap/table | SDK constraint `<3.0.0`; dead |

**`sliver_dashboard` details that matter here** (all [READ] — [README](https://github.com/scalz/sliver_dashboard/blob/main/README.md))
- Lift customisation: `itemFeedbackBuilder: (context, item, child)` wraps the dragged tile; "The floating proxy… is mounted in the root `Overlay`."
- Reflow: "the layout itself stays instantaneous and deterministic…; only the painted position of a moved tile is interpolated during the paint phase of `RenderSliverDashboard`. Each tile's content is cached behind a `RepaintBoundary`, so the slide is a GPU translation of the cached layer — no widget rebuilds, no re-rasterization."
- Resize: eight handles by default, `resizeHandleBuilder` for custom drawing, `resizeZoneResolver` to restrict to e.g. only `ResizeHandle.bottomRight`; press zone `resizeHandleSide` default 20, never below 8 px; `fluidResize` makes the tile follow the finger in pixels while "its slot stays behind as the snap-target placeholder", then settles in 120 ms.
- Size whitelist through `DashboardPolicy.isSizeAllowed(item, w, h)`; `minW/minH/maxW/maxH` per item.
- Drag start: long press by default on mobile, or `DragStartGesture.tap`, or handle-only via `DashboardDragStartListener`.
- Accessibility: keyboard grab/move/drop and screen-reader announcements ("Item {id} grabbed", "Row {y}, Column {x}"), with translatable strings via `DashboardGuidance`.
- Performance claim: drag and compaction of 1,000 items in well under 1 ms in AOT (maintainer's own benchmark).
- Haptics: only `onInteractionStart` is documented for haptics; `onItemDragUpdate(item, offset)` fires continuously.

### Inferences
- **Route A — adopt `sliver_dashboard`** (fastest to a complete editor). Configure: 4 logical columns on phones (so a "small" tile is 2×2, a wide tile 4×2, a tall tile 2×4, a large tile 4×4; exact whitelist is a design decision), `CompactType.vertical`, `isSizeAllowed` whitelist, only the bottom-end resize handle via `resizeZoneResolver`, `fluidResize: true`, `animateReflow: true` at 150 ms, `longPressDelay` 300–350 ms, `itemFeedbackBuilder` returning the tile wrapped in the app's own lit-lift widget (scale + stronger rim light + deeper under-glow, driven by one animation), `AutoScrollConfig(edgeExtent: 64, maxSpeed: 1000–1200)`. What must be proven in a one-to-two-day spike before committing: (1) Arabic: does the grid mirror columns under `Directionality.rtl`, and does the handle move to the bottom-left? (2) can a slot-change haptic be derived (placeholder position during drag)? (3) is a linear 150 ms slide good enough, or is a spring needed? (4) jiggle and badges layered on tiles without breaking its `RepaintBoundary` caching; (5) frame times on a mid-range Redmi with glass bars on top.
- **Route B — custom engine** (most control; matches "signature interaction"). Pieces:
  1. A pure-Dart layout model: ordered list of `{id, w, h}` and a deterministic packer (section 4). No Flutter dependency, fully unit-testable.
  2. Rendering: a `SliverToBoxAdapter` holding a custom multi-child layout (`CustomMultiChildLayout`, `Flow`, or a small `RenderBox`) that positions each tile from the packer's rectangle. Each tile sits in a `RepaintBoundary` and is moved by a per-tile spring (`AnimationController.unbounded` + `SpringSimulation`) applied as a translation, so reflow is compositor-only. `Flow` is attractive because its delegate repositions children during paint without relayout.
  3. Drag proxy in the root `Overlay` (`OverlayEntry` or `OverlayPortal`) so the lifted tile draws above the glass bars; the in-grid slot shows a dimmed placeholder outline.
  4. Gesture: `DelayedMultiDragGestureRecognizer` outside edit mode, `ImmediateMultiDragGestureRecognizer` inside (the same pair the framework's listeners use).
  5. Auto-scroll: the framework's `EdgeDraggingAutoScroller` is public and reusable (give it the proxy rect shrunk by the glass-bar insets), or a ticker-driven version with a 64 px zone.
  6. Resize: a handle widget whose pan updates a pixel rect on the proxy and a snapped span in the model once past 0.66 of a cell.
- My recommendation: run the Route A spike first because it buys resize, undo, persistence and accessibility for free; fall back to Route B if RTL, spring reflow or the slot haptic cannot be had. With only a few dozen tiles and a small size whitelist, Route B is a contained piece of work (the hard parts are the packer's edge cases and auto-scroll, both testable in isolation).
- `flutter_staggered_grid_view` remains a good static renderer for the non-edit dashboard under Route B only if its placement order matches the custom packer; otherwise a second layout algorithm would make tiles jump when entering edit mode. Using one packer for both modes avoids that.
- For plain 1D lists elsewhere in the app, switch the earlier notes' `onReorder` to `onReorderItem`.

### Gaps
- `sliver_dashboard` RTL behaviour, its source code quality, open issues and behaviour on Impeller were not inspected (only README, changelog and pub.dev metadata were read). Its README has a section on "AI-Assisted Contributions"; code review before adoption is advisable.
- Whether `sliver_dashboard` exposes the live placeholder cell during a drag (needed for per-slot haptics) is not documented in the README.
- No package was run; all capability statements are from documentation.
- `api.flutter.dev` could not be reached; framework facts are from the source files at the `3.47.0` tag instead, which is the stronger source.

---

## 4. Choosing and animating drop targets predictably; mirroring in Arabic

### Takeaway
There are two workable layout models: an ordered list fed to a deterministic packer (reorder changes the index), or free x/y coordinates with push-and-compact. For a narrow phone grid with a small size whitelist the ordered model is more predictable and makes RTL and accessibility trivial; whichever model is used, stability comes from testing the dragged tile's centre (not the finger) against cells, with a margin before the target switches. Apple's layout rule for RTL is to reverse positions whose order is meaningful and not to mirror physical things; the drag itself stays physical.

### Cited Findings
- AOSP launcher picks the drop area from the dragged view's **visual centre**, translated to the top-left cell for multi-span items ("the passed in point… corresponds to the center of the item, but we are searching based on the top-left cell, so we translate the point"), finds the nearest area, and only reorders when the distance to that cell is inside a "reorder radius" and the target cell differs from the last one. [READ] — [CellLayout.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/CellLayout.java), [Workspace.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/Workspace.java)
- It debounces with time: hint immediately, commit after 650 ms. It also keeps the previous solution and a direction vector (`mPreviousSolution`, `mDirectionVector`) so neighbours are pushed in the direction of travel. [READ] — same files
- Its resize uses distance hysteresis: a span changes only past 0.66 of a cell. [READ] — [AppWidgetResizeFrame.java](https://github.com/LineageOS/android_packages_apps_Trebuchet/blob/lineage-22.2/src/com/android/launcher3/AppWidgetResizeFrame.java)
- `sliver_dashboard`: default drag mode "cascade" pushes the tiles landed on; "swap" trades places; "Auto-Shrink on Drag" contracts neighbours to `minH` before pushing; with vertical compaction "a tile cannot be dropped past the end of the content (it would compact straight back)". It added "alphabetical ID-sorting tie-breakers… to ensure deterministic placement on multi-collision overlaps". [READ] — [README](https://github.com/scalz/sliver_dashboard/blob/main/README.md), [CHANGELOG](https://github.com/scalz/sliver_dashboard/blob/main/CHANGELOG.md)
- `flutter_staggered_grid_view` 0.8 offers two placement rules for the same ordered children: default (fill holes left before previous tiles) and `StaggeredGridPlacement.sparse` (keep strict order). [READ] — [CHANGELOG](https://github.com/letsar/flutter_staggered_grid_view/blob/master/CHANGELOG.md)
- Apple: "Show people whether a destination can accept dragged content… When there are multiple possible destinations, provide visual cues that help people identify one at a time"; "If it adds clarity, modify the drag image to help people predict the result… avoid creating a distracting experience in which the drag image is constantly and radically changing". [READ] — [HIG: Drag and drop](https://developer.apple.com/design/human-interface-guidelines/drag-and-drop)
- Apple RTL: "Reverse the positions of images when their order is meaningful"; "Flip controls that help people navigate or access items in a fixed order"; "avoid flipping interface icons that depict real-world objects". [READ] — [HIG: Right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left)
- Flutter's reorderable list already labels its move actions by axis (left/right for horizontal lists, up/down for vertical). [READ] — [widgets/reorderable_list.dart @3.47.0](https://github.com/flutter/flutter/blob/3.47.0/packages/flutter/lib/src/widgets/reorderable_list.dart)
- The existing notes already give the projection formula for a release with velocity (`target = position + v × 0.499`) in `motion_foundations.md`; not repeated here.

### Inferences
[PROPOSAL] A complete rule set:

1. **Model.** Dashboard = ordered list of tiles, each with a span from the whitelist. Packer: scan rows top to bottom, columns from the *start* edge, and place each tile, in list order, at the first position where it fits ("first fit"; choose once between hole-filling and strict order and never change it — hole-filling gives a tighter bento, strict order is more predictable; with a 4-column grid and four sizes, hole-filling with list-order tie-break is a reasonable default). The packer works in logical columns (0 = start).
2. **Target slot while dragging.** Take the proxy's centre (finger position minus the grab offset), not the raw finger. Find the cell under it and from that the insertion index: the index of the tile whose rectangle contains the centre, inserting before it when the centre is in its leading half and after it when in its trailing half (leading = start side horizontally, or top half when the tiles are stacked vertically).
3. **Hysteresis.** Keep the current target until the centre has moved at least 0.16 of a cell width beyond the boundary of the current target's region (equivalent to requiring about two-thirds penetration, the same ratio AOSP uses for resize), *or* has rested in the new region for 120 ms. Never re-evaluate while the neighbours' reflow animation for the last change is younger than about 80 ms. This prevents flicker when a move makes the tile under the finger swap sides.
4. **Preview.** Run the packer on the list with the dragged tile moved to the candidate index; animate every tile whose rectangle changed. Show a faint outline (rim light only, no fill) at the dragged tile's own packed rectangle so the landing spot is visible under the lifted proxy. One haptic tick per target change.
5. **Release.** If the finger has velocity, project the centre with the existing formula and evaluate the target once more at the projected point only when the projected point is in an adjacent slot (do not let a flick throw a tile across the screen). Then spring the proxy into its rectangle with the release velocity; lighting and scale return on the same spring; drop haptic when the spring first crosses the target.
6. **Invalid states.** A tile wider than the remaining columns simply wraps to the next row (the packer handles it), so there is no "not allowed" state in the ordered model; this is its main advantage over free x/y placement.
7. **Resize.** The handle changes the span through the whitelist in order of area; neighbours re-pack live as in step 4; the tile's content cross-fades between size variants rather than stretching (Apple: avoid "expanding a smaller widget's content to simply fill a larger area").

**Arabic (RTL)**
- Slot order mirrors: logical column 0 is at the right. Map packer output to pixels with `x = width − logicalX − tileWidth` when `Directionality.of(context) == TextDirection.rtl`. Stored layouts stay in logical order, so the same saved dashboard reads start-to-end in both languages.
- "Leading half" in rule 2 becomes the right half. Accessibility actions "Move earlier/later" need no change; if directional labels are used they must swap.
- The drag follows the finger physically in both directions; auto-scroll is vertical and unaffected.
- Remove badge at top-start (top-right in Arabic), resize handle at bottom-end (bottom-left in Arabic), "+" at top-start, "Done" at top-end.
- Not mirrored: the light direction on tiles and the lifted proxy's shadow (physical, per the existing RTL notes), the jiggle, and the contents of charts that the existing notes already mark as non-mirrored.

### Gaps
- No published description of iOS's drop-target or hysteresis logic was found; the rule set above is engineered from AOSP's approach and general practice, not copied from Apple.
- Whether the iOS resize handle moves to the lower-left in Arabic was not confirmed (the bottom-end placement is inferred from Apple's general RTL rule).
- AOSP's `getReorderRadius` formula was not read.
- The hysteresis numbers (0.16 cell, 120 ms, 80 ms) are untested starting values.

---

## 5. Interaction with the rest of the stack (performance, glass bars, live tiles, persistence and undo)

### Takeaway
Reflow and jiggle must be transform-only on cached tile layers; that pattern is confirmed by `sliver_dashboard`'s design and matches the existing performance notes. The real cost risk is continuous motion (jiggle, reflow, auto-scroll) underneath the refracting glass bars, which forces the backdrop effect to recompute every frame. Persist once per completed gesture, and give undo.

### Cited Findings
- Transform-only reflow of cached tiles: "Each tile's content is cached behind a `RepaintBoundary`, so the slide is a GPU translation of the cached layer — no widget rebuilds, no re-rasterization. Hit-testing and screen-reader focus use the final position immediately". [READ] — [sliver_dashboard README](https://github.com/scalz/sliver_dashboard/blob/main/README.md)
- Cost of live resize: with a builder that rebuilds on the tile's live pixel size, fluid resize "means a content rebuild at pointer frequency", which is why it is off by default. [READ] — same
- Persistence contract in the same package: `onLayoutChanged` "is called once per completed transaction, never per frame" (drag end, resize end, add/remove, import, undo/redo); the README debounces writes by 300 ms; `exportLayout()` returns JSON-ready maps and `importLayout` "validates the data, corrects bounds if the slot count has changed, and resolves overlaps"; the persistence key should include the column count. [READ] — same
- Undo in the same package: history of 30 by default, "One entry per completed operation — a 100-frame drag records" one entry; `undo()` is refused while a gesture is in flight; for undo of a delete it recommends soft deletes so "restored items remain valid". [READ] — same
- Apple: "Prefer letting people undo a drag-and-drop operation." [READ] — [HIG: Drag and drop](https://developer.apple.com/design/human-interface-guidelines/drag-and-drop)
- Apple, Reduce Motion: reduce "automatic and repetitive animations". [READ] — [HIG: Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- The existing notes already establish: one `RepaintBoundary` per tile with timers' digits in their own boundary; every repaint beneath a `BackdropFilter` forces it to recompute; `disableAnimations` handling at 3.47 (`liquid_glass_depth_flutter.md`, `rtl_accessibility_performance.md`). Not re-researched.

### Inferences
[PROPOSAL]
- **Layers while editing.** Each tile: `RepaintBoundary` → static lit face (already baked per the existing recipe) → content. Edit-mode motion (jiggle rotation, reflow translation, lift scale) is applied *outside* that boundary as a transform, so no tile repaints. Badges and the handle are siblings outside the boundary, faded in over about 150 ms.
- **Shadows and glow.** Do not animate blur radius per frame on many tiles. Only the one lifted proxy animates its under-glow and rim light; resting tiles keep baked lighting. For the proxy, cross-fade between two pre-drawn states (rest and lifted) with opacity instead of re-blurring each frame.
- **Jiggle versus glass bars.** Continuous jiggle under two refracting bars is the most expensive combination in the app. Options, in order of preference: (a) in edit mode swap the glass bottom bar for the edit toolbar and render both bars with a cheaper frosted preset (or a static blur captured once) for the duration of the mode; (b) jiggle only tiles whose rectangles do not intersect the bars' regions; (c) make the jiggle a settling gesture rather than a loop — a short wobble on entering edit mode and on each reflow, then still — which is also the calmer, more "tasteful" choice and removes the idle battery cost. Measure (a)+(continuous) against (c) on a mid-range Redmi before deciding.
- **Proxy above glass.** Put the drag proxy in the root `Overlay` so it passes over the bars, not under them; its shadow then falls on the glass, which reads as correct depth. Auto-scroll hot zones start at the inner edges of the bars.
- **Live tiles.** In edit mode pause chart entrance animations and any looping sheen; let running timers keep ticking (their digits already repaint in their own small boundary) because a frozen timer looks broken. Build the proxy from the same widget (moved with a `GlobalKey` or rebuilt from the same model) rather than a bitmap snapshot so a timer keeps counting while held. During fluid resize, render the tile's *current* size variant scaled to the pixel rect and swap to the new variant only when the span snaps, to avoid per-pixel rebuilds.
- **Scroll and gestures.** Outside edit mode the dashboard scrolls normally and a long press lifts; a finger that moves before the long-press delay scrolls instead (the same rule `sliver_dashboard` documents). In edit mode vertical drags that begin on empty space scroll; drags that begin on a tile move it.
- **Persistence.** Save the ordered list `[{id, sizeKey}]` per column-count breakpoint, written once per completed operation with a 300 ms debounce, plus a snapshot taken on entering edit mode. Removing a tile from the dashboard hides it (the tracker and its data are untouched), so undo is always safe.
- **Undo.** Two levels: a per-operation history while in edit mode (an undo button in the edit toolbar; 30 steps is ample), and after "Done" a brief "Layout updated — Undo" affordance that restores the entry snapshot. System back in edit mode exits the mode (keeping changes), it does not discard.
- **Budget check.** Worst case is a resize or drag that re-packs every visible tile while auto-scrolling under glass: perhaps 8–12 tiles translating at once. Because each is a cached layer, the cost is compositing plus the backdrop effect; the packer itself is microseconds at this size (the package's benchmark for 1,000 items is under 1 ms).

### Gaps
- No measurement exists (in the sources found or the existing notes) of many-tile transform animation under a refracting `BackdropFilter`/shader bar on Xiaomi/Redmi or Samsung mid-range devices with Impeller. This needs an on-device test before the jiggle style is fixed.
- How iOS treats live widget content during a drag (snapshot versus live) was not found.
- Whether moving a tile between the grid and the `Overlay` with a `GlobalKey` preserves running animation state without a visible hitch on 3.47 was not tested.
