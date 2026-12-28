# Contracts: the public Dart APIs

What exists, where it lives and how to use it. Each step that adds shared code appends its own
section here. Import paths are relative to `lib/` (package name `disciline`).

## 1. Core infrastructure

### Services and scope: `app/`

```dart
// app/app_scope.dart
class AppServices {
  const AppServices({required Clock clock, required FeedbackService feedback,
      required SettingsController settings, required Repositories repositories});
  final Clock clock; final FeedbackService feedback;
  final SettingsController settings; final Repositories repositories;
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
- `DiscilineApp` already provides: `AppScope`, `FeedbackScope`, `MotionPolicyScope`, the locale
  (from settings, else the device, falling back to English), `AppTheme.dark()`, a black
  backdrop behind every route and light system bar icons.

### Data seam: `data/repositories.dart`

```dart
abstract interface class Repositories { Future<void> close(); }
class DetachedRepositories implements Repositories { const DetachedRepositories(); }
```

The data layer adds one getter per repository to `Repositories` and its sembast implementation,
keeps `DetachedRepositories` compiling (tests use it), and supplies a `SettingsStore`.

### Settings: `core/settings/`

```dart
// app_settings.dart
enum GlassQuality { refractive, frosted, solid }
class AppSettings {   // immutable, value equality
  const AppSettings({String? languageCode,           // 'en' | 'ar' | null = follow the device
      int dayStartHour = 5, HapticsLevel haptics = HapticsLevel.full, bool soundsEnabled = false,
      GlassQuality glassQuality = GlassQuality.refractive,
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
abstract final class AppCurves { standard, enter, exit, page, swapOut, swapIn; swapSlide = 30 }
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
The real service implements `FeedbackService`, reads `HapticsLevel` and `soundsEnabled` from the
`SettingsController`, and is created in `bootstrap()`.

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
    avatar 32, progressTrack 7, compactMaxWidth 600 }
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

### Screens and entry points (signatures final, bodies still empty)

```dart
features/shell/app_shell.dart                 const AppShell()
features/today/today_screen.dart              const TodayScreen()
features/trackers/trackers_screen.dart        const TrackersScreen()
features/trackers/tracker_editor_screen.dart  const TrackerEditorScreen({String? trackerId})
features/analytics/analytics_screen.dart      const AnalyticsScreen()
features/analytics/tracker_detail_screen.dart const TrackerDetailScreen({required String trackerId})
features/settings/settings_screen.dart        const SettingsScreen()
features/entry/entry_sheet.dart   Future<void> showEntrySheet(BuildContext context, {required String trackerId, DateTime? day})
features/entry/add_sheet.dart     Future<void> showAddSheet(BuildContext context)
```

### Platform and build facts

- Packages: `intl`, `sembast`, `sembast_web`, `path_provider`, `path`, `uuid`, `file_picker`,
  `flutter_localizations`; dev: `ffi` (tests only). There is no `share_plus`: export goes through
  `FilePicker.saveFile(fileName:, bytes:, mimeType:)` (file_picker 13, static methods), which
  saves on Android and iOS and downloads on the web, and import through
  `FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json'])` then
  `files.first.readAsBytes()`. `sensors_plus` is not added;
  whoever wires device tilt adds it.
- Shader: `shaders/liquid_glass.frag` is declared and compiles; it passes the backdrop through.
  Uniform order is fixed: `vec2 uSize` first, `sampler2D uBackdrop` first sampler.
- Android: `minSdk` 29, label "Disciline", `appCategory="productivity"`, black launch window.
  iOS display name "Disciline". Web: title and manifest "Disciline", black theme colour, and
  `web/flutter_bootstrap.js` loads CanvasKit from the app's own files (no CDN).
- Tests: `test/support/test_app.dart` has `pumpApp(tester, widget, {languageCode, services})`,
  `testServices({clock, feedback, settings, repositories})` and `RecordingFeedback`;
  `test/support/time_zone.dart` has `setTimeZone(posixTz)`.
- Checks before a commit: `flutter analyze`, `flutter test`, `flutter build web --release`.
