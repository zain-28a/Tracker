# Contracts: timeline

The branching timeline. Everything is exported by `lib/ui/timeline/timeline.dart`; how it works
inside is in `lib/ui/timeline/README.md`.

## Input

```dart
class TimelineSpan {                      // a logged range, a coloured section of the thread
  const TimelineSpan({required String id, required String title, required Color color,
      required DateTime start, DateTime? end});            // no end: still running
}
enum TimelinePointKind { task, appointment }
class TimelinePoint {
  const TimelinePoint({required String id, required String title, required TimelinePointKind kind,
      required DateTime start, DateTime? end, bool allDay = false, Color? color,
      DateTime? originalStart, int postponements = 0, DateTime? deadline, DateTime? completedAt});
}
class TimelineData { const TimelineData({List<TimelineSpan> spans, List<TimelinePoint> points}); }
```

- Ids are unique across spans and points. All times are local. Order does not matter.
- Pass only spans of trackers with "show on timeline" on.
- `start` of a task is its work date now, `originalStart` the first one it had. Leave tasks without
  a work date out.
- `allDay` for a date without a time: any instant inside that logical day.
- Repeating items: pass the occurrences of the range you want, each with its own id.
- A task is overdue, and its branch open, once `start` (or its whole day) has passed and
  `completedAt` is null.

## Widget

```dart
TimelineView({required TimelineData data, required TimelineStrings strings, required Clock clock,
    LogicalDay logicalDay, TimelineController? controller, TimelineLevel initialLevel = day,
    EdgeInsets insets, ValueChanged<String?>? onSelect, ValueChanged<List<String>>? onGroup,
    void Function(String id, DateTime start)? onReschedule, bool? asList, bool autofocus = false})
```

- It fills its constraints, on black. `insets` is what floating bars cover.
- `onSelect`: an item, or null for the ground. The screen shows its card for it.
- `onGroup`: a tapped group that no zoom can part. Show a list of the ids.
- `onReschedule`: a task was dropped. Save it and pass new `data`. Without the callback nothing can
  be dragged. Moving a task later must record a postponement (`originalStart`, count).
- `asList`: null shows the list while a screen reader is on.
- It needs `FeedbackScope` and `MotionPolicyScope` above it, as every screen.
- Give it equal `data` when nothing changed (value equality), it then keeps its sorted index.

```dart
class TimelineController extends ChangeNotifier {   // owned and disposed by the screen
  TimelineController({String? selectedId});
  String? get selectedId; void select(String? id);
  TimelineLevel? get level; TimelineBand? get band;
  (DateTime, DateTime)? get visibleRange;
  void goToNow(); void goTo(DateTime instant, {TimelineLevel? level});
  void goToLevel(TimelineLevel level); void zoomBy(double factor);
  bool reveal(String id);                            // brings into view and selects
}
enum TimelineLevel { hours, day, week, month, year }
enum TimelineBand { year, month, week, day, hours }
```

It notifies about selection, level and band, not about every frame of a movement.

## Words

`TimelineStrings` takes every text as a string or a function; its doc comments give an example for
each. `test/ui/timeline/gallery/sample_strings.dart` has a full Arabic and English set to start
from; its Arabic plurals are samples only and must come from the ARB files.

## Keys and wheel

Left and right pan, up and down (or + and -) zoom, Page Up and Page Down, Home for now, Shift with
left or right steps through items, Escape lets go. The wheel pans; with Ctrl or ⌘ it zooms.
