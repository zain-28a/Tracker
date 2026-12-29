# Disciline: build specification, stage 1

> **Resuming after an interruption (29 December 2026).** Several engineers were cut off in the
> middle of their jobs. If files already exist on the paths you own (committed or not, sources or
> tests), they are your predecessor's work on this same job: run `git status`, read them, keep
> what is good, check it against this spec and finish it. Do not start over and do not delete it
> unread. Commit rules: end messages with the trailer lines given below in the build spec.

Written 28 December 2026 from `docs/decisions.md` (the owner's decisions, in Arabic, numbered) and
`reports/بحث تفاعل وحركة واجهة التطبيق.md` (the interaction research, with an implementation
specification in its last third). Where this file and those disagree, `docs/decisions.md` wins,
then this file, then the report.

## What is being built

Disciline is a personal tracker: the user defines their own trackers (nothing is predefined),
logs entries, runs timers, and sees how consistent they are. Flutter 3.47, one codebase for
Android, iOS and web (web is the laptop version and must keep building). Local-first: all data
lives on the device; cloud sync is a later stage and must be possible without changing the model.

Stage 1 scope: app shell, Today screen, trackers (create, edit, archive, reorder, delete with
undo), logging entries (including a live timer), a basic analytics screen, settings (language,
day start hour, feedback, glass quality, motion), export and import (JSON and CSV).

Not in stage 1: tasks, notes, appointments, the full branching timeline, accounts and sync,
watch and usage-stats import, celebrations beyond a simple milestone cue, bento edit mode.
The Today screen still shows a simple day strip (see below). Do not build screens for anything
out of scope and do not leave dead buttons: a tab that has no screen yet is not shown.

## Product rules (all decided)

- **Logical day**: a day runs from 05:00 to 05:00 local time (setting, default 5). An entry at
  02:00 belongs to the previous day. All "today", streak and adherence maths use logical days.
- **Tracker** = name, icon, colour, category (optional, user-defined), an ordered list of fields,
  entries-per-day mode (once or many), optional goal, optional schedule, "show on timeline" flag,
  archived flag, sort order.
- **Field types**: time range (start and end, duration derived), time of day, duration, number
  (with unit text), yes/no, rating (user-defined max, 3 to 10), single select, multi select, text.
  One field is the tracker's *primary* field: the one the goal and the tiles read.
- **Goal types** on the primary field's daily total: at least X, at most X (inverse), between
  X and Y, or none. Yes/no trackers have the implicit goal "done".
- **Schedule**: every day, chosen weekdays, N times per week, every N days. No schedule means
  every day when there is a goal.
- **The week starts on Sunday** (owner decision 49) everywhere: weekly schedules, week periods,
  heatmaps, pickers. Use `kWeekStart` from `lib/core/time/logical_day.dart`, never a literal.
- **Daily score of one tracker** (0 to 1):
  - at least X: `min(1, total / X)`
  - at most X: `1` if `total <= X`, else `X / total` (owner-approved formula)
  - between X and Y: `1` inside; below `total / X`; above `Y / total`
  - yes/no: 1 or 0. Partial is expressed through quantity, there is no "partial" flag.
  - a day explicitly marked **skipped** is excluded from every average and does not break a streak.
  - trackers with no goal never enter adherence.
- **Overall adherence** of a day = plain mean of the scores of trackers scheduled that day
  (equal weights). Of a period = mean of its days that have at least one scheduled tracker.
- **Streak**: consecutive scheduled days with score 1 (skipped days are bridged, not counted).
  Also expose the 30-day rate ("26 of the last 30 days"); the UI leads with the rate, not the
  streak, and never shows a negative moment when a streak ends.
- **History is immutable to configuration changes**: every entry stores a snapshot of what it
  needs to be scored later (goal type and values, unit, primary field id) at the time of logging.
  Changing a goal from 8 to 10 does not rescore old days.
- **Timer**: a running timer is a stored start timestamp, not a counting process. Any duration or
  time-range field can be filled by a timer (start, pause, resume, finish) or by hand. One timer
  may run at a time in stage 1. It survives app restarts.
- **Data management**: create, edit, duplicate, archive, restore, reorder, delete. Deletes are
  soft (a `deletedAt` stamp) with an undo toast of about 6 seconds and a "recently deleted" list
  kept 30 days. No arbitrary limits on counts.
- **Sync readiness**: every record has a UUID id, `createdAt`, `updatedAt`, `deletedAt`.
- **Export**: full JSON (round-trips through import) and CSV of entries.

## Languages and direction

- Arabic (Modern Standard, correct grammar, no dialect) and English (grammatical). Both from day
  one, switchable in settings, default follows the device. All strings in ARB files; no string
  literals in widgets. Arabic copy follows simple, direct فصحى: short verbs on buttons, no
  exclamation marks, no hype words.
- **Geometry always runs left to right in both languages** (owner decision 41): the app bar
  (wordmark left, avatar right), the bottom bar order, charts, the day strip, progress bars,
  timelines. Only running Arabic text and the rows that are essentially text (list rows, form
  rows) follow the reading direction. Implement this as: the app's `Directionality` follows the
  locale, and the geometric widgets wrap themselves in `Directionality(textDirection: ltr)`.
- Digits are Western (0-9) in both languages. Figures use tabular numerals.

## Visual design (approved mock: `prototypes/direction-night.html`, open it and read its CSS)

- Pure black screen `#000000`. Depth comes from light, never from grey fills.
- Text white `#FFFFFF`, muted `#9A9AA2`, hairlines `#1C1C1F`. Colour is used only for the user's
  data (each tracker's own colour). White is for key figures and primary buttons.
- **Tiles** (bento layout, radius 26, padding 14, gap 12): a slab lit from above. Face gradient
  `#131315` to `#09090A` to `#040405`, a 1 px top rim of white at about 17%, faint side rims, an
  inner dark shade at the bottom. The hero tile is one step brighter. Wells (progress tracks,
  segmented control track, text fields) are cut in: pure black with an inner top shadow and a
  faint light lip below. Inner radius = outer radius minus padding.
- **Fonts** (bundled in `assets/fonts`, variable): `Vazirmatn` for Arabic and UI text, `Figtree`
  for figures and Latin UI, `Sora` weight 800 for the wordmark only. Wordmark "Disciline",
  27 logical px, stretched vertically about 12% (`Transform.scale(scaleY: 1.12)`).
- **Top bar**: liquid glass hanging from above the screen like Waffr's header. It has no top
  edge (it bleeds past the top); only its bottom edge and bottom corners (radius about 30) are
  optical. Content: wordmark at the left, avatar button at the right. Height 60 plus status bar.
- **Bottom bar**: one whole liquid glass capsule with all its edges, floating about 16 px above
  the bottom, flat along its bottom edge. Its top edge wraps round the centre add button: a
  round cradle concentric with the button and an even gap (about 6 px) away from it, exactly as
  in the owner's sketch `design/bottom-bar-sketch.jpg`. About two thirds of the button sits
  inside the bar's height and a third rises above the bar. The glass rim and refraction follow
  the cradle. The add button is a clean white disc, 62 px, with a plain plus of two short bars,
  with a restrained white glow (the owner found a strong glow too much): a faint light on the
  glass close to it and a slightly brighter rim on the cradle. Two tabs on each side. Stage 1 tabs, left to right: Today, Trackers, (add), Analytics,
  Settings. The exact shape maths is in `prototypes/liquid-glass.js`, function `buildBumpMaps`
  with `{ rise: 26, r: 37, cy: 38, smooth: 7, dip: true }` on a bar 66 px tall.
- **Liquid glass** must be real refraction (decision 37): displacement from the shape's signed
  distance field and a bezel height profile with Snell refraction, a slight chromatic split, a rim
  light that follows the shape, almost no blur. Read
  `/root/.claude/plugins/synced/2d6afa1a-2a90-47dc-98cc-1727a5bd7039_5106f2fc-0d43-414a-8496-97b565ece4f1/liquid-glass/skills/liquid-glass/references/flutter.md`
  and `optics.md` beside it, and Waffr's implementation in
  `/home/user/zain-28a/waffr/lib/widgets/glass/` (a working Flutter liquid glass with a `bleed`
  option, read-only reference). Glass is only for floating chrome: top bar, bottom bar, sheets,
  toasts. Never on tiles, never glass on glass.
- **Glass quality tiers** behind one widget, with a user setting "Glass: refractive / frosted /
  solid": refractive (shader), frosted (blur plus painted rim and sheen), solid (opaque dark
  surface with the same painted rim). Default is **refractive** wherever the shader filter is
  supported (owner's choice; the research recommends frosted by default, the owner accepted the
  cost). Fall back automatically when unsupported, when the platform reports reduced
  transparency or high contrast, or when the runtime governor sees sustained missed frames.
  While nothing is scrolled under a bar, disable its backdrop filter (pure black shows the same).
- **Line chart** in Waffr's manner (read `/home/user/zain-28a/waffr/lib/screens/offline/report/report_chart.dart`):
  a smooth white line, a soft white area fill fading to nothing, the last point marked, drawn in
  from the left once per visit, scrubbable with a hairline and a value bubble.
- **Rolling numbers** as in Waffr (`/home/user/zain-28a/waffr/lib/widgets/motion/motion.dart`,
  `RollingMoney`): digits roll per place, about 650 ms, no overshoot, tabular figures.
- **Day strip** on Today: a thin left-to-right line for the logical day (05:00 to 05:00), a white
  "now" bead, coloured bars for logged time ranges and timer sessions of trackers that have
  "show on timeline" on. Tapping it does nothing in stage 1.

## Interaction, motion and feedback

Follow the report's specification section (tables 1, 2, 3 and 5). Build these as shared
infrastructure before any screen:

- `AppSprings` and `AppDurations` exactly as the report's table 1, via
  `SpringDescription.withDurationAndBounce`. Everything interruptible: retarget with
  `animateWith(SpringSimulation(spring, value, target, velocity))`, never restart from 0.
- `MotionPolicy` with three levels (full, reduced, minimal) from the report's section 5; every
  animated widget asks it. Loops stop under reduced.
- `Pressable`: reacts on raw pointer down (not `onTap` arena resolution), scale 0.97 with
  `spring.press`, release with `spring.release`, cancel when the finger leaves, plays a feedback
  token. Every tappable thing in the app goes through it.
- `Feedback.play(token)` with the report's table 2 vocabulary: a Dart service over a Kotlin
  method channel with capability tiers A, B, C, and the built-in `HapticFeedback` as the path on
  iOS and web. Settings: haptics off / light / full; sounds off by default (no sound assets in
  stage 1: the hook exists, nothing plays).
- Sheets: one sheet at a time, detents, spring driven, drag to dismiss with momentum.
- Undo instead of confirmation dialogs wherever an action is reversible.
- Arabic text is never animated letter by letter, never given letter spacing, and font size is
  never animated.

## Architecture

- `lib/core/` theme tokens, motion, feedback, l10n helpers, logical-day clock (injectable).
- `lib/domain/` pure Dart: models, value types, scoring, schedule, streaks, export formats.
  No Flutter imports. This layer carries the unit tests that matter most.
- `lib/data/` repositories behind interfaces; the implementation is `sembast` (IO on devices,
  `sembast_web` on web). Stores: trackers, entries, categories, timer state, settings.
- `lib/ui/` shared widgets: `glass/`, `depth/` (tiles, wells), `charts/`, `controls/`, `sheets/`.
- `lib/features/` one folder per screen: `shell/`, `today/`, `trackers/`, `entry/`, `analytics/`,
  `settings/`.
- State: `ChangeNotifier` and `ValueNotifier` with constructor injection, provided through a
  single small `InheritedWidget` scope. No state-management package.
- Every folder has a short `README.md` listing its files. Public classes have doc comments.
- No fake or seeded data in the app. Empty states are designed: a short line and one action.
- Tests: unit tests for all of `lib/domain`, repository tests against an in-memory sembast
  database, widget tests for the main flows in both locales. `flutter analyze` must be clean.

## Commit rules

- Small commits with English imperative subjects. End every commit message with these two lines:
  `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>` and
  `Claude-Session: https://claude.ai/code/session_01B1KmCnYFK2kjT4jbPrJZzG`.
- Work on branch `claude/clever-noether-z8rryq`. Do not push; the coordinator pushes.
- Flutter is at `/opt/flutter/bin` (add it to `PATH`). `pub.dev` is reachable. Chromium and
  Playwright are preinstalled for screenshots of the web build (`flutter build web`, then serve
  `build/web` with `python3 -m http.server` and use `require('playwright')`).
