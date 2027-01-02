# Contracts: the public Dart APIs

What exists, where it lives and how to use it. Each step that adds shared code appends its own
section here. Import paths are relative to `lib/` (package name `disciline`).

## 1. Core infrastructure

### Services and scope: `app/`

```dart
// app/app_scope.dart
class AppServices {
  const AppServices({required Clock clock, required FeedbackService feedback,
      required SettingsController settings, required ValueListenable<GlassQuality> glassQuality,
      required Repositories repositories});
  final Clock clock; final FeedbackService feedback;
  final SettingsController settings; final Repositories repositories;
  final ValueListenable<GlassQuality> glassQuality;   // the tier being drawn, see section 3
  LogicalDay get logicalDay;   // rule for the current day start hour
  LogicalDate get today;       // logical date of clock.now()
}
class AppScope extends StatelessWidget {
  const AppScope({required AppServices services, required Widget child});
  static AppServices of(BuildContext context);          // never causes a rebuild
  static AppSettings settingsOf(BuildContext context);  // rebuilds the caller on change
}
// app/app.dart
class DiscilineApp extends StatelessWidget {
  const DiscilineApp({required AppServices services, Widget? home}); // home defaults to AppShell
}
// app/bootstrap.dart
Future<AppServices> bootstrap();   // the one place implementations are chosen
// app/app_scroll_behavior.dart
class AppScrollBehavior extends MaterialScrollBehavior;  // bouncing, no glow; already applied
```

- Get a service in a widget: `AppScope.of(context).clock`, `.feedback`, `.repositories`,
  `.settings`. Pass services into `ChangeNotifier`s through their constructors.
- Read a setting: `AppScope.settingsOf(context).dayStartHour`.
- Change a setting: `AppScope.of(context).settings.update((s) => s.copyWith(dayStartHour: 4));`
- **To wire a real implementation** (database, platform haptics), edit `bootstrap()` only.
- `DiscilineApp` already provides: `AppScope`, `FeedbackScope`, `GlassQualityScope`,
  `MotionPolicyScope`, `FloatingSurfaceScope`, `UndoToastHost`, the locale
  (from settings, else the device, falling back to English), `AppTheme.dark()`, a black
  backdrop behind every route and light system bar icons.

### Data: see section 2

`AppServices` also carries `repositories`, `ids` and the services `trackerService`,
`entryService`, `timerService`, `categoryService` and `backupService`.

### Settings: `core/settings/`

```dart
// app_settings.dart
enum GlassQuality { refractive, frosted, solid }
class AppSettings {   // immutable, value equality
  const AppSettings({String? languageCode,           // 'en' | 'ar' | null = follow the device
      int dayStartHour = 5, HapticsLevel haptics = HapticsLevel.full, bool soundsEnabled = false,
      GlassChoice glassChoice = GlassChoice.automatic,
      MotionPreference motion = MotionPreference.system});
  factory AppSettings.fromMap(Map<String, Object?> map);   // tolerant of bad values
  Map<String, Object?> toMap();                             // JSON-safe
  AppSettings copyWith({..., bool followDeviceLanguage = false});
  LogicalDay get logicalDay;
  static const supportedLanguageCodes = ['en', 'ar'];
}
// settings_controller.dart
abstract interface class SettingsStore {
  Future<Map<String, Object?>?> read();
  Future<void> write(Map<String, Object?> settings);
}
class MemorySettingsStore implements SettingsStore { MemorySettingsStore([Map<String, Object?>? initial]); }
class SettingsController extends ChangeNotifier implements ValueListenable<AppSettings> {
  SettingsController(SettingsStore store, {AppSettings initial});
  static Future<SettingsController> load(SettingsStore store);
  Future<void> update(AppSettings Function(AppSettings current) change);
}
```

### Time: `core/time/`

```dart
// clock.dart
abstract interface class Clock { DateTime now(); }
class SystemClock implements Clock { const SystemClock(); }
class FixedClock implements Clock { FixedClock(DateTime time); DateTime time; void advance(Duration d); }
// logical_day.dart
class LogicalDate implements Comparable<LogicalDate> {   // a calendar date, no time, no zone
  factory LogicalDate(int year, int month, int day);
  factory LogicalDate.parse(String yyyyMmDd);
  int get year, month, day, weekday /* 1 = Monday */, key /* yyyymmdd */;
  LogicalDate addDays(int days); LogicalDate get next, previous;
  int differenceInDays(LogicalDate other); bool isBefore(other); bool isAfter(other);
  String toString();   // yyyy-MM-dd
}
class LogicalDay {
  const LogicalDay({int startHour = 5});
  LogicalDate dateOf(DateTime instant);
  DateTime startOf(LogicalDate date);
  DateTime endOf(LogicalDate date);                 // exclusive: start of the next day
  Duration lengthOf(LogicalDate date);              // 23, 24 or 25 hours
  bool contains(LogicalDate date, DateTime instant);
  LogicalDate today(Clock clock);
  double fractionOf(LogicalDate date, DateTime instant);   // 0..1, for the day strip
  Iterable<LogicalDate> range(LogicalDate first, LogicalDate last);   // inclusive
  Iterable<LogicalDate> lastDays(LogicalDate last, int count);
}
```

Never call `DateTime.now()` in app code and never take "today" from a `DateTime`'s own date.
`LogicalDate` and `LogicalDay` have no Flutter imports, so `lib/domain` may use them.

### Motion: `core/motion/`

```dart
// app_springs.dart
abstract final class AppSprings {   // SpringDescription values, table 1 of the report
  press, release, snappy, smooth /* default */, gesture, playful, interactive, effects, slow, tilt;
  static SpringDescription withoutBounce(SpringDescription spring);
}
abstract final class AppDurations { instant 100, fast 150, exit 75, base 200, medium 300, page 500,
    roll 650, chartDraw 750, reducedFade 150 }   // milliseconds
// app_curves.dart
abstract final class AppCurves { standard, enter, exit, page, roll, swapOut, swapIn; swapSlide = 30 }
abstract final class AppStagger {
  static Duration itemDelay(int index);                          // 40 ms steps, capped at 280
  static Interval barInterval(int index, int count, {double growFraction = 0.6});
  static Duration barEntrance(int count, {Duration grow});       // capped at 600 ms
}
// motion_policy.dart
enum MotionLevel { full, reduced, minimal }
enum MotionPreference { system, reduced }
class MotionPolicy {
  static MotionPolicy of(BuildContext context);   // rebuilds the caller when the level changes
  static const full, reduced, minimal;
  MotionLevel get level; bool get isFull, isReduced, isMinimal;
  bool get animates;        // false at minimal: jump to the end state
  bool get allowsSpatial;   // full only: move, scale, overshoot
  bool get allowsLoops;     // full only: shimmer, breathing glow
  bool get allowsParallax;  // full only: tilt, parallax, glass stretch
  bool get showsStaticLoopFrame;
  SpringDescription? spring(SpringDescription spring);   // null at minimal means jump
  Duration duration(Duration duration, {Duration? reduced});   // zero at minimal
}
// spring_controller.dart
class SpringController extends ChangeNotifier implements ValueListenable<double> {
  SpringController({required TickerProvider vsync, double value = 0,
      SpringDescription? spring, Tolerance tolerance});
  double get value, velocity, target; bool get isAnimating; Animation<double> get animation;
  Animation<double> get opacity;   // the value kept within 0 to 1, for a FadeTransition
  TickerFuture animateTo(double target, {SpringDescription? spring, double? velocity,
      MotionPolicy policy = MotionPolicy.full});   // keeps the current velocity
  void jumpTo(double value); void stop(); void dispose();
}
// pressable.dart
class Pressable extends StatefulWidget {
  const Pressable({required Widget child, required VoidCallback? onPressed,
      VoidCallback? onLongPress,
      FeedbackToken? feedback = FeedbackToken.selection,    // on activation
      FeedbackToken? downFeedback,                           // at pointer down; not inside scrollers
      FeedbackToken? longPressFeedback = FeedbackToken.longPress,
      double pressedScale = 0.97, String? semanticLabel, bool? selected,
      bool excludeSemantics = false,
      BorderRadius borderRadius = const BorderRadius.all(Radius.circular(12)),  // focus ring shape
      HitTestBehavior behavior = HitTestBehavior.opaque,
      FocusNode? focusNode, bool autofocus = false,
      ValueChanged<bool>? onPressedChanged});                // pressed look on or off
}
```

- Every tappable control is a `Pressable`. Do not use `InkWell`, `GestureDetector.onTap` or
  Material buttons for taps. The primary white button uses
  `feedback: null, downFeedback: FeedbackToken.press` when it is outside scrolling content.
- Typical animated widget: `late final _c = SpringController(vsync: this);` then
  `_c.animateTo(1, spring: AppSprings.smooth, policy: MotionPolicy.of(context));` and
  `AnimatedBuilder(animation: _c, ...)`. Pass a looser `Tolerance` for values in pixels.
- Loops: start them only when `MotionPolicy.of(context).allowsLoops`.

### Feedback: `core/feedback/feedback_service.dart`

```dart
enum FeedbackToken { tick, scrubTick, selection, toggleOn, toggleOff, press, longPress, dragStart,
    dragSnap, dragDrop, resist, thresholdArm, thresholdDisarm, timerStart, timerStop, success,
    warning, error, milestone, celebrate }
enum HapticsLevel { off, light, full }
abstract interface class FeedbackService { void play(FeedbackToken token, {double intensity = 1}); }
class NoopFeedbackService implements FeedbackService { const NoopFeedbackService(); }
class FeedbackScope extends InheritedWidget { static FeedbackService of(BuildContext context); }
```

Play a token outside a `Pressable`: `AppScope.of(context).feedback.play(FeedbackToken.success)`.
The real service, its levels and what the device can do are in section 6.

### Theme: `core/theme/`

```dart
abstract final class AppColors { black, ink, muted, soft, tabIdle, hairline, faint, grabber, onWhite,
    tileFace + tileFaceStops, heroFace + heroFaceStops, tileRimTop, tileRimSide, heroRimTop,
    heroRimSide, tileLip, well, wellLip, fillHighlight, raised, raisedRim, thumb, thumbRim,
    whiteButton, addButton + addButtonStops, glassTint, glassSolid, sheet, scrim, focusRing,
    trackerPalette /* 8 colours a tracker can take */ }
abstract final class AppFonts { ui = 'Vazirmatn', figures = 'Figtree', wordmark = 'Sora' }
abstract final class AppText {   // TextStyle values
  title, heading, rowTitle, tileTitle, body, field, caption, meta, chip, segment, tab, button,
  buttonSmall,                                       // Vazirmatn
  figureHero, figureHeroUnit, figureLarge, figureMedium, figureRow, figureSmall,   // Figtree, tabular
  wordmark; static const wordmarkStretch = 1.12;     // Sora 800
  static TextStyle weighted(TextStyle style, FontWeight weight);   // use instead of copyWith(fontWeight:)
  static StrutStyle strut(TextStyle style);
}
abstract final class AppRadii { tile 26, tileInner 12, field 16, segment 12, segmentThumb 9, sheet 34,
    topBar 30, bottomBar 33, track 4, pill 999; tileBorder, tileInnerBorder, fieldBorder, pillBorder }
abstract final class AppSpacing { xxs 2, xs 4, sm 8, md 12, lg 16, xl 24, xxl 32; tileGap 12,
    tilePadding 14, screenMargin 16, sheetPadding 18 }
abstract final class AppSizes { topBarHeight 60, bottomBarHeight 66, bottomBarFloat 16,
    bottomBarInset 14, addButton 62, addButtonRise 19, addButtonGap 6, minTouch 44, roundButton 34,
    progressTrack 7, compactMaxWidth 600 }
abstract final class AppTheme { static ThemeData dark(); static const SystemUiOverlayStyle overlayStyle; }
```

The fonts are variable (one file per family): a weight change must move the `wght` axis, which
`AppText` does. Use `AppText.weighted` rather than `copyWith(fontWeight:)`.

### Direction and formatting: `core/direction.dart`

```dart
class GeometryLtr extends StatelessWidget { const GeometryLtr({required Widget child}); }
class ReadingDirection extends StatelessWidget { const ReadingDirection({required Widget child}); }
TextDirection readingDirectionOf(BuildContext context);
double dirSign(BuildContext context);   // +1 LTR, -1 RTL
TextDirection directionOfText(String text);   // RTL when the text itself holds Arabic letters
abstract final class AppFormat {        // Western digits in both languages
  static String number(num value, {int maxDecimals = 2, bool grouping = true});   // 1,234.5
  static String percent(double fraction);                                          // 0.784 -> 78
  static String timer(Duration d, {bool padHours = false});      // 24:10, 1:24:10, 01:24:10
  static String hoursMinutes(Duration d);                         // 1:20
  static String durationShort(Duration d, {required String hourUnit, minuteUnit, secondUnit});
  static String clock(int hour, int minute, {required bool use24Hour, required String am, pm});
  static String hourLabel(int hour, {required bool use24Hour, required String am, pm});
  static String ltr(String text);   // isolate a figure inside Arabic text
}
```

- Wrap geometry (bars, charts, the day strip, progress bars, the tab row) in `GeometryLtr`.
  Text placed inside it that should read naturally goes in `ReadingDirection`.
- A duration with Arabic units (`1 س 20 د`) is Arabic text: hours at the right, minutes to their
  left, everywhere, charts included. `context.l10n.durationShort(duration)` (`core/l10n/l10n.dart`)
  writes it and carries its own direction. A widget that sets figures and units side by side takes
  its direction from the unit: `directionOfText(unit)`. Clock figures (`1:20`, `01:24:10`) stay
  left to right.
- Units and markers come from the strings: `l10n.unitHourShort`, `unitMinuteShort`,
  `unitSecondShort`, `timeAm`, `timePm`. For the 24-hour choice use
  `MediaQuery.alwaysUse24HourFormatOf(context)`.

### Strings

- Access: `import 'core/l10n/l10n.dart';` then `context.l10n.actionSave`.
- Core keys (do not redefine): `appName`, `tabToday`, `tabTrackers`, `tabAnalytics`,
  `tabSettings`, `actionAdd`, `actionSave`, `actionCancel`, `actionDone`, `actionDelete`,
  `actionUndo`, `actionEdit`, `actionClose`, `actionBack`, `timeAm`, `timePm`, `unitHourShort`,
  `unitMinuteShort`, `unitSecondShort`.
- Add strings: create or edit `lib/<area>/l10n/<name>_en.arb` and `<name>_ar.arb` (prefix every
  key with the feature name), then run `dart run tool/merge_arb.dart && flutter gen-l10n`.
  Never edit `lib/l10n/*` by hand. Commit the regenerated `lib/l10n` files with your fragment.
  A test fails when the committed output and the fragments disagree. Details: `lib/l10n/README.md`.

### Screens and entry points

`TodayScreen`, `TrackersScreen`, `AnalyticsScreen` and `SettingsScreen` are the tabs, each without
parameters that matter outside tests. Pushed pages: `TrackerEditorScreen({trackerId, template})`,
`TrackerDetailScreen({required trackerId, initialPeriod})`, `RecentlyDeletedScreen()`. Sheets: section 9.

### Platform and build facts

- Packages: `intl`, `sembast`, `sembast_web`, `path_provider`, `path`, `uuid`, `file_picker`,
  `flutter_localizations`; dev: `ffi` (tests only). There is no `share_plus`: export goes through
  `FilePicker.saveFile(fileName:, bytes:, mimeType:)` (file_picker 13, static methods), which
  saves on Android and iOS and downloads on the web, and import through
  `FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json'])` then
  `files.first.readAsBytes()`. `sensors_plus` is not added;
  whoever wires device tilt adds it.
- Shader: `shaders/liquid_glass.frag` draws the refractive glass (section 3). `GlassLens` is the only
  code that sets its uniforms.
- Android: `minSdk` 29, label "Disciline", `appCategory="productivity"`, black launch window.
  iOS display name "Disciline". Web: title and manifest "Disciline", black theme colour, and
  `web/flutter_bootstrap.js` loads CanvasKit from the app's own files (no CDN).
- Tests: `test/support/test_app.dart` has `pumpApp(tester, widget, {languageCode, services})`,
  `testServices({clock, feedback, settings, repositories})` and `RecordingFeedback`;
  `test/support/time_zone.dart` has `setTimeZone(posixTz)`.
- Checks before a commit: `flutter analyze`, `flutter test`, `flutter build web --release`.

## 2. Domain and data

Imports: `domain/models/models.dart` (all models), `domain/scoring/scoring.dart`,
`data/repositories.dart`, `data/services/services.dart`.

**Read through `repositories` (streams), write through the services.** The services stamp dates,
take snapshots and keep the tracker's history; writing to a repository directly skips that.

```dart
final app = AppScope.of(context);
```

A `watch...` stream emits the current value on listen and again after each change. Create it once
(in a controller or `initState`), never inside `build`.

### Models

- `Tracker`: `name`, `icon` (a key), `color` (ARGB int), `categoryId?`, `fields`,
  `primaryFieldId`, `entryMode` (`once` | `many`), `goal`, `schedule?`, `showOnTimeline`, `autoFill?` (`screenTime` | `sleep`),
  `archivedAt?`, `sortOrder`; helpers `primaryField`, `timerField`, `field(id)`, `isArchived`.
- `FieldDefinition.timeRange / timeOfDay / duration / number(unit:) / yesNo / rating(max:) /
  singleSelect(options:) / multiSelect(options:) / text`, each with `id` and `name`.
- Values, one class per type: `TimeRangeValue(start:, end:, paused:)`, `TimeOfDayValue.at(h, m)`,
  `DurationValue(d)`, `NumberValue(x)`, `YesNoValue(b)`, `RatingValue(n)`,
  `SingleSelectValue(optionId)`, `MultiSelectValue({optionIds})`, `TextValue(s)`.
- `Goal.none()`, `.atLeast(x)`, `.atMost(x)`, `.between(x, y)`. **Goal units:** seconds for
  durations and time ranges, the field's unit for numbers, points for ratings, minutes since
  midnight for a time of day (a window may cross midnight: `between(1380, 60)`). A yes/no tracker
  needs no goal: "done" is implied.
- `Schedule.daily()`, `.weekdays({1..7})` (Monday is 1), `.timesPerWeek(n)`,
  `.everyNDays(n, anchor: date)`.
- `copyWith`: pass `null` to clear an optional value; leave it out to keep it.

### Reading

```dart
app.repositories.trackers.watchActive();    // in use, in the user's order
app.repositories.trackers.watchArchived();
app.repositories.trackers.watchAll();       // active and archived: what analytics scores
app.repositories.trackers.watch(id);        // Stream<Tracker?>; also emits a deleted one
app.repositories.trackers.watchDeleted();   // "recently deleted"; entries and categories too
app.repositories.categories.watchAll();
app.repositories.entries.watchDay(app.today);
app.repositories.entries.watchRange(first, last, trackerId: id);   // trackerId is optional
app.repositories.entries.watchTracker(id);
```

- A deleted tracker's entries stay in place so that undo is instant. **Show only entries whose
  `trackerId` is in the tracker list you hold.** The same goes for a `categoryId` that is no
  longer in `categories.watchAll()`: show the tracker without a category.
- Day lists include skipped-day markers: check `entry.isSkip`.

### Scoring

```dart
final scorer = TrackerScorer(tracker: tracker, entries: entriesOfThatTracker);  // caches; rebuild on change
final day = scorer.on(app.today);   // DayResult: state, total, score, isMet, config, entryCount
scorer.isDueOn(app.today);          // does it still ask for something today?
scorer.rate(app.today);             // RateResult(met: 26, scheduled: 30): lead with this
scorer.streak(app.today);           // StreakResult(current, longest)
scorer.adherence(first, last);      // one tracker over a period, 0..1 or null
scorer.weekProgress(app.today);     // WeekProgress(done, target), timesPerWeek only

Adherence.ofDay(scorers, day);              // 0..1, null when nothing was scheduled
Adherence.ofPeriod(scorers, first, last);
Adherence.series(scorers, first, last);     // one DayAdherence per day, for the chart
Adherence.byCategory(scorers, first, last, knownCategoryIds: ids);   // key null = no category
```

- `null` means "nothing to score", never zero. Never pass a period that runs past today.
- **Give the scorer enough entries.** A streak needs all of the tracker's entries
  (`watchTracker`). A period needs the entries from `scorer.weekStartOf(first)` to the end of the
  last week, because `timesPerWeek` looks at whole weeks. Days without entries in what you passed
  count as missed.
- To show an old day, use `day.config` (its goal and unit), not the tracker's present ones.
- Daily total: durations, ranges and numbers add up; yes/no is 1 if any entry is yes; ratings
  take the mean; a time of day takes the latest entry.
- **A scheduled day with nothing logged scores 0 for every goal type**, "at most" included: an
  unlogged day is unknown. A clean day on an inverse goal is claimed by logging a zero.
- **Past days keep their rules.** A day with entries is scored by its latest entry's snapshot; a
  day without, by the tracker's revision in force that day. A change of goal or schedule applies
  from today, today's entries included. Days before the tracker existed, and days it was
  archived, are not scored.

**N times per week, the rule.** The user picks the days, so the days that count are decided
afterwards:

1. A week is seven logical days from Sunday (`kWeekStart` in `lib/core/time/logical_day.dart`; `TrackerScorer(weekStart:)` overrides it).
2. Its target is N, pro-rated to `round(N x days / 7)` when some days do not count: skipped, or
   before the tracker began.
3. The best-scoring logged days, up to the target, are the scheduled days. Further logged days
   are a bonus and do not enter adherence.
4. A shortfall is placed on the last empty days of the week, which score 0. So a day becomes a
   miss only once the target can no longer be reached without it.
5. The week's score is the sum of the scheduled days' scores divided by the target.

### Trackers

```dart
final draft = app.trackerService.draft(color: 0xFF7C9EFF);      // fresh id, not stored
final issues = edited.validate();                               // Set<TrackerIssue>; empty = fine
final saved = await app.trackerService.save(edited);            // new or edited
await app.trackerService.duplicate(id, name: localisedName);
await app.trackerService.archive(id);  await app.trackerService.unarchive(id);
await app.trackerService.reorder(idsInOrder);
```

New field and option ids come from `app.ids.newId()`. Keep a field's id when editing it: entries
are keyed by it. `save` throws `TrackerValidationException(issues)`.

### Entries

```dart
final entry = await app.entryService.log(
  trackerId: tracker.id,
  values: {tracker.primaryFieldId: const NumberValue(20)},
  // at: an instant, default now;  day: a LogicalDate, to log for an earlier day
);
await app.entryService.update(entry.id, values: newValues);     // all the values, not a patch
await app.entryService.markDaySkipped(tracker.id, day);
await app.entryService.unmarkDaySkipped(tracker.id, day);
```

- In a "once a day" tracker, `log` updates the day's entry instead of adding one.
- Logging on a skipped day removes the mark.
- A value that does not fit throws `EntryValidationException(issue, fieldId)`.

### Deleting and undoing

```dart
final undo = await app.entryService.delete(entry.id);   // also trackerService, categoryService
// in the toast's "Undo":
await undo.undo();                                      // a second call does nothing
await app.trackerService.restore(id);                   // from "recently deleted"
```

`bootstrap()` removes for good what was deleted more than 30 days ago.

### Timer

```dart
app.repositories.timers.watchAll();                 // Stream<List<TimerState>>, first started first
app.repositories.timers.of(tracker.id);             // the one of a tracker, or null
state.elapsed(app.clock.now());                     // recompute on each frame or second
await app.timerService.start(tracker.id);           // fills tracker.timerField, or pass fieldId
await app.timerService.pause(tracker.id);  await app.timerService.resume(tracker.id);
final entry = await app.timerService.finish(tracker.id);   // logs it; null when it was not timed
await app.timerService.discard(tracker.id);
```

- Any number of trackers and tasks are timed at once, at most one timer for each (owner decision 61).
  Starting a tracker that is being timed resumes its timer. Shared time counts in full for each.
- Offer a timer only when `tracker.timerField != null`; `start` throws `NoTimerFieldException`.
- The only timer of older versions, under the key `live`, is read like the others and moves to the key
  of its tracker or task when it is next saved.
- A session belongs, whole, to the logical day it **started** in.
- In a "once a day" tracker the session replaces the day's value. Tell the user first when the
  day already has one.
- Undo a finish with `entryService.delete(entry.id)`. Deleting or archiving a tracker discards
  its timer.
- Overlapping calls are queued, so a double tap acts once.

### Export and import

```dart
final json = await app.backupService.exportJson(settings: app.settings.value.toMap());
final csvBytes = await app.backupService.exportCsv();
final summary = await app.backupService.importJson(text);   // added, updated, kept, orphanEntries
if (summary.settings case final map?) {                     // not applied for you
  await app.settings.update((_) => AppSettings.fromMap(map));
}
```

- `importJson` merges by id and the newer `updatedAt` wins. `ImportException.code` is one of
  `notJson`, `notAnExport`, `newerVersion`, `invalidRecord`, `duplicateId`; nothing has been
  written when it is thrown.
- CSV is one row per field value. The columns are in `CsvExport.columns` and do not change.

### Tests

- `test/support/data_harness.dart`: `DataHarness.open()` gives services over an in-memory
  database with a movable clock. For widget tests pass
  `testServices(repositories: await SembastRepositories.inMemory())`.
- `test/support/domain_fixtures.dart`: `trackerWith(...)`, `logOn(...)`, `minutesOn(...)`,
  `skipOn(...)`, `dec(day)`, `SequentialIds`.

## 3. Liquid glass

Import `package:disciline/ui/glass/glass.dart`. How it works inside: `lib/ui/glass/README.md`.

### Set-up

Done in the app root, nothing to mount: `bootstrap()` creates the `GlassQualityController`, loads the
shader and passes the controller on as `AppServices.glassQuality`; `AppScope` provides it as a
`GlassQualityScope`; `DiscilineApp` gives sheets and toasts their glass (`glassFloatingSurface`).

### Quality: `glass_quality.dart`

```dart
class GlassQualityScope extends InheritedNotifier<ValueListenable<GlassQuality>> {
  const GlassQualityScope({required ValueListenable<GlassQuality> quality, required Widget child});
  static GlassQuality of(BuildContext context);   // the tier being drawn; rebuilds on change
}
class GlassQualityController extends ChangeNotifier implements ValueListenable<GlassQuality> {
  GlassQualityController({required ValueListenable<AppSettings> settings,
      GlassGovernor? governor, bool measureFrames = !kDebugMode});
  Future<void> start();
  GlassQuality get value, governed;
  static GlassQuality resolve({required GlassQuality requested, required bool shaderReady,
      required bool highContrast, GlassQuality governed});
}
```

- The tier is the cheapest of the user's setting, what the renderer supports, high contrast (solid)
  and the governor. On the web refractive is never supported, so it draws as frosted.
- `AppSettings.glassChoice` is a `GlassChoice`: automatic (the default), refractive, frosted, solid.
  Only automatic lets the governor lower the tier; the others are final.
- The governor goes down one tier when the device truly cannot cope: in eight windows of 180 frames
  running, more than 60% took over 32 ms to raster and also came over 32 ms after the frame before.
  Frames after a transition, after a resume and over 250 ms are left out. Nothing is stored.
- `GlassQualityController.limit` says why the glass is not drawn as chosen: slow, unsupported or high
  contrast. The settings screen shows it beside the tier being drawn.
- Flutter 3.47 reports no "reduce transparency" flag; high contrast is the nearest signal.

### Bars: `glass_bars.dart`

```dart
class GlassTopBar extends StatelessWidget {
  const GlassTopBar({Widget? leading, Widget? trailing, bool contentUnderneath = true});
  static double heightOf(BuildContext context);      // 60 plus the status bar
}
class GlassBottomBar extends StatelessWidget {
  const GlassBottomBar({required Widget child, required Widget button, bool contentUnderneath = true});
}
abstract final class GlassBottomBarShape {
  static const double height;       // 85: the bar (66) and what the button adds above it (19)
  static const double centerGap;    // 104: leave this free in the middle of the tab row
  static const double centerY, cradleRadius;
  static const GlassShape shape; static const GlassLamp lamp;
  static Rect barRect(double width); static Rect buttonRect(double width);
}
const List<Shadow> glassTextShadows;   // add to the style of labels on a bar
```

```dart
Stack(children: [
  content,                                              // scrolls under both bars
  Positioned(left: 0, right: 0, top: 0, child: GlassTopBar(leading: wordmark)),
  Positioned(
    left: AppSizes.bottomBarInset, right: AppSizes.bottomBarInset,
    bottom: AppSizes.bottomBarFloat + MediaQuery.viewPaddingOf(context).bottom,
    child: GlassBottomBar(
      button: addButton,                                // given exactly 62 x 62
      child: Row(children: [
        tab, tab, const SizedBox(width: GlassBottomBarShape.centerGap), tab, tab,
      ]),
    ),
  ),
]);
```

- Both bars are left to right in every language. Wrap a text label in `ReadingDirection`.
- The bar lights the glass and the cradle's rim around the button. The button brings its own small
  glow (`0 0 8px` white at 30% and `0 0 22px` at 12% in the mock).
- Pass `contentUnderneath: false` while nothing is scrolled under a bar. Over plain black it looks
  the same and costs no backdrop filter. It is opaque then, so set it back to true before content
  arrives.

### Panels: `glass_panels.dart`

```dart
class GlassSheetSurface extends StatelessWidget {
  const GlassSheetSurface({required Widget child, double solidity = 0,
      double radius = AppRadii.sheet, bool contentUnderneath = true,
      ValueListenable<double>? presence});
}
class GlassToastSurface extends StatelessWidget {
  const GlassToastSurface({required Widget child, EdgeInsetsGeometry padding,
      ValueListenable<double>? presence});
}
Widget glassFloatingSurface(context, FloatingSurface surface, Widget child);   // sheets and toasts
```

- The sheet surface is the material only: round top, no bottom edge, child cut to its corners. The
  sheet widget owns the grabber, drag and scrim. Drive `solidity` from its height: 0 up to about
  half, 1 at full height, where the filter switches off.
- The toast is at least 52 px tall, throws a shadow and gives a little under a finger. Its actions
  are still `Pressable`s.

### The surface itself: `glass_surface.dart`

```dart
class GlassSurface extends StatefulWidget {
  const GlassSurface({required GlassShape shape, required GlassMaterial material,
      required Widget child, GlassLamp? lamp, bool contentUnderneath = true,
      bool interactive = false,      // light under a finger or mouse pointer
      double pressStretch = 0,       // about 0.012 for small pieces; needs interactive
      bool shadow = false, bool clipChild = false,
      ValueListenable<double>? presence,   // 0 to 1: fades the material, backdrop included
      GlassQuality? quality});       // forces a tier: gallery and tests
}
GlassRoundedShape({required double radius, GlassBleed bleed})       // GlassBleed(top: true) ...
GlassCradleShape({required double cradleRadius, required double centerY, required double smoothing})
GlassMaterial.topBar, .bottomBar, .sheet, .toast; material.solidified(double amount)
```

Rules:

- Floating chrome only. Never on tiles, never glass on glass.
- Do not fade glass with `Opacity` or `FadeTransition`: no backdrop can be read through a fade, so
  the surface shows a plain dark face meanwhile. Slide or scale it, or drive `presence`; the child
  fades itself.
- The child is not cut to the outline unless `clipChild` is true.
- Touches on the glass are absorbed; those in the cradle or outside a corner pass through.

## 4. Depth, controls and sheets

Import `ui/controls/controls.dart` (it re-exports `ui/depth/depth.dart`) and
`ui/sheets/app_sheet.dart`. Every label is a parameter: pass text from `context.l10n`. Controls that
hold a value are controlled: pass the value and rebuild in the callback.

### What the app root provides

`DiscilineApp` mounts both above the navigator, so every route finds them:

- `FloatingSurfaceScope`, which makes sheets and toasts liquid glass.
- `UndoToastHost`, with a `bottomInset` that clears the bottom bar and its button.

`FloatingSurface` is what a sheet or toast tells its material: `kind`, `borderRadius`, `presence` (0 to
1, the fade of the material) and `solidity` (0 floating, 1 at full height, where glass turns opaque).
The sheet and the toast pad their own content.

### Depth: `ui/depth/`

```dart
DepthTile({required child, bool hero = false, Color? glow, EdgeInsetsGeometry padding = all(14),
    double radius = 26, bool clipContent = false, VoidCallback? onPressed, onLongPress,
    FeedbackToken? feedback, String? semanticLabel})
Well({child, double radius = 16, padding, width, height, ValueListenable<double>? glow})
BentoGrid({required List<Widget> children, double gap = 12})   // needs a bounded width
  BentoItem.full({required child}); BentoItem.half({required child})
Concentric.inner(outer, padding, {min = 0}); Concentric.outer(inner, gap)
PressReaction({required Widget Function(context, ValueListenable<double> press,
    ValueChanged<bool> onPressedChanged) builder})
drawSoftRect, drawRim, drawRaised(canvas, rect, radius, RaisedStyle.dark | thumb | white, {press}),
drawWell, drawWellShade, drawLitColor     // for painters: day strip bars, custom tiles
```

- One `hero` tile per screen. `glow` is for a few live tiles (a running timer).
- `BentoGrid`: a row takes the height of its tallest tile; a hole is given to the last tile of the
  row; from 640 px a full tile takes half a row, from 1040 px a third. Order follows the reading
  direction. Put a `BentoGrid` in a scroll view; it is not lazy.

### Controls: `ui/controls/`

```dart
PrimaryButton({required label, required VoidCallback? onPressed, Widget? icon, bool inScroller = false})
PrimaryButton.compact({... , bool inScroller = true})      // hugs its label; rows, toasts
GhostButton({required label, required onPressed, icon, bool compact = false, feedback})
IconCircleButton({required Widget icon, required semanticLabel, required onPressed,
    CircleTone tone = dark /* white, plain */, double diameter = 34, feedback})   // 44 px layout box
GlyphIcon(Glyph.plus | minus | check | close | chevron | backspace | pause | play, {size, color, stroke})

SegmentedControl<T>({required List<Segment<T>> segments, required T selected, required onChanged})
AppChip({required label, bool selected = false, VoidCallback? onPressed /* null = tag */, Color? color})
AppToggle({required bool value, required ValueChanged<bool>? onChanged, required semanticLabel, Color color})
ColorDot({required Color color, double size = 10})
ProgressTrack({required double value /* 0..1 */, required Color color, double height = 7, semanticLabel})

GroupedList({required List<Widget> children, String? header, String? footer})
GroupedRow({required title, subtitle, Widget? leading, String? value, Widget? trailing,
    RowProgress? progress, bool showChevron = false, onPressed, onLongPress, semanticLabel})
SwipeActionRow({required child, SwipeAction? startAction, SwipeAction? endAction, bool mergeSemantics = true})
SwipeAction({required Widget Function(Color) icon, required label, required onTriggered, bool removesRow = false})

TextFieldWell({required semanticLabel, controller, focusNode, hint, errorText, onChanged, onSubmitted,
    keyboardType, textInputAction, inputFormatters, maxLength, minLines, maxLines = 1, autofocus, enabled})
NumberPadController({num? initial, int maxDecimals = 0, int maxIntegerDigits = 6, num? max})
    // ValueNotifier<String>; .number is double? (null while empty); .clear(); dispose it
NumberPad({required controller, required deleteLabel, required pointLabel, onSubmitted, autofocus = true})
NumberReadout({required controller, String? unit, TextStyle? style})
ValueStepper({required num value, required ValueChanged<num> onChanged, required semanticLabel,
    required decreaseLabel, required increaseLabel, min = 0, max = infinity, step = 1, format, valueWidth = 64})
WheelPicker({required itemCount, required index, required labelOf, required onChanged,
    required semanticLabel, bool looping = false, int visibleRows = 5})
// always inside a group, which brings the well, the lens and the units
WheelGroup({required List<WheelSlot> slots, TextDirection direction = TextDirection.ltr})
WheelSlot({required WheelPicker wheel, double? width, String? unit})   WheelSlot.mark(':')
DurationInput({required Duration value, required onChanged, required hourUnit, minuteUnit, hoursLabel,
    minutesLabel, int maxHours = 23, int minuteStep = 1})
TimeOfDayInput({required TimeOfDay value, required onChanged, required bool use24Hour, required am, pm,
    hourLabel, minuteLabel, periodLabel, int minuteStep = 1})

EmptyState({required message, String? actionLabel, VoidCallback? onAction})
UndoToastHost.of(context).show(UndoToastData(message:, undoLabel:, onUndo:, onExpired:, duration: 6 s));
UndoToastHost.of(context).show(UndoToastData.notice(message:, closeLabel:));             // nothing to undo: 4 s
UndoToastHost.of(context).dismiss();
RejectShake({required Listenable signal, required child}); RejectSignal().reject();
```

- The controls play their own feedback. Do not play a token again in the callback, except the
  outcome of the action itself (`success` after a save).
- `NumberPad` types at pointer down: put it in a sheet's `footer`, or in a sheet whose content does
  not overflow, never in a long scroll view.
- `SwipeAction.removesRow`: the row slides out and closes its gap before `onTriggered`; remove it
  from the list there and show an undo toast. Give rows keys. Always offer the same action somewhere
  else too (a menu or the editor); on a laptop a swipe is hard to find.
- `GroupedRow.value` may hold Arabic units, so it follows the reading direction: wrap pure figures
  such as `90 / 120` in `AppFormat.ltr`.
- A toast always leaves by itself (decision 60): after its time, or 10 s while an accessibility
  service is on. Only a finger on it stops the clock. A swipe down or sideways sends it away.
- `UndoToastData.onExpired` runs once when the toast ends without an undo.

### Sheets: `ui/sheets/`

```dart
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder,
    required String barrierLabel, String? title, WidgetBuilder? footer,
    Set<SheetDetent> detents = const {SheetDetent.compact}, SheetDetent? initialDetent,
    bool dismissible = true, FloatingSurfaceBuilder? surfaceBuilder});
enum SheetDetent { compact /* its content's height */, half /* 56% */, full }
AppSheetController.of(context).close(result);   // or .animateTo(SheetDetent.full), .detent
```

- `builder` returns a plain column: the sheet scrolls it and pads it (18 px at the sides). Do not put a
  `ListView` in it. `footer` stays pinned above the keyboard: the main button goes there.
- One sheet at a time: a second call swaps the content of the open sheet and completes the first
  future with `null`. Do not close a sheet to open the next one, just call again.
- Closing: drag, tap outside, back button, Escape, `close`. A `PopScope` in the content can veto.
- A sheet that rests at `compact` follows its content when the content changes height.

## 5. Data visuals

Import `package:disciline/ui/charts/charts.dart` (folder `lib/ui/charts/`).

Common to all of them:

- They lay themselves out left to right in both languages. Do not wrap them in `GeometryLtr`.
- They hold no strings: pass localised texts. `semanticLabel` is the whole chart in one sentence.
- They ask `MotionPolicy` and play feedback themselves.
- A `null` value means "no data", which is drawn differently from zero.
- The entrance plays once per `State`. For a chart in a lazy list, pass a `visitKey` that is
  unique within the route, so scrolling back does not replay it.

### Line and bar charts

```dart
const ChartPoint({required double? value, required String label, required String valueLabel,
    String axisLabel = ''});        // label "Monday 28 December", valueLabel "78%", axisLabel "Mon"

const AreaLineChart({required List<ChartPoint> points, required String semanticLabel,
    Color color = AppColors.ink, double height = 180, bool showAxis = true, bool showBubble = true,
    bool bridgeGaps = false, bool zeroBased = true, double? minY, double? maxY,
    double? minTickStep, double? goal, String Function(double) formatAxis, String? emptyLabel,
    ScrubActivation activation = ScrubActivation.drag, Object? visitKey,
    ValueChanged<int?>? onSelected});

const BarChart({points, semanticLabel, color, height, showAxis, showBubble, maxY, minTickStep,
    goal, formatAxis, emptyLabel, activation, visitKey, onSelected});   // same meanings

enum ScrubActivation { drag, hold }   // hold: inside a horizontal pager

const Sparkline({required List<double?> values, required String semanticLabel, Color color,
    Size size = const Size(64, 24), bool zeroBased = false, bool bridgeGaps = true,
    Object? visitKey});
```

- Points go oldest first and are evenly spaced. Keep `label` unique and stable: points with the
  same labels glide to new values, other labels cross-fade and drop the selection.
- `onSelected` gives the index under the finger, then `null` when it lifts. It is safe to call
  `setState` from it.
- `height` includes the axis names and the bubble's row (about 30). A hero tile uses
  `height: 70, showAxis: false, showBubble: false` and lets its figure follow the finger:

```dart
RollingNumber(value: selected == null ? total : points[selected!].value!,
    scrubbing: selected != null, style: AppText.figureHero)
AreaLineChart(..., showBubble: false, onSelected: (i) => setState(() => selected = i))
```

- For percentages pass `maxY: 100`; for counts `minTickStep: 1`; durations read best in hours.

### Rolling figures

```dart
const RollingNumber({required num value, required TextStyle style,
    String Function(num) format = AppFormat.number, bool scrubbing = false, num? rollFrom,
    Duration duration = AppDurations.roll, String? semanticLabel});
const RollingClock({required ValueGetter<Duration> elapsed, required bool running,
    required TextStyle style, bool padHours = true, String? semanticLabel});
```

- Both have a text baseline: put the unit beside them in a left-to-right `Row` with
  `CrossAxisAlignment.baseline`. The unit is a separate `Text`.
- `rollFrom` rolls in from a value at first build (0 for a hero figure).
- `RollingClock` wakes itself on each second and asks `elapsed`; compute it from the stored start
  and the injected `Clock`. The screen needs no ticker.
- They are painted. In tests use `find.bySemanticsLabel('1,234')`, not `find.text`.

### Day strip

```dart
const DayStrip({required LogicalDate date, required LogicalDay day, required Clock clock,
    required List<DayStripRange> ranges, required String semanticLabel,
    String Function(String time)? nowLabel});     // (time) => l10n.xxxNow(time)
const DayStripRange({required DateTime start, required DateTime? end, required Color color,
    String? label});                              // end null = still running
```

- Ranges may cross the day's ends; they are cut. The bead and running ranges move by themselves
  on the minute. The bead is hidden when `date` is not today: the screen changes `date` when a
  new logical day starts.

### Ring

```dart
const RingProgress({required double value, required String semanticLabel,
    required String semanticValue, Color color, double size = 64, double strokeWidth = 7,
    bool animateOnAppear = true, Widget? child});
```

### Calendar heatmap

```dart
const CalendarHeatmap({required LogicalDate first, required LogicalDate last,
    required Map<LogicalDate, HeatmapDay> days, required LogicalDate today, required Color color,
    required String semanticLabel, required String Function(LogicalDate) dayLabel,
    required String Function(LogicalDate) valueLabel, required String Function(LogicalDate) monthLabel,
    int? firstWeekday, bool showBubble = true, ScrubActivation activation, Object? visitKey,
    ValueChanged<LogicalDate?>? onSelected});
const HeatmapDay({required double score, bool goalMet = false});   // score 0..1
static Color CalendarHeatmap.colorOf(int level, Color color);      // level 0..4, for a legend
```

- The height follows from the width (a year is one band when wide, two on a phone), so do not put
  it inside `IntrinsicHeight`.

### Pure helpers

```dart
enum BucketSize { day, week, month; static BucketSize forDays(int days); }
List<DateBucket> bucketByDate(Map<LogicalDate, double> values, {required LogicalDate first, last,
    required BucketSize size, int firstWeekday = kWeekStart});
class DateBucket { LogicalDate first, last; double sum; int count; double? get mean, total; }
class ChartScale { factory ChartScale.fit(values, {include, zeroBased, min, max, minStep});
    double min, max, step; List<double> get ticks; double fractionOf(double value); }
double niceStep(double raw);
```

## 6. Haptic feedback

The implementation behind `FeedbackService` (see "Feedback" in section 1). Widgets keep
using `FeedbackService` and `FeedbackToken`; nothing changes for them.

### Wiring: `core/feedback/platform_feedback_service.dart`

```dart
class PlatformFeedbackService implements FeedbackService, HapticCapabilitySource {
  PlatformFeedbackService({required ValueListenable<AppSettings> settings,
      HapticEngine? engine, FeedbackRateLimiter? rateLimiter, FeedbackSounds sounds});
  static const Set<FeedbackToken> lightTokens; static const double lightStrength;   // 0.7
  void dispose();
}
```

`bootstrap()` creates it. It reads the setting on every call, picks the platform itself, never throws
and never waits.

### Settings screen: `core/feedback/haptic_capability.dart`

```dart
enum HapticTier { rich, clear, reduced, system /* iOS */, none, unknown }
class HapticCapability { HapticTier tier; bool systemEnabled; bool get isSupported; }
extension on FeedbackService { ValueListenable<HapticCapability> get hapticCapability; }
```

- Read it with `AppScope.of(context).feedback.hapticCapability` in a `ValueListenableBuilder`. It
  works on any `FeedbackService`.
- `isSupported` false (web, desktops, no motor): hide the vibration choice.
- `systemEnabled` false: say that touch feedback is off in the device's settings, so nothing plays.
  It updates when the user comes back from the system settings. Android only; always true on iOS.
- `reduced`: only saving, errors, long presses and crossing a commit threshold play.
- To let the user feel a new level, play `FeedbackToken.success` after `settings.update(...)`; the
  new level already applies.

### Levels

- `full`: every token. `off`: none.
- `light`: `longPress`, `dragStart`, `thresholdArm`, `timerStart`, `timerStop`, `success`,
  `warning`, `error`, `milestone`, `celebrate`, at 0.7 strength where the device can scale it
  (tier `rich`; on iOS medium impacts become light).

### Repeated tokens

Call them freely while a gesture moves; the service drops what comes too soon: `tick` 40 ms,
`scrubTick` 50 ms, `resist` 140 ms falling to 50 ms as `intensity` goes from 0 to 1. Play `tick` and
`scrubTick` only when the value changes. `resist` is felt on tier `rich` only.

### Sounds: `core/feedback/feedback_sounds.dart`

`FeedbackSounds.play(token)` is called when `soundsEnabled` is on, for `timerStart`, `timerStop`,
`success`, `error`, `milestone` and `celebrate`. The only implementation is `SilentFeedbackSounds`,
so a sounds switch would do nothing in this stage: do not show one yet.

### Tests

`RecordingFeedback` (in `test/support/test_app.dart`) remains the usual fake.
`FakeFeedbackService` (in `test/core/feedback/support/`) extends it with `intensities` and a
settable `capability`, for the settings screen.

## 7. The shell: `features/shell/shell_metrics.dart`

```dart
abstract final class ShellMetrics {
  static const double contentMaxWidth, bottomBarMaxWidth, barGap;
  static double bottomBarOffset(BuildContext context);   // how far the bar floats above the bottom
  static EdgeInsets scrollPadding(BuildContext context, double width);
}
```

- Every tab gives its scroll view `ShellMetrics.scrollPadding(context, width)`, with `width` from a
  `LayoutBuilder`: content starts clear of the top bar, ends clear of the bottom bar and stays
  centred on a wide screen, while the mouse wheel works across the whole width.

`ShellMetrics.scrollPadding` also makes room for an undo toast while there is one
(`UndoToastHost.clearanceOf`).

### The tabs: `features/shell/widgets/`

`ShellPagerController` holds the live position of the row of screens: `position`, `velocity`, `page`,
`goTo`. The pager, the tab bar and its pill all read it. A new tab is a new `ShellTab`; `ShellTabBar.leading`
says how many stand before the cradle. A side with fewer tabs keeps their size and centres them.

## 8. Navigation: `lib/ui/navigation`

```dart
pushPage<void>(Navigator.of(context), (_) => const SomeScreen());   // app/push_page.dart
```

It pushes an `AppPageRoute`.

- The one route for full screens. Pages come in from the right and leave to the right in both
  languages, on an interruptible spring; reduced motion fades instead.
- Android's back gesture moves the page (and draws a sheet down) as the finger goes; a swipe from the
  left edge does it on iOS. A `PopScope` with `canPop: false` keeps the page still.
- The app theme uses the same movement for any other page route, so the screen below gives way too.

## 9. Logging and the timer: `features/entry/`

### Sheets

```dart
// entry_sheet.dart
Future<void> showEntrySheet(BuildContext context,
    {required String trackerId, DateTime? day, String? entryId});
// add_sheet.dart
Future<void> showAddSheet(BuildContext context);
// timer/timer_sheet.dart
Future<void> showTimerSheet(BuildContext context, String trackerId);  // nothing when it is not timed
```

- Each future completes when the **sheet** has closed, even if its content moved on (add, entry, timer)
  in between.
- Called while a sheet is open, each one takes over its content.
- `day` is any instant inside the logical day. For a `LogicalDate` pass
  `AppScope.of(context).logicalDay.startOf(date)`, **not** midnight, which belongs to the day before.
- `entryId` opens the sheet on that entry's own day (it wins over `day`), already editing it. If the
  entry is gone meanwhile, the sheet opens as it would without it.
- A deleted tracker opens nothing.

### Timer actions: `timer/timer_flow.dart`

```dart
Future<void> startTrackerTimer(BuildContext context, {required String trackerId, bool openView = false});
// logs, plays timerStop, undo toast; opens the timer view instead when a value would be replaced
Future<void> finishLiveTimer(BuildContext context, String trackerId, {bool warned = false});
Future<void> discardLiveTimer(BuildContext context, String trackerId);     // undo toast
```

- `startTrackerTimer` is the "Start" quick action. It starts at once, whatever else is live, and brings
  the new timer to the front. When a "once a day" tracker already has a value today, it asks in the
  sheet first. When this tracker is already being timed, it opens the timer view.
- `finishLiveTimer` never replaces the value of a "once a day" tracker unannounced. If the day already
  has one, it opens the timer view, which says what will be replaced above its "Hold to finish". Leave
  `warned` alone unless your own screen has just shown that warning.
- They play their own feedback: give the control that calls them `feedback: null`.

### Every live timer: `features/tasks/timer/`

```dart
LiveTimers(repositories)                 // live_timer.dart: ValueListenable<List<LiveTimer>>, newest first
app.frontTimer                           // FrontTimer: the one in front, shared by every stack of them
timer.open(context)  timer.setPaused(app, true)  timer.finish(context)      // live_timer_actions.dart
LiveTimerRow(timer:, onPressed:)         // a GroupedRow with a RollingClock
TimerStack(timers:)  LiveTimerPill(timers:)      // on Today; in the bar and the sidebar
```

Both stacks are a `CardDeck` (`ui/controls/card_deck.dart`): cards one over the other, turned by a swipe
up or down that starts on them.

### `TimerController`: `timer/timer_controller.dart`

For a screen that shows the timer of one tracker in full. Make one in `initState`, dispose it with the screen; every
controller follows the same stored timer.

```dart
class TimerController extends ChangeNotifier {
  TimerController(AppServices services, String trackerId);
  bool get isReady;              // false until the stored timer has been read
  bool get isLive, isRunning;    // running or paused; counting
  TimerState? get state;  Tracker? get tracker;   // both null when nothing is live
  Duration elapsed();            // from the stored start and the clock; zero when nothing is live
  FieldValue? get valueAtRisk;   // what finishing would replace ("once a day" trackers), else null
  Future<void> pause();  Future<void> resume();
  Future<TimerFinish?> finish(); // (entry, tracker, elapsed, undo); no toast, no feedback
  Future<UndoToken?> discard();
}
```

```dart
ListenableBuilder(
  listenable: timer,
  builder: (context, _) => !timer.isLive ? const SizedBox.shrink() : RollingClock(
    elapsed: timer.elapsed, running: timer.isRunning, style: AppText.figureLarge),
)
```

- It notifies on start, pause, resume and end, when the tracker or `valueAtRisk` changes, and when the app returns to
  the foreground, not every second: `RollingClock` keeps the seconds.
- Undoing a finish takes the entry back (a "once a day" entry gets its earlier values back) and lets
  the timer go on. Undoing a discard brings the timer back; if another one has started meanwhile, the
  session is logged instead.

### Rules worth knowing

- A time range typed by hand is placed on the chosen logical day: a start before the day's start hour
  is after midnight, an end is the first such time after the start. A start still ahead is taken from
  the evening before if the range reaches into the day (last night's sleep logged this morning).
  Ranges that end in the future cannot be saved. See `time_range_draft.dart`.
- A duration of zero can be saved only under an "at most" goal, where it claims a clean day.
- The entry sheet closes by itself 1.5 s after a save unless it is touched, and never while a screen
  reader is in use.

Insights, reports and the weekly review: `docs/contracts-insights.md`.
