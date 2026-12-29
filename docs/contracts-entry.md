## Logging and the timer: `features/entry/`

### Sheets

```dart
// entry_sheet.dart
Future<void> showEntrySheet(BuildContext context,
    {required String trackerId, DateTime? day, String? entryId});
// add_sheet.dart
Future<void> showAddSheet(BuildContext context);
// timer/timer_sheet.dart
Future<void> showTimerSheet(BuildContext context);       // the full timer view; nothing when none is live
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
Future<void> finishLiveTimer(BuildContext context, {bool warned = false});
Future<void> discardLiveTimer(BuildContext context);     // undo toast
class LiveTimerRow extends StatelessWidget {             // a GroupedRow with a RollingClock
  const LiveTimerRow({required Tracker tracker, required TimerState state, required VoidCallback onPressed});
}
```

- `startTrackerTimer` is the "Start" quick action. It starts at once when nothing is in the way. When
  another tracker is being timed, or a "once a day" tracker already has a value today, it asks in the
  sheet first. When this tracker is already being timed, it opens the timer view.
- `finishLiveTimer` never replaces the value of a "once a day" tracker unannounced. If the day already
  has one, it opens the timer view, which says what will be replaced above its "Hold to finish". Leave
  `warned` alone unless your own screen has just shown that warning.
- They play their own feedback: give the control that calls them `feedback: null`.

### `TimerController`: `timer/timer_controller.dart`

For a screen that shows the live timer. Make one in `initState`, dispose it with the screen; every
controller follows the same stored timer.

```dart
class TimerController extends ChangeNotifier {
  TimerController(AppServices services);
  bool get isReady;              // false until the stored timer has been read
  bool get isLive, isRunning;    // running or paused; counting
  TimerState? get state;  Tracker? get tracker;   // both null when nothing is live
  Duration elapsed();            // from the stored start and the clock; zero when nothing is live
  bool isTiming(String trackerId);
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
