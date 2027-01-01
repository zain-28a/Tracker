import 'dart:math' as math;

import '../engine/branch_lanes.dart';
import '../engine/geometry.dart';
import '../engine/label_field.dart';
import '../engine/timeline_index.dart';
import '../engine/timeline_viewport.dart';
import '../timeline_strings.dart';
import 'label_memory.dart';
import 'timeline_frame.dart';
import 'timeline_metrics.dart';
import 'timeline_text.dart';

/// By which part an item is held.
enum TimelineGrip {
  /// All of it: it moves.
  whole,

  /// Its start: it grows or shrinks to the left.
  start,

  /// Its end: it grows or shrinks to the right.
  end,
}

/// A drag in progress: the item and the time it would take.
class TimelineDrag {
  /// Creates a drag of [id] to [target], held at [x] on screen.
  const TimelineDrag({
    required this.id,
    required this.target,
    required this.x,
    required this.dateOnly,
    this.end,
    this.endX,
    this.grip = TimelineGrip.whole,
    this.lift = 1,
  });

  /// The item.
  final String id;

  /// Where it would land.
  final DateTime target;

  /// Where it is drawn: on its way from one step to the next.
  final double x;

  /// Where its end would be, or null when it takes no time.
  final DateTime? end;

  /// Where the end is drawn, or null when it takes no time.
  final double? endX;

  /// By which part it is held.
  final TimelineGrip grip;

  /// Whether it moves by whole days.
  final bool dateOnly;

  /// How far it is lifted off the thread, 0 to 1.
  final double lift;
}

/// An empty moment on the thread that something could be added at.
class TimelineOpening {
  /// Creates an opening at [at].
  const TimelineOpening(this.at, {required this.dateOnly});

  /// The moment; with [dateOnly] any instant inside the logical day.
  final DateTime at;

  /// Whether only the day was meant: the view was too far away for hours.
  final bool dateOnly;

  @override
  bool operator ==(Object other) =>
      other is TimelineOpening && other.at == at && other.dateOnly == dateOnly;

  @override
  int get hashCode => Object.hash(at, dateOnly);
}

/// What the parts of the frame builder share while one frame is made.
class FrameContext {
  /// Starts a frame.
  FrameContext({
    required this.viewport,
    required this.nowMs,
    required this.index,
    required this.metrics,
    required this.strings,
    required this.measurer,
    required this.memory,
    required this.maxPxPerDay,
    this.selectedId,
    this.focus = 0,
    this.drag,
    this.pill,
    this.opening,
    this.canStretch = false,
  }) : nowX = viewport.xOf(nowMs);

  /// What is on screen.
  final TimelineViewport viewport;

  /// The present.
  final double nowMs;

  /// The present on screen.
  final double nowX;

  /// The data.
  final TimelineIndex index;

  /// Where everything stands.
  final TimelineMetrics metrics;

  /// The words.
  final TimelineStrings strings;

  /// Measures text.
  final TimelineTextMeasurer measurer;

  /// The last frame's labels.
  final LabelMemory memory;

  /// The closest zoom there is.
  final double maxPxPerDay;

  /// The selected item, or the one that has just been let go of.
  final String? selectedId;

  /// How far the selection has taken over, 0 to 1.
  final double focus;

  /// The drag in progress.
  final TimelineDrag? drag;

  /// Where the pill that returns to now covers the axis, if it does.
  final Box? pill;

  /// Whether the ends of the selected item can be dragged.
  final bool canStretch;

  /// The empty moment the user pointed at, if any.
  final TimelineOpening? opening;

  /// What is above the thread.
  final LabelField above = LabelField();

  /// What is between the thread and the first row of pendants.
  final LabelField below = LabelField();

  /// The result.
  final TimelineFrame frame = TimelineFrame();

  /// The place for [text] about [x] in the row that is kept free of lines. It
  /// stays whole while [x] is on screen and leaves with it.
  Box captionBox(TimelineText text, double x) {
    final width = measurer.widthOf(text);
    final height = measurer.heightOf(text.role);
    final inView = (x - width / 2).clamp(8.0, math.max(8.0, viewport.width - width - 8));
    final left = inView.clamp(x - width - 8, x + 8);
    return Box.at(left.toDouble(), metrics.captionY - height / 2, width, height);
  }

  /// The height of [lane] above the thread.
  double laneY(int lane) => metrics.laneY(lane, count: lanes.count);

  /// The lanes of the branches.
  late final BranchLanes lanes = index.lanes(metrics.maxLanes, easyLanes: metrics.easyLanes);

  /// Whether any of [box] is on screen.
  bool isInView(Box box) => box.right > 0 && box.left < viewport.width;

  /// The owner in [above] of what only a selection brings: the thread to the
  /// deadline, its pill and the caption.
  static const String selectionOwner = 'selection';

  /// How far a selection has pushed aside what is in its way, 0 to 1.
  double get _selectionArrived => smoothRamp(focus, 0, 0.6);

  /// The clearance in [above] that decides whether a label has a place in [box].
  /// What a selection brings does not count until it is there.
  double roomIn(Box box, {Object? owner}) =>
      above.clearance(box, owner: owner, ignoring: _selectionArrived < 1 ? selectionOwner : null);

  /// How visible a label above the thread is in [box], where [roomIn] is [room].
  /// What a selection covers leaves as it arrives.
  double visibilityOf(Box box, double room, {Object? owner}) {
    final before = LabelField.opacityFor(room);
    final arrived = _selectionArrived;
    if (before <= 0 || arrived <= 0 || arrived >= 1) return before;
    return mix(before, LabelField.opacityFor(above.clearance(box, owner: owner)), arrived);
  }

  /// Whether [id] is the selected item and still holds the selection.
  bool isSelected(String? id) => id != null && id == selectedId && focus > 0;

  /// The dimming of [id]: everything but the selected item steps back.
  double presence(String? id) => id != null && id == selectedId ? 1 : 1 - 0.66 * focus;

  /// The dimming of [id] while a drag is on.
  double dragPresence(String id) => drag == null
      ? 1
      : drag!.id == id
      ? 1 - 0.75 * drag!.lift
      : 1 - 0.5 * drag!.lift;
}
