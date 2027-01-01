# Contracts: timeline

The widget is in `lib/ui/timeline` and knows no records; the tab that feeds it is in
`lib/features/timeline` (last section).

The branching timeline. Everything is exported by `lib/ui/timeline/timeline.dart`; how it works
inside is in `lib/ui/timeline/README.md`.

## Input

```dart
class TimelineSpan {                      // a logged range, a coloured section of the thread
  const TimelineSpan({required String id, required String title, required Color color,
      required DateTime start, DateTime? end,              // no end: still running
      (DateTime, DateTime)? bounds});                      // may be moved and stretched inside; null: fixed
}
enum TimelinePointKind { task, appointment, deadline /* without a work date */, log /* took no time */ }
class TimelinePoint {
  const TimelinePoint({required String id, required String title, required TimelinePointKind kind,
      required DateTime start, DateTime? end, bool allDay = false, Color? color,
      DateTime? originalStart, DateTime? since, int postponements = 0, DateTime? deadline,
      DateTime? completedAt});
}
class TimelineData { const TimelineData({List<TimelineSpan> spans, List<TimelinePoint> points}); }
```

- Ids are unique across spans and points. All times are local. Order does not matter.
- Pass only spans of trackers with "show on timeline" on.
- `start` of a task is its work date now, `originalStart` the exact instant it has slipped from
  (`Task.slippedFrom`; the middle of the day without a time), null while it is no later than it ever
  was. Leave tasks without a work date out.
- `since` is when the task was made. Its branch begins at `originalStart`, or for an overdue task
  that was never postponed at `start`, but never before `since`.
- `allDay` for a date without a time: any instant inside that logical day.
- Repeating items: pass the occurrences of the range you want, each with its own id.
- A task is overdue, and its branch open, once its `end`, else its `start` (or its whole day) has
  passed and `completedAt` is null.
- Open tasks and appointments can be moved, and stretched when they have an `end` and are not `allDay`.

## Widget

```dart
TimelineView({required TimelineData data, required TimelineStrings strings, required Clock clock,
    LogicalDay logicalDay, TimelineController? controller, TimelineLevel initialLevel = day,
    EdgeInsets insets, ValueChanged<String?>? onSelect, ValueChanged<List<String>>? onGroup,
    void Function(String id, DateTime start)? onReschedule,
    void Function(String id, DateTime start, DateTime end)? onStretch,
    bool opens = false, bool? asList, bool autofocus = false})
```

- It fills its constraints, on black. `insets` is what floating bars cover.
- `onSelect`: an item, or null for the ground. The screen shows its card for it.
- `onGroup`: a tapped group that no zoom can part. Show a list of the ids.
- `onReschedule`: an item was dropped at a new start; its length stays. Save it and pass new `data`.
  Without the callback nothing can be dragged. Moving a task later must record a postponement
  (`originalStart`, count).
- `onStretch`: an end of the selected item was dragged; it is never shorter than five minutes.
- `opens`: a tap or a long press on empty time points at it: `controller.opening`.
- A sideways finger here wins over a horizontal drag of anything beneath, such as the main screens.
- `asList`: null shows the list while a screen reader is on.
- It needs `FeedbackScope` and `MotionPolicyScope` above it, as every screen.
- Give it equal `data` when nothing changed (value equality), it then keeps its sorted index.

```dart
class TimelineController extends ChangeNotifier {   // owned and disposed by the screen
  TimelineController({String? selectedId});
  String? get selectedId; void select(String? id);   // also lets go of the opening
  TimelineOpening? get opening; void open(TimelineOpening opening);   // at, dateOnly
  TimelineLevel? get level; TimelineBand? get band;
  (DateTime, DateTime)? get visibleRange;
  void goToNow(); void goTo(DateTime instant, {TimelineLevel? level});
  void goToLevel(TimelineLevel level); void zoomBy(double factor);
  bool reveal(String id);                            // brings into view and selects
  Listenable get moves;                              // every frame of a movement
  DateTime? get leading; void lead(DateTime instant);   // the instant at the left edge, for a list
}
enum TimelineLevel { hours, day, week, month, year }
enum TimelineBand { year, month, week, day, hours }
```

It notifies about selection, opening, level and band; every frame of a movement is told by `moves`.

## Words

`TimelineStrings` takes every text as a string or a function; its doc comments give an example for
each. `test/ui/timeline/gallery/sample_strings.dart` has a full Arabic and English set to start
from; its Arabic plurals are samples only and must come from the ARB files.

## Shapes

Chosen from three treatments, `docs/screenshots/timeline/shapes.png`. A name hangs from a **pendant**:
a fine stem that bends into its line and ends in a drop of light. The time an item takes is a
**sleeve** around the thread, and what was logged runs through it. A task is a ring, a finished one a
dot, a deadline a **diamond** afloat over its moment. The selected item has two white grips.
`ItemMark` in the feature draws the same shapes in lists.

A branch ends where the task is planned, where it was finished, or runs on beside now while it is
overdue. When many are away at once their lanes move closer together; past that, overdue ones fold
into one with a count, and a postponed one without a lane says how often under its pendant.

**Nothing jumps.** Every line, name and pill is a continuous function of pan and zoom. What is drawn
is culled by its whole extent, lanes and folding never depend on what is on screen, and a name leaves
the screen with its branch. Where something runs into a name it fades out, and only then may it appear
in another place. `test/ui/timeline/continuity_test.dart` sweeps the camera to hold this.

## Keys and wheel

Left and right pan, up and down (or + and -) zoom, Page Up and Page Down, Home for now, Shift with
left or right steps through items, Escape lets go. The wheel pans; with Ctrl or ⌘ it zooms.

## The tab: `features/timeline/`

`TimelineScreen()` fills `features/slots/timeline_slot.dart`.

- `TimelineSource(app)` follows trackers, entries, sessions, lists, tasks, the agenda and the live timers
  and gives a `TimelineModel`: `data` for the widget, `model[id]` for the record behind an id
  (`LoggedItem`, `SessionItem`, `LiveItem`, `TaskItem`, `AppointmentItem`). Entries, sessions and
  occurrences are read for whole years around the view; `cover(first, last)` widens that.
- Only trackers with "show on timeline" are drawn; that is how sleep stays off it. A session that was
  logged to such a tracker is drawn once.
- `AgendaRows` turns heights of the list into instants and back. Whoever is moved leads: the list
  begins with what is at the left edge of the thread, and a scrolled list carries the thread along.
- `TimelineActions` saves what was dragged, each with an undo. A repeating appointment asks how far
  through `AppointmentActions`. Entries stay inside their logical day and never end after now.
  Stretching a task changes its estimate.
