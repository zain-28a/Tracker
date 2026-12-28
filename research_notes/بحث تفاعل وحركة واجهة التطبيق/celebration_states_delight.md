# Celebrations, streaks, empty and loading states, onboarding and emotional design

Research date: 28 December 2026. Researcher notes for the report writer.

**How to read the evidence labels in this file**

- **[READ]** = I opened the source page in this session and the claim is taken from its text.
- **[SNIPPET]** = the claim comes only from a web-search result summary; the source page itself could not be opened (this environment blocks most hosts). Treat as unverified until someone reads the page.
- **[PROPOSAL]** = my own design recommendation or parameter. These numbers are starting values to tune on device, not sourced facts. They appear only under "Inferences".

**Hosts that could be read directly:** `developer.apple.com` (HIG pages via their `.md` form, one WWDC transcript), `developer.android.com`, `pub.dev`.
**Hosts blocked in this session (need allow-listing to verify):** `blog.duolingo.com`, `nngroup.com`, `rive.app`, `docs.flutter.dev`, plus every third-party blog. All Duolingo, NN/g, Rive-docs and Flutter-docs claims below are therefore [SNIPPET] unless stated otherwise.

---

## 1. How acclaimed apps celebrate (structure, duration, haptics and sound, frequency, scaling)

### Takeaway
The only things I could verify from primary sources are Apple's principles, not exact timings: celebrate only "sufficiently important" completions, keep sound, haptic and visual in the same tempo, and use anticipation (haptic leads, sound answers). No primary source gave an exact duration, spring value or haptic pattern for Apple Fitness ring closure, Duolingo's streak screen, Things, Headspace, Finch or Opal; those must be measured by frame-stepping screen recordings.

### Cited Findings

**Apple: when to celebrate at all**
- [READ] "When it makes sense, confirm that a significant action or task has completed… It's generally best to reserve this type of confirmation for activities that are sufficiently important — because people typically expect their action or task to succeed, they only need to know when it doesn't." — [Apple HIG, Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback)
- [READ] "The most effective feedback tends to match the significance of the information to the way it's delivered." — [Apple HIG, Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback)
- [READ] Feedback should be delivered through several channels at once ("color, text, sound, and haptics") so it still lands when the phone is silenced or the person looks away. — [Apple HIG, Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback)

**Apple: audio-haptic-visual pairing (WWDC19 session 810, "Designing Audio-Haptic Experiences")**
- [READ] Three principles. Causality: "for feedback to be useful; it must be obvious what caused it." Harmony: "things should feel the way they look, the way they sound." Utility: "adding audio and haptic feedback only when you can provide clear value… Use moderation. Don't add sound and haptics just because you can." — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810/)
- [READ] Apple Pay confirmation: the team wanted "the sound and the haptics to perfectly match the animation on screen, the check mark"; copying the sound's waveform into the haptic was worse than "two simple taps". Rule given: "They don't always necessarily have to play the same thing, but they do have to play in the same tempo." — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810/)
- [READ] Anticipation pattern (Apple Watch alarm): ramping the haptic up and cutting it before the sound "creates anticipation", and "the sound plays as an answer to the haptic." — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810/)
- [READ] Added latency between visual and audio/haptic breaks the illusion ("It's clearly broken"). The session gives no numeric latency threshold. — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810/)
- [READ] The Apple Watch crown animation was changed by the motion team "so it snaps to the sound and the haptics" (motion was adapted to the feedback, not the reverse). — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810/)
- [READ] A full-screen Messages effect with "sound and haptics… perfectly synchronized to the animation" is described as "a delightful moment for a special occasion". — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810/)

**Apple: haptic vocabulary relevant to celebrations**
- [READ] "Use system-provided haptic patterns according to their documented meanings." Success = "a task or action has completed". Impact haptics are "a physical metaphor… a tap when a view snaps into place or a thud when two heavy objects collide." — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)
- [READ] "you generally want to match the intensity and sharpness of a haptic with the intensity and sharpness of the animation it accompanies." — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)
- [READ] "Avoid overusing haptics. Sometimes a haptic can feel just right when it happens occasionally, but become tiresome when it plays frequently… Often, the best haptic experience is one that people may not be conscious of, but miss when it's turned off." — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)
- [READ] "In most apps, prefer playing short haptics that complement discrete events." and "Make haptics optional." — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)
- [READ] watchOS defines an "Up" haptic for "an important value increased above a significant threshold" and "Start"/"Stop" haptics specifically for timers. Useful as a naming model for this app's own haptic set (threshold crossed, timer start, timer stop). — [Apple HIG, Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)

**Android: haptic rules that decide what a celebration may feel like on Xiaomi/Samsung**
- [READ] "When it comes to haptic feedback on mobile devices, less is more." Guidelines: "Favor rich and clear haptics over buzzy haptics", "Be consistent", "Be mindful of frequency of use, and importance." — [Android, Haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles)
- [READ] "Given the choice of buzzy haptics or no haptics for touch feedback, choose no haptics." — [Android, Haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles)
- [READ] "More important events… should be stronger than changing a toggle or scrolling"; effects can "become stronger as the interaction reaches a target, for example gradually increasing the amplitude of a sequence of ticks". — [Android, Haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles)
- [READ] A good key-click signal lasts 10–20 ms, but "the actuator may continue to ring for another 20 to 50 milliseconds"; avoid `VibrationEffect.createOneShot` and `Vibrator.vibrate(long)` for feedback. — [Android, Haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles)
- [READ] "Rich haptics are supported by fewer devices, so it's important to have a fallback strategy." — [Android, Haptics design principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles)
- [READ] Composition primitives named on the page: `PRIMITIVE_CLICK`, `PRIMITIVE_TICK`, `PRIMITIVE_LOW_TICK`, `PRIMITIVE_SLOW_RISE`, `PRIMITIVE_QUICK_RISE`, `PRIMITIVE_QUICK_FALL`, `PRIMITIVE_SPIN`, `PRIMITIVE_THUD`. "a 5 to 10 ms gap between two primitives is too short to be detectable. Use a gap on the order of 50 ms or longer". Spins: gaps of 10–50 ms change the feel; "Don't use a gap that is longer than 100 ms". — [Android, Create custom haptic effects](https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects)
- [READ] Compatibility: `VibrationEffect.Composition` has no automatic fallback; check `vibrator.areAllPrimitivesSupported(...)`. On devices without amplitude control, non-zero amplitudes are rounded up to 100% (check `vibrator.hasAmplitudeControl()`). From "Android 16 (26Q4)" `VibrationEffect.Builder` is the recommended API and adds automatic framework-level fallback; Android 16 (API 36) adds `BasicEnvelopeBuilder` and `WaveformEnvelopeBuilder` (no fallback for envelopes). — [Android, Create custom haptic effects](https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects)

**Apple Fitness (rings and awards)**
- [SNIPPET] Apple's limited-edition challenges award a virtual medal in the Fitness app plus animated stickers; the April 2025 "Global Close Your Rings Day" award came with 10 animated stickers and an animated Messages badge, and a physical enamel pin based on the digital badge. — [Apple Newsroom, Apr 2025](https://www.apple.com/newsroom/2025/04/get-active-with-apple-watch/); [9to5Mac](https://9to5mac.com/2025/04/14/new-apple-watch-10-year-challenge-gets-you-a-limited-edition-reward/)
- [SNIPPET] The January 2027 "Ring in the New Year" challenge requires closing all three rings seven days in a row and awards a virtual medal plus five animated stickers. — [9to5Mac, 15 Dec 2026](https://9to5mac.com/2026/12/15/apple-watch-new-year-challenge-2027/)
- [SNIPPET] Users refer to the ring-closure celebration as a "fireworks" animation; forum threads show it is delivered as a notification-style moment on the watch (it stopped appearing for some users when wrist detection was off). — [Apple Community thread](https://discussions.apple.com/thread/252009834?page=5)

**Duolingo**
- [READ] Duolingo's VP of design: "we're not an education company. We're a fun and motivation company." Character animations play when the learner gets something right and are described as "a reward in themselves"; retention relies on "quick lessons, compelling rewards, and unapologetic encouragement to keep their streaks alive." The article contains nothing on Rive, haptics or sound. — [Apple Developer, Behind the Design: Duolingo](https://developer.apple.com/news/?id=jhkvppla)
- [SNIPPET] Duolingo's own post on the streak-milestone animation says the team iterated on timing "with multiple passes of rough animation before settling on rhythm and energy". — [Duolingo blog, streak milestone design animation](https://blog.duolingo.com/streak-milestone-design-animation)
- [SNIPPET] The everyday post-lesson streak screen shows the day count, then the character "spins and bursts into an orange flame"; special animations are reserved for milestone days, ordinary days get a lighter screen. — [Duolingo blog, how the streak builds habit](https://blog.duolingo.com/how-duolingo-streak-builds-habit); [Deconstructor of Fun (third party)](https://duolingo.deconstructoroffun.com/mechanics/streaks)
- [SNIPPET] A Duolingo motion designer's principle: every animation should have a "beat" even without sound. — search summary of a LinkedIn post, not an official source ([result](https://co.linkedin.com/in/felipe-quintero-a3487b167))
- [SNIPPET, low confidence] A LinkedIn post claims one new streak-milestone animation made new learners +1.7% more likely to still be active a week later. Not found on an official page. — same search result as above
- [SNIPPET, third party] A recorded 50-day milestone sequence is described as: object cracks open to reveal the mascot, full-screen burst, number ticker counting 0→50 with bouncy physics, then staggered calendar reveals. No timings given. — [60fps.design](https://60fps.design/shots/duolingo-50-day-streak-animation)

**Gentler Streak**
- [SNIPPET] Apple Design Award winner 2024; Apple describes it as helping users "thoughtfully track exercise, rest, and wellness". The app lets users set status to sick, injured or on a break, and "is also just as likely to remind you to take a break as it is to push yourself a little harder." Co-founder Katarina Lotrič: sometimes a 15-minute walk is enough. — [Apple Design Awards 2024](https://developer.apple.com/design/awards/2024); [Apple Developer story (Korean edition surfaced)](https://developer.apple.com/kr/news/?id=3m0ht22s); [Sketch blog](https://sketch.com/blog/gentler-streak)

**Things 3**
- [SNIPPET, third party, low confidence] A design-study blog describes the completion sequence as: circle fills, check appears, row slides away, with a soft sound, and states the checkbox animation takes 500 ms. This is not from Cultured Code. — [blakecrosley.com design study](https://blakecrosley.com/guides/design/things)

**Headspace, Finch, Opal**
- [SNIPPET, secondary] Finch lets users switch streaks off completely. — [Headway roundup](https://makeheadway.com/blog/self-care-apps/)
- [SNIPPET, secondary, date unknown] Headspace offered a way to hide streak data on the account page. — [Prototypr](https://blog.prototypr.io/headspace-design-the-missing-ingredient-279ad88609fc)
- No usable result for Opal.

### Inferences

- **A three-tier ladder is the pattern that the verified sources support.** Apple says confirmation should be reserved for sufficiently important completions and matched to significance; Android says strength should correlate with importance and frequency; Duolingo (snippet) reserves the big animation for milestone days. So scale by rarity, not by adding more of everything.
- **[PROPOSAL] Tier table for this app** (all values are starting points to tune on a Redmi and a Galaxy):

  | Tier | Fires when | Expected frequency | Visual | Total length | Haptic | Sound |
  |---|---|---|---|---|---|---|
  | T0 Acknowledge | every log, check-off, timer stop | many per day | in-place: check draws, tile presses and releases, number rolls | 150–300 ms | one light tick | none (or optional tick, off by default) |
  | T1 Daily completion | daily goal of one tracker reached | ≤ once per tracker per day | tile-local: ring/bar overshoots and settles, white glint sweeps the tile's top edge once, a few data-coloured particles stay inside the tile bounds | 600–900 ms | two taps in the animation's tempo (see below) | one short soft note, optional |
  | T2 Milestone | 7/30/100/365 days, 100th entry, first full week, personal record | a few times per month at most | full-screen takeover over a dimmed, blurred app: anticipation → peak → settle → dismiss | 2.5–4 s, skippable by tap after ~600 ms | composed pattern: rise → thud → fading ticks | short designed sting ≤ 2 s, respects silent mode |
  | T3 Signature | 365 days, 1000th entry, anniversary of first use | ≤ a few per year | T2 plus a 3D keepsake (medal/token) the user can rotate, saved to a "Milestones" shelf | 4–6 s, then interactive | T2 pattern plus light ticks while rotating the object | sting with a longer tail |

- **[PROPOSAL] T2 sequence beats** (derived from the WWDC anticipation idea "haptic rises, sound answers" and the Apple Pay "same tempo" rule):
  1. *Anticipation, 0–400 ms:* background dims to about 60% scrim and blurs; the triggering tile lifts (scale 1.00 → 1.04, shadow grows) and its data colour starts to glow. Haptic: `PRIMITIVE_SLOW_RISE` on Android, or a soft continuous ramp on iOS.
  2. *Peak, 400–700 ms:* the key figure (white) scales in from 0.6 with a spring (stiffness ≈ 180, damping ≈ 12, mass 1, i.e. clearly under-damped, one visible overshoot); a single shockwave ring expands from the figure; particles in the tracker's colour burst once. Haptic: one `PRIMITIVE_THUD` (or heavy impact) on the exact frame the figure hits full size; the sound's attack lands on the same frame.
  3. *Settle, 700–1800 ms:* number ticker counts the last few units up; particles fall and fade under gravity; secondary line of copy fades in (200 ms, 12 px rise). Haptic: 2–3 `PRIMITIVE_TICK` at falling scale (0.6, 0.4, 0.2) spaced ≥ 80 ms apart so they are discernible (Android says ≥ 50 ms).
  4. *Rest, 1800 ms onward:* static, calm frame with one primary white button ("Done") and a quiet secondary ("Share"). Nothing loops except a very slow glow. Never auto-dismiss a milestone the user earned; never block for longer than the anticipation beat before tap-to-skip works.
- **[PROPOSAL] T0 parameters:** press scale 0.97, release with spring (stiffness ≈ 400, damping ≈ 28, mass 1: damping ratio ≈ 0.70, so under-damped rather than near-critical — critical damping at this stiffness is 40; the theoretical overshoot is about 5% of the travel, which is not visible on a 0.97 → 1.00 scale change. *Corrected in verification pass.*); check stroke draws in 180–220 ms; row leaves after a 400–600 ms hold so the user can undo by tapping again. The third-party "500 ms" figure for Things is in the same range but is not verified.
- **Haptic pairs "in tempo", not waveform copies.** Per the Apple Pay example, T1 should be two simple taps timed to the two visible beats (ring closes, ring settles), not a long buzz.
- **On cheap actuators, drop to silence rather than buzz.** Android's rule ("choose no haptics" over buzzy) means the T2 composed pattern must be gated by `areAllPrimitivesSupported`; if it fails, play a single predefined click on the peak frame only. On devices without amplitude control, all scaled ticks become 100%, so the fading-ticks tail must be removed there.
- **Sound should be opt-in or at least mutable, and never the only carrier.** Apple requires feedback to work with the device silenced; many Android users keep media volume up unintentionally, so a surprise chime in public is a real risk. Default: haptics on, sound on only for T2/T3, both switchable in Settings.
- **Scaling with achievement size:** scale *one* variable per tier (duration, screen area, depth of haptic, presence of a keepsake) instead of particle count. A black UI with white key figures gets its drama from light: glow intensity, shockwave radius and a specular sweep are more on-brand than more confetti.
- **Flutter build notes:**
  - Springs: `SpringSimulation` with `SpringDescription(mass:, stiffness:, damping:)` driven by an `AnimationController.animateWith(...)`. (From my own knowledge of the Flutter API; `docs.flutter.dev` was unreachable, so re-check signatures.)
  - Haptics: Flutter's built-in `HapticFeedback` (`lightImpact`, `mediumImpact`, `heavyImpact`, `selectionClick`) covers T0/T1. The composed T2 pattern needs a small platform channel calling `VibrationEffect.Composition` / `VibrationEffect.Builder` on Android and Core Haptics on iOS, because the built-in class exposes no primitives. (API names on the native side are from the Android page I read; the Flutter-side names are from memory.)
  - Synchronisation: trigger haptic and sound from the animation's own status/value listener at the peak frame, not from a parallel `Future.delayed`, so they cannot drift.
  - Reduced motion: when `MediaQuery.of(context).disableAnimations` is true (the flag is a property of `MediaQueryData`, not a static on `MediaQuery`; also check `MediaQueryData.reduceMotion` for iOS Reduce Motion — *corrected in verification pass*), replace T1/T2 with a cross-fade to the rest frame plus the single peak haptic.

### Gaps
- No primary source for exact durations, easing or haptic patterns of: Apple Fitness ring closure and award reveal, Duolingo streak and lesson-complete screens, Things completion, Headspace, Finch, Opal. These need frame-by-frame measurement of screen recordings (60/120 fps) on real devices.
- Whether Apple's Fitness awards are real-time 3D models or pre-rendered could not be confirmed from any source found.
- The Duolingo milestone day thresholds and the "+1.7%" retention figure could not be confirmed on an official page (`blog.duolingo.com` blocked).
- Nothing found for Opal's milestone or "gem" design.
- I found no documentation of how often Apple or Duolingo cap celebrations per day.

---

## 2. Evidence and criticism: streaks, loss aversion, guilt, gamification backlash; designs that avoid shame

### Takeaway
The best peer-reviewed evidence (Silverman and Barasch, Journal of Consumer Research 2023) says the motivating power of a streak comes from how the log *displays* it, that a visibly broken streak is especially demotivating, and that the damage shrinks when the person can repair the streak or does not blame themselves. That supports showing consistency without a fragile counter, offering repair, and never announcing a break.

### Cited Findings
- [SNIPPET — abstract-level, paper not read] Silverman, J. and Barasch, A., "On or Off Track: How (Broken) Streaks Affect Consumer Decisions", *Journal of Consumer Research* 49(6), 1095–1117 (2023), DOI 10.1093/jcr/ucac029. Across seven studies, intact streaks highlighted in behavioural logs increased subsequent engagement relative to highlighted broken streaks. — [INSEAD publication page](https://www.insead.edu/faculty-research/publications/journal-articles/or-track-how-broken-streaks-affect-consumer); [University of Delaware repository](https://udspace.udel.edu/items/42ce576b-8e1f-429a-8541-e29e48dbcfbb)
- [SNIPPET] The effect is independent of actual past behaviour and "depends solely on how that behavior is represented within the log". — [CU Boulder summary](https://www.colorado.edu/business/faculty-research/2023/04/19/or-track-how-broken-streaks-affect-consumer-decisions)
- [SNIPPET] Moderators: the intact-versus-broken gap grows when people blame themselves for the break and shrinks when they can repair the broken streak. — same sources as above
- [SNIPPET] Lead author's practical advice: broken streaks are especially demotivating; apps should avoid "you broke your streak" messages and offer easier ways to keep streaks going. — [phys.org, Mar 2024](https://phys.org/news/2024-03-streaks.html); [University of Delaware Lerner](https://lerner.udel.edu/seeing-opportunity/lerner-professor-researches-how-streaks-motivate-us/)
- [SNIPPET — company-reported, relayed by secondary sources] Duolingo: loss aversion builds sharply between day 1 and day 7, then flattens, which is why they concentrate tests on the first week. Streak Freeze reportedly raised next-week return by 4% and cut deletions attributed to broken streaks by 5%; allowing two freezes instead of one raised daily active learners by 0.38%. Original Duolingo publications for these numbers were not found. — [Fabulous podcast summary of Lenny's Podcast](https://www.thefabulous.co/pod/lennys-podcast/duolingo-streaks-a-product-case-study/); [BP Studio blog](https://global.bestpartner.bp-studio.com/blog/how-duolingos-streak-freeze-cut-app-deletions-by-5-a-retenti-a28a0c54)
- [SNIPPET — opinion] Critics argue streaks "frequently backfire once users miss a day", triggering the abstinence-violation effect and quitting, and that a streak measures showing up, not the outcome. — [Professor Game podcast](https://www.professorgame.com/podcast/423/); [habitwords.com](https://habitwords.com/duolingo-streak/)
- [SNIPPET — title only] Hadi Mogavi et al., "When Gamification Spoils Your Learning: A Qualitative Case Study of Gamification Misuse in a Language-Learning App" exists on arXiv; findings not read. — [arXiv 2203.16175](https://arxiv.org/pdf/2203.16175)
- [SNIPPET — student thesis, not peer reviewed] Interviews with Calm, Finch and Forest users: keeping a streak can be intrinsically rewarding, but losing it can harm wellbeing; participants report guilt. — [University of Twente thesis](https://essay.utwente.nl/fileshare/file/96506/Krasteva_BA_BMS_.pdf)
- [SNIPPET — secondary, unverified] A Substack summary cites Castro and Valença (2025) as finding guilt or frustration on streak loss even with freezes, and Kuo, Zhao and Scott (2026) as coining "gamified obligation". Original papers not located. — [heydrvanessa Substack](https://heydrvanessa.substack.com/p/is-it-a-habit-or-a-high-score)
- [SNIPPET — counter-evidence] Gamification is not uniformly harmful: a smoking-cessation app study found levels and achievements likely helped short-term abstinence; an RCT of the gamified app eQuoo reported reduced anxiety and depression scores. — [PMC9932870](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9932870/); [PMC10403802](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10403802/)
- [SNIPPET] Shame-avoiding product designs in the wild: Gentler Streak's sick / injured / on-a-break status and rest reminders; Finch's option to turn streaks off; Headspace's (dated) option to hide streak data. — sources listed in section 1

### Inferences
- **Because the effect lives in the representation, the representation is the design lever.** A tracker can keep the benefit of visible continuity and avoid most harm by choosing what to draw:
  - Show a **consistency ratio** ("26 of the last 30 days") and a heat-map or dot row, where one missed day is a single dim dot among lit ones, instead of a counter that resets to 0.
  - Keep "current run" as a secondary, quiet figure; make "best run" and "total days" permanent so a lapse never deletes visible achievement.
  - **Never fire a negative moment.** No animation, haptic, notification or red state for a break. The Silverman advice (snippet) is explicit about "you broke your streak" messages.
- **Build repair in, because repair reduces the drop.** [PROPOSAL] Options, in order of gentleness: (a) per-tracker schedule (e.g. 4 days a week) so off-days are not misses; (b) automatic grace: one skipped day per rolling 7 days does not break the run; (c) explicit states "paused / sick / travelling" that freeze the run with a neutral hatch pattern on the timeline; (d) back-fill: logging yesterday's entry today is allowed for 24–48 h. Label these as rest, not as consumable "freezes" to buy, to stay out of game-economy territory.
- **Reduce self-blame in the copy.** Since the gap grows with self-attribution, lapse copy should be factual and forward-looking ("Last logged Tuesday. Pick up today?"), in both Arabic and English, with no exclamation or moral language.
- **Streaks should be opt-in per tracker.** A fully customisable tool tracks things where a streak is meaningless or harmful (mood, symptoms, spending, weight). [PROPOSAL] Default: streak display off for negative-valence or measurement-type trackers, on for habit-type templates, always switchable.
- **Celebrate accumulation and return, not only unbroken chains.** Milestones such as "100 entries", "30 active days this quarter", and a quiet "welcome back" moment after a gap give the T2 celebration reasons to fire that cannot be lost.
- **Loss-aversion notifications are the line between "alive" and "a game".** The Duolingo numbers (unverified) show they work for retention; the criticism shows the cost. For a premium personal tool, reminders should be user-scheduled and neutral, with no "your streak is about to end" urgency by default.

### Gaps
- I did not read the full Silverman and Barasch paper; effect sizes and study designs are unverified.
- The Duolingo percentages (4%, 5%, 0.38%) and the day-1-to-7 loss-aversion claim are relayed by secondary sources; official posts could not be opened.
- No independent randomised study of streak freezes or of "consistency ratio versus streak counter" displays was found.
- A fitness-app guilt study said to be in *BJPsych Open* (493 users) and a 2019 Apple Watch compulsion study were mentioned only by a consumer site I judge unreliable; not included as findings.
- No peer-reviewed CHI/HCI paper specifically on streak-lapse anxiety was located in this session.

---

## 3. Tools for rich animation in Flutter in 2026

### Takeaway
Verified on pub.dev this week: `rive` 0.15.0 (MIT, depends on `rive_native` 0.2.0, own Rive Renderer or Flutter's), `lottie` 3.8.2 (MIT, pure Dart), `dotlottie_flutter` 0.4.0 (MIT, state machines and themes), `flutter_animate` 4.5.2 (BSD-3, not updated for about two years), `confetti` 0.8.0 (MIT, about two years old), and `flutter_scene` 0.25.1 (MIT, pre-1.0, needs Flutter 3.47.6+ and Flutter GPU). Rive is the right tool for interactive, data-driven hero moments; custom fragment shaders and a hand-written particle painter fit the black, light-driven look better than a confetti package.

### Cited Findings

**Rive**
- [READ] `rive` latest version 0.15.0, "published 4 days ago" (so about 24 Dec 2026); MIT; Android, iOS, Linux, macOS, web, Windows; depends on `rive_native` 0.2.0. — [pub.dev/packages/rive](https://pub.dev/packages/rive)
- [READ] Renderer is chosen when creating a Rive `File`: `Factory.rive` (the Rive Renderer) or `Factory.flutter` (Flutter's renderer, Skia or Impeller). — [pub.dev/packages/rive](https://pub.dev/packages/rive)
- [READ] The page still warns of "rendering and performance discrepancies" on Impeller and suggests testing with `--no-enable-impeller`. Note this advice predates Impeller being mandatory; see the Flutter findings below. — [pub.dev/packages/rive](https://pub.dev/packages/rive)
- [READ] `rive_native` 0.2.0, MIT, publisher rive.app (verified), a "Dart plugin that interfaces with the core Rive C++ runtime, powered by the Rive Renderer"; "All core Rive features are supported"; both renderers supported on all six platforms; prebuilt native libraries are downloaded at build time (`dart run rive_native:setup` to troubleshoot or build from source); scripting uses a `RIVE_SCRIPTING` define defaulting to `luau`. Popularity shown: 411k downloads. No size or performance figures on the page. — [pub.dev/packages/rive_native](https://pub.dev/packages/rive_native)
- [SNIPPET] Rive docs list `rive_native` features: Data Binding, Responsive Layouts, Scrolling, N-Slicing, Vector Feathering. — [Rive docs, Rive Native for Flutter](https://rive.app/docs/runtimes/flutter/rive-native)
- [SNIPPET — single third-party measurement] RevenueCat engineering measured the Android Rive runtime at about 1.8 MB uncompressed; their sample `.riv` was 30 KB. — [RevenueCat engineering blog](https://www.revenuecat.com/blog/engineering/paywalls-custom-anims)
- [SNIPPET — vendor claim] Rive files are claimed to be 10–15× smaller than uncompressed Lottie JSON; LottieFiles counters that the gap "has closed" with compressed `.lottie`. — [unicornicons.com comparison](https://unicornicons.com/blog/lottie-vs-rive-performance); [LottieFiles blog](https://lottiefiles.com/blog/lottie-animations/lottiefiles-or-rive)
- [SNIPPET — unverified, relayed] A Callstack low-end-Android test reportedly found Lottie at about 17 fps against Rive at about 60 fps, with Rive using more graphics memory (about 276 MB total against 246 MB). This was a React Native test, not Flutter. — [aicssanimations.com guide relaying it](https://www.aicssanimations.com/guides/rive-vs-lottie)

**Lottie and dotLottie**
- [READ] `lottie` 3.8.2, "published 56 days ago"; MIT; publisher xaha.dev; "an unofficial conversion of the Lottie-android library in pure Dart"; all six platforms. Supports `.lottie` archives via `LottieComposition.decodeZip` and `.tgs` via `decodeGZip`. `renderCache` (since v3.0) trades memory for lower CPU/GPU use. Frame rate defaults to the After Effects export rate; `FrameRate.max` available. Runtime changes via `LottieDelegates` / `ValueDelegate` (colour, opacity, position, text). — [pub.dev/packages/lottie](https://pub.dev/packages/lottie)
- [READ] `dotlottie_flutter` 0.4.0, "published 5 days ago"; MIT; publisher lottiefiles.com (verified); six platforms; "State machine support with interactive inputs", "Theme support". Limits: external assets not supported on Windows/Linux and ignored on Android with `useOpenGL: true`; local files not supported on web; Android needs the jitpack repository; Windows/Linux use dotlottie-rs via FFI, other platforms use native implementations (so on Android/iOS it is a platform view or texture, not Dart-drawn; the page does not say which). — [pub.dev/packages/dotlottie_flutter](https://pub.dev/packages/dotlottie_flutter)

**flutter_animate and confetti**
- [READ] `flutter_animate` 4.5.2, "published 2 years ago"; BSD-3-Clause; publisher gskinner.com. Effects: fade, scale, slide, align, flip, blur, shake, shimmer, shadows, crossfades, follow path, colour effects. "`ShaderEffect` makes it easy to apply animated GLSL fragment shaders to widgets." `ScrollAdapter` drives an animation from a scroll position. Durations inherit from the previous effect or from `Animate.defaultDuration`. — [pub.dev/packages/flutter_animate](https://pub.dev/packages/flutter_animate)
- [READ] `confetti` 0.8.0, "published 2 years ago"; MIT; publisher funwith.app. Defaults: `emissionFrequency` 0.02, `numberOfParticles` 10, `gravity` 0.1, `maxBlastForce` 20, `minBlastForce` 5, `particleDrag` 0.05; `blastDirectionality` explosive or directional. "Too many particles will result in performance issues." — [pub.dev/packages/confetti](https://pub.dev/packages/confetti)

**3D**
- [READ] `flutter_scene` 0.25.1, "published 9 days ago"; MIT; publisher bdero.dev. "Flutter Scene is pre-1.0 and evolving quickly"; minor releases can break. Requires "Flutter 3.47.6 (stable) or newer"; native platforms need Flutter GPU enabled per platform; Impeller is the default renderer on native platforms as of 3.47. Features: PBR materials, image-based lighting, shadows, post-processing, anti-aliasing, particles, glTF import with a build-time asset pipeline, skinned and morph animation, `SceneView` widget, raycast picking. iOS, Android, web, macOS, Windows, Linux listed as supported. — [pub.dev/packages/flutter_scene](https://pub.dev/packages/flutter_scene)

**Flutter engine facts that constrain shader and blur work on Android**
- [SNIPPET] Impeller is the default on Android API 29+; devices without a working Vulkan driver run Impeller's OpenGL ES backend; the Skia opt-out was deprecated in 3.38 (one source says "Impeller mandatory" in 2026). An older blog's "falls back to Skia" statement is outdated. — [TeachMeIDEA, "Impeller on Android by Default: What Breaks in Flutter 3.47"](https://teachmeidea.com/flutter-impeller-default-android-migration/); [ecorpit.com](https://ecorpit.com/impeller-mandatory-flutter-android-ios-2026/)
- [SNIPPET — one third-party article, verify] Chipsets said to run without Vulkan under Impeller include MediaTek and PowerVR GPUs and Exynos 9820/9825. Many Redmi phones use MediaTek, so the OpenGL ES path is a first-class target for this app. — [TeachMeIDEA](https://teachmeidea.com/flutter-impeller-default-android-migration/)
- [SNIPPET] Fragment shaders listed in `pubspec.yaml` are compiled at build time (no runtime compile stall); shader output must be premultiplied alpha or transparent areas render wrongly on Impeller. — [Medium, Flutter Shaders](https://ottomancoder.medium.com/flutter-shaders-the-effects-you-thought-needed-a-game-engine-bbb8275720d9)
- [SNIPPET] A January 2026 Flutter PR enabled a fragment-shader test on Impeller and fixed `mat2` on Vulkan, showing shader correctness on Vulkan was still being fixed in 2026. — [flutter/flutter PR 181013](https://github.com/flutter/flutter/pull/181013)

### Inferences
- **[PROPOSAL] Tool per job:**

  | Job | Tool | Why |
  |---|---|---|
  | T0/T1 micro-feedback, tile presses, number rolls, staggered list entry | Flutter's own implicit/explicit animations and springs; `flutter_animate` only as syntax sugar | zero asset weight, exact control of spring values; `flutter_animate` is unmaintained for ~2 years, so avoid depending on it for anything structural |
  | T2 hero sequence with states (anticipation → peak → settle → idle loop), streak/number text bound to real data, launch mark | **Rive** with a state machine and data binding, rendered with `Factory.rive` | one file holds all states and transitions; text and colour bound to the tracker's value and colour, so one asset serves every tracker and both languages |
  | Glow, shockwave ring, specular sweep across a tile, glass refraction accents | **custom fragment shaders** (`FragmentProgram.fromAsset`, uniforms set per frame) | matches the black, lit-from-above look; resolution independent; a few KB each |
  | Particle burst | hand-written `CustomPainter` using `Canvas.drawAtlas` or `drawRawPoints` with 60–150 particles, additive blending, in the tracker's colour | the `confetti` package is 2 years old, draws paper rectangles (wrong aesthetic) and warns about particle counts |
  | Illustrations bought from a marketplace or exported from After Effects | `lottie` (pure Dart, simplest) | only if an asset already exists in that format; do not add a second runtime (`dotlottie_flutter`) just for themes |
  | T3 rotatable medal/keepsake | `flutter_scene` with a small glTF, **or** a pre-rendered turntable/Rive fake | real PBR highlights that respond to drag are the "over the top" payoff, but the package is pre-1.0 and needs Flutter GPU; ship behind a capability check with a 2D fallback |

- **Rive renderer choice is a per-device risk, so test both.** `Factory.rive` gives feathering and identical output across platforms but draws through its own GPU path; `Factory.flutter` composes more predictably with Flutter effects (blur, shaders above it). On MediaTek/OpenGL ES devices, measure both for the hero file and pick per backend if needed.
- **Size budget estimate (labelled, not measured for Flutter):** the only runtime number found is about 1.8 MB for Rive on Android from a non-Flutter measurement. The owner accepts a heavier app, so Rive is affordable; measure the real APK delta per ABI with `flutter build apk --analyze-size`.
- **Shader cautions for this device mix:** write shaders to the common GLSL ES subset, output premultiplied alpha, avoid loops with non-constant bounds, and test on an OpenGL ES (MediaTek) device as well as Vulkan. Keep a non-shader fallback (a radial-gradient `CustomPainter`) for the shockwave and glow.
- **Licensing:** every package above is MIT or BSD-3 (verified on pub.dev), so runtime licensing is not a constraint. The Rive *editor* is a paid product for teams and its plan terms were not checked in this session.

### Gaps
- `rive.app` docs were unreachable: exact data-binding API names in the Flutter runtime (view-model instance classes and methods), audio support and official runtime size could not be confirmed. Do not quote API names for data binding without reading the docs.
- No Flutter-specific measurement of Rive's APK/IPA size impact or of Rive-versus-Lottie frame times on Xiaomi/Samsung hardware was found.
- `docs.flutter.dev` was unreachable: the fragment-shader documentation (supported GLSL subset, `ImageFilter.shader` availability per backend, backdrop-sampling limits) could not be re-read. Flutter API names in these notes come from my own knowledge and need a quick check.
- Minimum Flutter/Dart SDK constraints for `rive` 0.15.0 were not shown on the page read. *(Resolved in verification pass: Dart `>=3.8.0 <4.0.0`, Flutter `>=3.32.0`.)*
- No Flutter port of three.js was evaluated; I found no evidence in this session that one is maintained, and I am not naming a package I could not verify.
- Rive editor pricing and export-licence terms for 2026 were not checked.

---

## 4. Empty, loading, error and offline states; long operations; undo

### Takeaway
Apple and NN/g agree on the hierarchy: show something immediately, prefer placeholders that mirror the final layout for short waits, switch to a determinate indicator with an honest description for long ones, and never let an indicator sit still. For a local-first tracker most screens should never show a loader at all, so the craft goes into empty states (typography and one clear action, not cartoons) and into honest progress for sync and export.

### Cited Findings

**Loading and progress (Apple, read)**
- [READ] "The best content-loading experience finishes before people become aware of it." "Show something as soon as possible… consider showing placeholder text, graphics, or animations as content loads, replacing these elements as content becomes available." — [Apple HIG, Loading](https://developer.apple.com/design/human-interface-guidelines/loading)
- [READ] "Let people do other things in your app… while they wait for content to load." "If loading takes an unavoidably long time, give people something interesting to view while they wait." — [Apple HIG, Loading](https://developer.apple.com/design/human-interface-guidelines/loading)
- [READ] "When possible, use a determinate progress indicator." It helps people "decide whether to do something else while waiting… restart the task at a different time, or abandon the task." — [Apple HIG, Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)
- [READ] "Be as accurate as possible… Consider evening out the pace of advancement… Showing 90 percent completion in five seconds and the last 10 percent in 5 minutes can… even feel deceptive." — [Apple HIG, Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)
- [READ] "Keep progress indicators moving… People tend to associate a stationary indicator with a stalled process or a frozen app." "When possible, switch a progress bar from indeterminate to determinate." "Don't switch from the circular style to the bar style." — [Apple HIG, Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)
- [READ] "Avoid vague terms like *loading* or *authenticating* because they seldom add value." "When it's feasible, let people halt processing" (Cancel; add Pause if cancelling loses progress). Progress bars "fill from the leading side to the trailing side" (so right-to-left in Arabic). — [Apple HIG, Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)
- [READ] "Perform automatic content updates… Don't make people responsible for initiating every update." — [Apple HIG, Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)

**Skeletons and time thresholds (NN/g, snippet)**
- [SNIPPET] "Skeleton screens should be used with a wait time that's under 10 seconds" and only for full-page loads; "Progress bars are strongly recommended for any page that takes longer than 10 seconds to load." — [NN/g, Skeleton Screens 101](https://nngroup.com/articles/skeleton-screens/)
- [SNIPPET] Looped animation is suggested for 2–10 s waits and percent-done indicators for 10 s or more; over 10 s also show an estimate of when it will finish. The thresholds derive from Nielsen's three response-time limits: 0.1 s, 1.0 s, 10 s. — [NN/g, Progress Indicators](https://nngroup.com/articles/progress-indicators); [NN/g response-time topic](https://www.nngroup.com/topic/response-time/)
- [SNIPPET — secondary, unverified] One article reports a study in which skeleton users were less likely than spinner users to say content loaded quickly, i.e. the perceived-speed benefit of skeletons is disputed. — [AWS Builder Center article](https://builder.aws.com/content/3M2CqltW6KlyigfOOolCKaohj0D/stop-treating-a-spinner-as-a-default-design-loading-feedback-by-how-long-the-wait-is)

**Errors and warnings (Apple, read)**
- [READ] "Show people when a command can't be carried out and help them understand why." — [Apple HIG, Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback)
- [READ] "Warn people when they initiate a task that can cause data loss that's unexpected and irreversible. In contrast, don't warn people when data loss is the expected result of their action." — [Apple HIG, Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback)
- [READ] "Consider integrating status feedback into your interface… near the items it describes" (example: Mail showing last-updated text in the toolbar). "Alerts can lose their impact if you use them too often." — [Apple HIG, Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback)

**Empty states (snippet)**
- [SNIPPET — secondary summary of NN/g] Empty states are a good place to teach because the user is already looking where the content will go; one clear first action beats a carousel. — [UX Encyclopedia (third party)](https://ux.detroit3d.com/patterns/onboarding-empty-states.html)

**Undo and snackbars (snippet)**
- [SNIPPET] Material guidance recommends an "Undo" action in a snackbar to let users amend choices. — [material.io snackbars](https://material.io/components/snackbars)
- [SNIPPET — third-party README, not confirmed on material.io] Non-actionable snackbars auto-dismiss with a default of 5,000 ms and a guideline range of 4–10 s. — [third-party Material web component README](https://cdn.jsdelivr.net/gh/appoxy/material@3.7.7/snackbar/README.md)
- [SNIPPET] Flutter breaking change: a `SnackBar` with an action no longer auto-dismisses and stays until dismissed, to match the Material 3 spec (previously it timed out unless TalkBack was on). — [Flutter breaking-change note](https://docs.flutter.dev/release/breaking-changes/snackbar-with-action-behavior-update)
- [SNIPPET] Jetpack Compose snackbars default to `SnackbarDuration.Short`; with an indefinite duration a close affordance is recommended. — [Android Compose Snackbar](https://developer.android.com/develop/ui/compose/components/snackbar)

### Inferences
- **For a local-first tracker, loaders should be rare.** Local reads finish inside Nielsen's 0.1–1 s window, so the default is: render real content on the first frame, and for anything under ~300 ms show nothing extra (a skeleton that flashes for 100 ms is worse than none). [PROPOSAL] Delay any skeleton or spinner by 200–300 ms and, once shown, keep it for at least 300–400 ms to avoid flicker.
- **[PROPOSAL] Skeleton style on pure black:** tile-shaped placeholders that are the real bento tiles with empty content (same radius, same top-edge highlight), filled at about 6–8% white. Shimmer = one soft highlight band at about 10–14% white, 30–40% of tile width, angled ~20°, sweeping leading-to-trailing (so it mirrors in Arabic), one pass every 1.4–1.8 s with an ease-in-out curve; all tiles share one clock so the band reads as a single light passing over the grid. On a black OLED UI keep the contrast low; a bright shimmer looks cheap and smears on slow panels. Build: one `ShaderMask` (or one fragment shader) above the whole grid rather than one animation per tile.
- **[PROPOSAL] Long operations (sync, export, import, backup):**
  - under 1 s: no indicator, just the result and a T0 tick;
  - 1–10 s: inline indeterminate indicator on the control that started it, with a specific label ("Exporting 2,340 entries");
  - over 10 s: determinate ring or bar with count ("1,200 of 2,340"), a Cancel button, the operation moved into a non-blocking pill in the glass top bar so the user can keep using the app (Apple: let people do other things), and a quiet completion toast plus success haptic when done. Smooth the reported percentage (Apple: even out the pace) by animating toward the real value with a spring rather than jumping.
- **[PROPOSAL] Empty states: typography first, on-brand object second.** On a black UI with white key figures, the strongest empty state is a ghost of the real thing: the actual chart axes, timeline spine or bento tile drawn at 8–12% white with a large white sentence and one white primary button ("Create your first tracker") plus a secondary "Start from a template". Avoid full-colour mascot illustration: colour is reserved for user data, and the first colour on screen should be the user's first entry (which is itself a small first-use moment worth a T1 celebration). If illustration is wanted, use monochrome line or a subtle Rive idle loop that reacts to touch.
- **Offline is a status, not an error.** Following "integrate status near the items it describes": show a small "Saved on this phone · will sync" line in the glass top bar or settings row; no blocking banner, no red. Only raise an alert when data would be lost.
- **Errors:** inline, next to the control, in plain words with the fix; pair with the error haptic only for user-initiated actions that failed, never for background sync failures.
- **[PROPOSAL] Undo:** make destructive actions immediate and reversible instead of confirmed (Apple: don't warn when loss is the expected result). Show a glass toast above the bottom bar with the action name and a white "Undo" for 5–7 s (inside the unverified 4–10 s Material range), pause its timer while the user is touching the screen or while a screen reader is active, and let it be swiped away. Because current Flutter `SnackBar`s with an action no longer auto-dismiss (snippet), build the toast as a custom overlay with its own timer and a thin countdown line so the timing is explicit. Keep a "Recently deleted" list for 30 days as the real safety net, so the toast's short life is not the only chance. Batch repeated deletes into one toast ("3 entries deleted").

### Gaps
- `nngroup.com` was blocked, so the skeleton, progress-indicator and empty-state guidance is from search summaries; NN/g's specific advice on shimmer versus pulse animation and on empty-state content could not be read.
- The official Material 3 snackbar duration could not be confirmed on m3.material.io; the 4–10 s range comes from a third-party README.
- Gmail's undo-send window was not found in this session. (From memory, not verified here: options of 5, 10, 20 and 30 seconds.)
- Flutter's default `SnackBar` duration and the exact name of the property controlling the new persist behaviour were not confirmed (`docs.flutter.dev` blocked). *(Verification pass: search snippets name the property `SnackBar.persist`; default duration still unconfirmed.)*
- No primary source was found for "best example" empty states in named apps; none are cited.
- No research was found on illustration versus typography for empty states specifically on dark or OLED-black interfaces; the recommendation above is a design judgement.

---

## 5. Onboarding and first run for a fully customisable tool; permission priming

### Takeaway
Apple's current HIG (read in full) says onboarding should be "fast, fun, and optional", taught "through interactivity", with nonessential setup postponed behind good defaults and permissions requested when the feature is first used; Android's notification guidance says the same and suggests waiting for a user action. NN/g's studies (snippets) found up-front tutorials did not improve task success. So: build the first tracker with the user in the first minute, then teach the rest with single, contextual tips.

### Cited Findings

**Apple HIG, Onboarding (read; change log shows last revision 10 June 2024)**
- [READ] "Ideally, people can understand your app or game simply by experiencing it, but if onboarding is necessary, design a flow that's fast, fun, and optional." Onboarding happens after launch, "it isn't part of the launch experience." — [Apple HIG, Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)
- [READ] "Teach through interactivity. People tend to grasp and retain information better when they can actually perform the task they're learning about." — same page
- [READ] "Consider providing a collection of context-specific tips instead of a single onboarding flow… it lets them concentrate on a single action or task before encountering new information. When you have instructional content that refers to a specific area of the interface, display these instructions near that area." (Apple's own implementation is TipKit.) — same page
- [READ] A prerequisite flow should be "brief, enjoyable" and not "require people to memorize a lot of information… if you try to teach too much, people can feel overwhelmed". — same page
- [READ] Tutorials should be optional, not shown again once skipped, and easy to find later in help or settings. — same page
- [READ] "Postpone nonessential setup flows or customization steps. Provide reasonable default settings so most people can immediately start interacting". — same page
- [READ] "Briefly display a splash screen if necessary… just long enough for people to absorb the information at a glance". — same page
- [READ] "Prefer letting people experience your app or game before prompting them for ratings or purchases." — same page

**Apple HIG, Privacy: requesting permission (read)**
- [READ] "Request permission only when your app clearly needs access… Ideally, wait to request permission until people actually use an app feature that requires access." "Avoid requesting permission at launch unless the data or resource is required for your app to function." — [Apple HIG, Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy)
- [READ] If the app cannot function without it, the request may be integrated into onboarding, which "gives you the opportunity to show people why your app or game needs their permission and the benefits of granting it." — [Apple HIG, Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)
- [READ] Pre-alert (priming) screens: "Include only one button and make it clear that it opens the system alert… Use a term like 'Continue' or 'Next'". Do not title it "Allow"; do not add Cancel or Close ("don't provide a way for people to leave the screen… without viewing the system alert"). — [Apple HIG, Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy)
- [READ] Purpose strings: "a brief, complete sentence that's straightforward, specific… sentence case, avoid passive voice". Good example: "The app records during the night to detect snoring sounds." Bad: "Microphone access is needed for a better experience." Health data is listed among things requiring permission. — same page

**Android, notification permission (read)**
- [READ] On Android 13+ "notifications are off by default" for new installs; an app targeting 13+ "has complete control over when the permission dialog is displayed." — [Android, Notification runtime permission](https://developer.android.com/develop/ui/views/notifications/notification-permission)
- [READ] "Before you ask users to grant any permissions, let them familiarize themselves with your app." Good moments are user actions such as tapping "an alert bell button". "Alternatively… you might wait until the third or fourth time the user launches your app." — same page
- [READ] A rationale screen is only needed when `shouldShowRequestPermissionRationale()` returns true. If the user swipes the dialog away the state does not change. — same page
- [READ] "Users can see the number of daily notifications that your app sends, and they can revoke the permission at any time." Check `areNotificationsEnabled()` before sending. — same page

**NN/g on tutorials and coach marks (snippets)**
- [SNIPPET] In NN/g's mobile tutorial study, the group that read tutorials had 91% average task success against 94% for the group that skipped them, and rated tasks as harder. — [NN/g, Mobile Tutorials: Wasted Effort or Efficiency Boost?](https://www.nngroup.com/articles/mobile-tutorials/)
- [SNIPPET — secondary summary] Deck-of-cards first-launch tours were tested with 70 iOS users across four apps; task success was essentially the same whether read or skipped. — [uxpickle.com summarising NN/g](https://uxpickle.com/do-onboarding-tours-and-coach-marks-work/)
- [SNIPPET] "Showing multiple coach marks or tips in a row not only creates problems with users' short-term memory, but can also make your app appear overly complicated and daunting to new users." Preferred: contextual "pull" help that appears when behaviour signals a need. — [NN/g, Instructional Overlays and Coach Marks](https://www.nngroup.com/articles/mobile-instructional-overlay/); [NN/g, Onboarding Tutorials vs. Contextual Help](https://www.nngroup.com/articles/onboarding-tutorials/)

### Inferences
- **[PROPOSAL] First-run flow for this app (target: first real entry logged in under 60 s):**
  1. Launch mark resolves into the app (section 6); no carousel.
  2. One screen, one question in large white type: "What do you want to keep track of?" with 6–8 template tiles (habit, timer, mood, counter, expense, reading…) rendered as real, live bento tiles plus "Start blank". Language choice (Arabic/English) follows the system locale and is switchable here.
  3. Tapping a template opens it pre-filled; the user changes the name and colour (the first colour to appear in the app) and logs the first entry immediately. That first entry gets a T1 celebration and the tile drops into the otherwise empty dashboard.
  4. Stop. Everything else (timeline, analytics, notes, tasks, branching) is disclosed later through its own empty state and through single tips.
- **Templates are the progressive-disclosure device for a customisable tool.** They satisfy "provide reasonable default settings" while every field stays editable; the advanced editor (units, goals, schedules, formulas) sits behind "More options" inside the tracker sheet.
- **[PROPOSAL] Tips system (a TipKit equivalent in Flutter):** one tip at a time, anchored next to the element, shown only when its trigger rule is met (for example: after the third entry, show "Pinch to zoom the timeline"; after first long-press, never show the long-press tip). Rules: maximum one tip per session, never two in sequence, each has a dismiss and is recorded so it never returns; all tips are listed under Settings → Tips. Visual: small glass capsule with a caret, enters with a 250–300 ms spring, target element gets a brief white rim pulse. Mirror caret and alignment for Arabic.
- **Interactive beats descriptive for gestures.** For the zoomable branching timeline, a 10-second "try it" state seeded with demo data that the user actually pinches and drags (and can dismiss) follows "teach through interactivity" better than a coach-mark overlay.
- **[PROPOSAL] Permission timing:**

  | Permission | Ask when | Priming |
  |---|---|---|
  | Notifications (`POST_NOTIFICATIONS`, iOS notifications) | the moment the user turns on a reminder or starts a timer that needs a completion alert | the toggle itself is the context; a pre-alert sheet is only needed after a prior denial, with a single "Continue" button |
  | Usage access (Android special access for screen-time style trackers) | only when the user adds a tracker type that needs it | this is a system Settings screen, not a dialog, so a one-screen explanation with a looping illustration of the exact toggle to flip, then deep-link to Settings and detect the return |
  | Health data (Health Connect / HealthKit) | when the user adds a tracker sourced from health data | name the exact data types and that the data stays on device; request only those types |
  | Exact alarms / battery optimisation exemption (relevant on Xiaomi and Samsung for reliable timers) | when the first timer or reminder is created, and only if the device is known to kill background work | plain explanation of the symptom ("reminders may arrive late") rather than a technical request |

- On denial: degrade gracefully (in-app banner inside the tracker: "Reminders are off") with a path to Settings; never re-prompt on every launch.
- Do not ask for ratings, account sign-up or purchase during first run (Apple: let people experience the app first).

### Gaps
- NN/g pages were blocked; the 91%/94% and "70 users, four apps" figures are from search summaries.
- Health Connect's current permission-rationale requirements and the current usage-access (`PACKAGE_USAGE_STATS`) flow and Play policy were not retrieved in this session; the table rows for those are from my own knowledge and need verification.
- Xiaomi (HyperOS/MIUI) and Samsung (One UI) background-restriction and autostart behaviour in 2026 was not researched here; it affects timer and reminder reliability and deserves its own check.
- No data found on template-first onboarding conversion for tracker apps specifically.
- I did not verify which Flutter package, if any, provides a maintained TipKit-style rules engine; none is named.

---

## 6. Signature moments: launch, ambient motion, time-of-day touches, personalisation

### Takeaway
Both platforms tell you to keep launch short: Apple says the launch screen "isn't a branding opportunity" and should be nearly identical to the first screen; Android recommends a splash icon animation of no more than 1,000 ms that can be skipped. The signature therefore has to live in the hand-off from launch into the first screen and in a small set of consistent physical behaviours (light, glass, springs, a haptic vocabulary), not in a long intro.

### Cited Findings
- [READ] "Launch instantly. People want to start interacting… sometimes they don't want to wait more than a couple of seconds." — [Apple HIG, Launching](https://developer.apple.com/design/human-interface-guidelines/launching)
- [READ] "Downplay the launch experience. A launch screen isn't part of an onboarding experience or a splash screen, and it isn't an opportunity for artistic expression." "Design a launch screen that's nearly identical to the first screen… If your app or game displays a solid color before transitioning to the first screen, create a launch screen that displays only that solid color." "Avoid including text on your launch screen" (it will not be localised). "The launch screen isn't a branding opportunity." — [Apple HIG, Launching](https://developer.apple.com/design/human-interface-guidelines/launching)
- [READ] "If you need a splash screen, consider displaying it at the beginning of your onboarding flow. A splash screen is a beautiful graphic that succinctly communicates branding". — [Apple HIG, Launching](https://developer.apple.com/design/human-interface-guidelines/launching)
- [READ] "Restore the previous state when your app restarts so people can continue where they left off… scroll the view to people's most recent position". — [Apple HIG, Launching](https://developer.apple.com/design/human-interface-guidelines/launching)
- [READ] Android 12+ system splash: shown on cold and warm start, "never shows during a hot start". Animated icon must be an AnimatedVectorDrawable; "we recommend not exceeding 1,000 ms on phones. You can use a delayed start, but this can't be longer than 166 ms. If the app startup time is longer than 1,000 ms, consider a looping animation." Window background must be "a single opaque color". — [Android, Splash screens](https://developer.android.com/develop/ui/views/launch/splash-screen)
- [READ] "Adding an animated icon to your splash screen… provides a more premium experience. User research shows that perceived startup time is less when viewing an animation." — [Android, Splash screens](https://developer.android.com/develop/ui/views/launch/splash-screen)
- [READ] "make sure the motion can be comfortably skipped"; the splash must only be dismissed "when the app is stable from a visual standpoint, so no additional spinners are needed. Introducing an incomplete interface can be jarring". — [Android, Splash screens](https://developer.android.com/develop/ui/views/launch/splash-screen)
- [READ] Icon sizes: with icon background 240×240 dp inside a 160 dp circle; without background 288×288 dp inside a 192 dp circle; animated icon area 432 dp with the inner 288 dp visible. The exit can be customised via `setOnExitAnimationListener` (sample uses a 200 ms slide); `setKeepOnScreenCondition` holds the splash until data is ready; the design guidelines "recommend against using a branding image". Library: `androidx.core:core-splashscreen:1.2.0`. — [Android, Splash screens](https://developer.android.com/develop/ui/views/launch/splash-screen)
- [READ] Apple on sound/haptic identity: feedback should be designed with the motion as one thing ("Harmony"), and overuse "will diminish the value of what's really important." — [WWDC19 810](https://developer.apple.com/videos/play/wwdc2019/810/)
- [READ] Duolingo's recurring cast of characters was introduced so that "you encountered the same people through the entire experience", an example of signature through consistency of a recurring element rather than through one big moment. — [Apple Developer, Behind the Design: Duolingo](https://developer.apple.com/news/?id=jhkvppla)

### Inferences
- **[PROPOSAL] Launch choreography that obeys both platforms:**
  - Native splash: pure black window, white mark, optional mark animation ≤ 600–800 ms (well inside Android's 1,000 ms), no text.
  - Hand-off (the signature): Flutter's first frame draws the same mark at the same position and size, so there is no flash; then the mark's light "opens" into the dashboard in 500–700 ms total: the mark scales and dissolves upward into the glass top bar while bento tiles rise into place with a 30–40 ms stagger in reading order (right-to-left in Arabic), each on a soft spring (stiffness ≈ 220, damping ≈ 24) with 12–16 px travel and their top-edge highlights "switching on" last, as if a light came on above the grid. Fire one very soft haptic tick when the last tile lands, on cold start only.
  - Warm and hot starts skip all of it (Android never shows the splash on hot start) and restore the exact scroll position and open sheet (Apple: restore state). The long version plays only on the very first launch, as the opening of onboarding, where Apple explicitly allows a splash.
- **[PROPOSAL] Ambient idle motion (the app "breathes" without moving layout):**
  - a running timer's tile carries a slow specular sweep or soft pulsing glow in its data colour (period 2.4–3 s, amplitude small: about ±4% brightness);
  - progress rings shimmer once when they come on screen, then rest;
  - the top-edge light on tiles shifts a few degrees with device tilt (gyroscope parallax, clamp to about ±6°, low-pass filtered), which sells the "lit from above" material and the glass refraction;
  - all ambient loops stop after ~10 s of no interaction, when the app is backgrounded, under battery saver and when `MediaQuery.of(context).disableAnimations` (or `reduceMotion`) is set. Target is zero rebuilds outside the animated layer (wrap in `RepaintBoundary`, drive shaders with a single ticker).
- **[PROPOSAL] Time-of-day and calendar touches, kept to light and words, never colour (colour belongs to the user's data):** the virtual light source above the tiles moves slightly across the day (cooler and higher at noon, warmer and lower in the evening, expressed only as highlight angle and warmth of the white, within a few percent); the dashboard greeting line changes with time of day and uses the user's name if given; the first open of a day plays a 400 ms "day roll-over" where today's column on the timeline slides in. Use the user's locale calendar and week start (Saturday or Sunday start is common in Arabic-speaking regions), and offer Hijri dates as a display option.
- **Personalisation that earns celebration its meaning:** every celebration takes its colour, icon and wording from the tracker that triggered it, so no two milestones look the same and nothing looks like stock confetti. A "Milestones" shelf stores earned keepsakes (T3) with their dates; this is memory-keeping, not a points economy.
- **What makes it "unmistakably itself" is a short list applied everywhere:** (1) one light model: black field, light from above, white as the brightest thing on screen; (2) one glass behaviour for bars and sheets; (3) one spring family (a tight spring for controls, a soft one for layout, a bouncy one reserved for celebrations only); (4) a five-item haptic vocabulary (tick, confirm, threshold-crossed, timer start/stop, milestone) used with the same meaning everywhere, as Apple and Android both require; (5) at most one or two short sounds. Consistency of these few things is what users will recognise; adding more kinds of effect dilutes it.
- **Guardrails that keep "over the top" tasteful:** a budget of at most one T2 per session unless the user triggers more by acting; T1 never interrupts input; every animation is interruptible and gesture-driven where possible; a single Settings group ("Motion and feedback") with switches for celebrations, haptics, sound and ambient motion, plus honouring system reduced-motion.

### Gaps
- I found no primary source (Apple, Google, or a named product's design team) on ambient idle motion or time-of-day theming; this whole area is design judgement.
- No WWDC design session beyond WWDC19 810 was read; the HIG pages link to WWDC 2025/2026 sessions (for example the Loading page links WWDC25 session 325, the Privacy page links WWDC26 session 379) whose content I did not open.
- How Flutter's first frame can be matched pixel-for-pixel to the native Android 12 splash icon position on Xiaomi and Samsung skins was not verified; OEM launch animations sometimes differ.
- Battery cost of continuous shader-driven ambient motion on OLED mid-range phones was not measured or sourced.
- Whether sensors-based tilt parallax is acceptable under reduced-motion expectations on Android is not documented in the sources read.

---

## Verification pass

Done 28 December 2026 by a second reader, who tried to refute the 18 claims an engineer would build on most directly. Each claim was re-checked from scratch, not taken from the labels above.

**Status words**

- **confirmed on page** = the source page was downloaded in this pass and the value is in its text.
- **confirmed by snippet** = only a search-result summary supports it; the page itself could not be opened.
- **corrected** = the notes were wrong or imprecise and the text above has been changed.
- **unverified** = could not be checked either way.

**Hosts in this pass:** `developer.android.com` and `pub.dev` (pages and the `pub.dev/api/packages/<name>` JSON) opened. `docs.flutter.dev`, `api.flutter.dev` and `www.nngroup.com` were refused by the network, so every Flutter-docs and NN/g item below is snippet-level at best.

| # | Claim | Status | Source |
|---|---|---|---|
| 1 | Android composition primitives `PRIMITIVE_CLICK`, `TICK`, `LOW_TICK`, `SLOW_RISE`, `QUICK_RISE`, `QUICK_FALL`, `SPIN`, `THUD`; a 5–10 ms gap is undetectable, use about 50 ms or more; spin gaps of 10–50 ms; no gap over 100 ms | confirmed on page | https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects |
| 2 | `VibrationEffect.Composition` has no automatic fallback (check `areAllPrimitivesSupported`); amplitudes round up to 100% without amplitude control (`hasAmplitudeControl`); from "Android 16 (26Q4)" `VibrationEffect.Builder` is recommended and has framework fallback; `BasicEnvelopeBuilder` and `WaveformEnvelopeBuilder` start at Android 16 (API level 36); waveform envelopes have no fallback | confirmed on page | https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects |
| 3 | A key-click signal should last 10–20 ms; the actuator can ring another 20–50 ms; avoid `VibrationEffect.createOneShot` and `Vibrator.vibrate(long)`; "choose no haptics" over buzzy | confirmed on page | https://developer.android.com/develop/ui/views/haptics/haptics-principles |
| 4 | Android splash: icon animation at most 1,000 ms; delayed start at most 166 ms; `AnimatedVectorDrawable`; never shown on hot start; single opaque window colour; icon 240×240 dp in a 160 dp circle with background, 288×288 dp in a 192 dp circle without; animated icon area 432 dp with inner 288 dp visible; `setKeepOnScreenCondition`, `setOnExitAnimationListener` | confirmed on page | https://developer.android.com/develop/ui/views/launch/splash-screen |
| 5 | `androidx.core:core-splashscreen:1.2.0` is the current library version | confirmed on page (the splash page uses 1.2.0, and no higher version appears on the AndroidX Core release page) | https://developer.android.com/jetpack/androidx/releases/core |
| 6 | Android 13+: notifications off by default for new installs; apps targeting 13+ control when the dialog shows; rationale screen only when `shouldShowRequestPermissionRationale()` is true; "third or fourth" launch as an alternative; check `areNotificationsEnabled()` | confirmed on page | https://developer.android.com/develop/ui/views/notifications/notification-permission |
| 7 | Compose snackbars default to `SnackbarDuration.Short` | confirmed on page. The second half of that bullet ("with an indefinite duration a close affordance is recommended") is **not** on the page: it only says `SnackbarDuration.Indefinite` keeps the snackbar until the user or program dismisses it. Treat the close-affordance part as unverified. | https://developer.android.com/develop/ui/compose/components/snackbar |
| 8 | `rive` 0.15.0 (published 24 Dec 2026, MIT) depends on `rive_native` 0.2.0; renderer chosen with `Factory.rive` or `Factory.flutter`; Impeller note with `--no-enable-impeller` | confirmed on page, with one caveat: the README spells the second option "Factoy.flutter" (a typo on the page), so `Factory.flutter` could not be confirmed letter-for-letter; check it in the API docs or IDE. New fact from the package metadata: `rive` 0.15.0 and `rive_native` 0.2.0 need Dart `>=3.8.0 <4.0.0` and Flutter `>=3.32.0`. | https://pub.dev/packages/rive and https://pub.dev/api/packages/rive |
| 9 | `lottie` 3.8.2 (2 Nov 2026, MIT, `decodeZip`, `decodeGZip`, `renderCache`, `FrameRate.max`); `dotlottie_flutter` 0.4.0 (23 Dec 2026, MIT, state machines, themes, jitpack on Android, `useOpenGL` limit, dotlottie-rs via FFI on Windows/Linux) | confirmed on page. Extra constraint from metadata: `lottie` 3.8.2 needs Flutter `>=3.47.0`; `dotlottie_flutter` 0.4.0 needs Flutter `>=3.44.0`. | https://pub.dev/packages/lottie and https://pub.dev/packages/dotlottie_flutter |
| 10 | `flutter_animate` 4.5.2 (BSD-3-Clause, last release 25 Nov 2024, `ShaderEffect`); `confetti` 0.8.0 (MIT, last release 28 Sep 2024) defaults: `emissionFrequency` 0.02, `numberOfParticles` 10, `gravity` 0.1, `maxBlastForce` 20, `minBlastForce` 5, `particleDrag` 0.05 | confirmed on page | https://pub.dev/packages/flutter_animate and https://pub.dev/packages/confetti |
| 11 | `flutter_scene` 0.25.1 (19 Dec 2026, MIT) is pre-1.0, needs "Flutter 3.47.6 (stable) or newer", needs Flutter GPU switched on per native platform, and says Impeller is the default renderer on every native platform as of 3.47 | confirmed on page (package metadata also says Flutter `>=3.47.6`) | https://pub.dev/packages/flutter_scene |
| 12 | Impeller is the default on Android API 29+; devices without working Vulkan use Impeller's OpenGL ES backend; the Skia opt-out was deprecated in Flutter 3.38 | confirmed by snippet, third-party blogs only; no official Flutter page surfaced. The blogs disagree about devices below API 29 (some say Skia, some say OpenGL). If the app's minimum SDK is below 29, this needs a read of the official Impeller page. | https://ecorpit.com/impeller-mandatory-flutter-android-ios-2026/ and https://devnewsletter.com/p/state-of-flutter-2026/ |
| 13 | Flutter: a `SnackBar` with an action no longer auto-dismisses | confirmed by snippet. The property is `SnackBar.persist` (`null` default = stays when an action is present; `false` restores the timeout), added by flutter/flutter PR 173084. The release is disputed in snippets: two blogs say Flutter 3.38, three project issue trackers say it reached them with 3.47. Unverified which. | https://docs.flutter.dev/release/breaking-changes/snackbar-with-action-behavior-update and https://github.com/flutter/flutter/pull/173084 |
| 14 | Material snackbars auto-dismiss after 4–10 s | confirmed by snippet. The search summary attributes "a minimum of four seconds, and a maximum of ten seconds" to material.io itself, so this is slightly stronger than the "third-party README only" label above. The 5,000 ms default is an implementation default of one web component, not the guideline. | https://material.io/components/snackbars |
| 15 | NN/g: skeleton screens for waits under 10 s and for full-page loads only; progress bars for anything over 10 s | confirmed by snippet | https://nngroup.com/articles/skeleton-screens/ |
| 16 | Flutter springs: `SpringSimulation` with `SpringDescription(mass:, stiffness:, damping:)` run through `AnimationController.animateWith(...)`; and the damping character stated for each proposed spring | API names confirmed by snippet. Damping wording **corrected**: stiffness 400 / damping 28 / mass 1 has a damping ratio of 0.70 (critical damping is 2·√(stiffness·mass) = 40), so it is under-damped, not "near-critical". The other two were described correctly: 180 / 12 gives ratio 0.45 (clear overshoot); 220 / 24 gives 0.81 (soft, about 1% overshoot). Caveat found while checking: Flutter published a breaking change, "Underdamped spring formula changed", fixing an incorrect under-damped formula, so under-damped values tuned on an older SDK may bounce differently; tune on the SDK version that ships. | https://api.flutter.dev/flutter/physics/SpringDescription-class.html and https://docs.flutter.dev/release/breaking-changes/spring-description-underdamped |
| 17 | Flutter's `HapticFeedback` exposes `lightImpact`, `mediumImpact`, `heavyImpact`, `selectionClick` and no composition primitives | confirmed by snippet for the four names. Snippets also show newer notification-style methods (`successNotification`, `warningNotification`, `errorNotification`, from flutter/flutter change 177721); which Flutter release first ships them is unverified. "No primitives" was not contradicted but could not be read on the class page. | https://api.flutter.dev/flutter/services/HapticFeedback-class.html |
| 18 | Reduced motion is read from `MediaQuery.disableAnimations` | **corrected** in two places. The flag is `MediaQueryData.disableAnimations`, read as `MediaQuery.of(context).disableAnimations`. Snippets of the API page say it maps to Android's "Remove animations" setting, and a separate `MediaQueryData.reduceMotion` maps to iOS "Reduce Motion"; an older forum report says `disableAnimations` stayed false on iOS with Reduce Motion on. Check both flags. The static shortcut `MediaQuery.disableAnimationsOf` was seen only in third-party text and is unverified. | https://api.flutter.dev/flutter/widgets/MediaQueryData/disableAnimations.html and https://api.flutter.dev/flutter/widgets/MediaQueryData/reduceMotion.html |

**Totals:** 18 checked; 11 confirmed on page (rows 1–11), 5 confirmed by snippet (rows 12–15, 17), 2 corrected (rows 16, 18).

**Still unverified after this pass**

- `Factory.flutter` exact spelling (the pub.dev README has a typo at that spot).
- Whether Android's Compose snackbar page recommends a close affordance for indefinite snackbars (not on the page).
- Which Flutter release introduced the `SnackBar` persist behaviour (3.38 or 3.47), and Flutter's default `SnackBar` duration.
- Impeller behaviour on Android below API 29, and the 3.38 opt-out deprecation, from an official Flutter page.
- NN/g and Material numbers (10 s skeleton limit, 4–10 s snackbar range) on the pages themselves.
- Which Flutter release first ships `HapticFeedback.successNotification` and its siblings, and whether `MediaQuery.disableAnimationsOf` exists.
- Not re-checked in this pass (out of the 18): all Apple HIG and WWDC quotations, the Duolingo and streak-research figures, the NN/g tutorial study numbers, the Things "500 ms" figure, and the Rive size and frame-rate numbers.
