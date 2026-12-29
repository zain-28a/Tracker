import 'dart:ui' show Color;

import '../engine/geometry.dart';
import 'timeline_text.dart';

/// A label with its place. [box] is where the text goes, before any padding.
class PlacedLabel {
  /// Creates a placed label.
  const PlacedLabel(this.text, this.box, this.opacity, {this.ownerId});

  /// What it says.
  final TimelineText text;

  /// Where it goes.
  final Box box;

  /// How visible it is.
  final double opacity;

  /// The item it names, or null on the axis.
  final String? ownerId;
}

/// A short vertical mark of the axis.
class AxisMark {
  /// Creates a mark. [strength] is its opacity.
  const AxisMark(this.x, this.strength, {required this.isBoundary});

  /// Its position.
  final double x;

  /// Its opacity.
  final double strength;

  /// Whether a day, month or year named in the heading starts here.
  final bool isBoundary;
}

/// A logged range on the thread.
class SpanShape {
  /// Creates a section from [left] to [right].
  const SpanShape(
    this.id,
    this.left,
    this.right,
    this.color,
    this.opacity, {
    this.isSelected = false,
  });

  /// The span.
  final String id;

  /// Its ends.
  final double left, right;

  /// Its tracker's colour.
  final Color color;

  /// Its opacity.
  final double opacity;

  /// Whether it is the selected item.
  final bool isSelected;
}

/// Logged time per day or week, as a bar around the thread.
class BarShape {
  /// Creates a bar; [parts] are colours and half heights, centre outward.
  const BarShape(this.left, this.right, this.parts, this.opacity);

  /// Its sides.
  final double left, right;

  /// Each colour with how far it reaches from the thread, ascending.
  final List<(Color, double)> parts;

  /// Its opacity.
  final double opacity;
}

/// What a bead on the thread stands for.
enum BeadKind {
  /// An open task.
  task,

  /// A completed task.
  done,

  /// An appointment.
  appointment,

  /// A deadline without a work date.
  deadline,

  /// Something logged that took no time.
  log,

  /// Several items.
  group,
}

/// A mark on the thread, or the tip of an overdue branch.
class BeadShape {
  /// Creates a bead.
  const BeadShape({
    required this.kind,
    required this.x,
    required this.y,
    required this.color,
    required this.opacity,
    required this.isPast,
    this.id,
    this.count = 1,
    this.isSelected = false,
  });

  /// What it stands for.
  final BeadKind kind;

  /// Its centre.
  final double x, y;

  /// The item's colour; white for a group.
  final Color color;

  /// Its opacity.
  final double opacity;

  /// Whether it is left of now.
  final bool isPast;

  /// The item, or null for a group.
  final String? id;

  /// How many items it holds.
  final int count;

  /// Whether it is, or holds, the selected item.
  final bool isSelected;
}

/// A branch above the thread.
class BranchShape {
  /// Creates a branch.
  const BranchShape({
    required this.id,
    required this.curve,
    required this.color,
    required this.opacity,
    required this.isOpen,
    this.isDone = false,
    this.isSelected = false,
  });

  /// The task, or null for several folded into one.
  final String? id;

  /// Its shape.
  final BranchCurve curve;

  /// The task's colour.
  final Color color;

  /// Its opacity.
  final double opacity;

  /// Whether it runs on past now, open-ended.
  final bool isOpen;

  /// Whether the task is completed: drawn quieter.
  final bool isDone;

  /// Whether it is the selected task's.
  final bool isSelected;
}

/// A deadline on the thread.
class DeadlineShape {
  /// Creates a deadline mark.
  const DeadlineShape(this.id, this.x, this.color, this.opacity, {this.isSelected = false});

  /// The task.
  final String id;

  /// Its position.
  final double x;

  /// The task's colour.
  final Color color;

  /// Its opacity.
  final double opacity;

  /// Whether it is the selected task's.
  final bool isSelected;
}

/// The time an item takes, as a sleeve around the thread. What was logged runs
/// through it.
class BlockShape {
  /// Creates a sleeve from [left] to [right].
  const BlockShape(
    this.id,
    this.left,
    this.right,
    this.color,
    this.opacity, {
    required this.isPast,
    this.isSelected = false,
  });

  /// The item.
  final String id;

  /// Its ends.
  final double left, right;

  /// The item's colour.
  final Color color;

  /// Its opacity.
  final double opacity;

  /// Whether it is over.
  final bool isPast;

  /// Whether it is the selected item.
  final bool isSelected;
}

/// Where the ends of the selected item can be taken hold of.
class HandleShape {
  /// Creates the two handles of [id].
  const HandleShape(this.id, this.left, this.right, this.color, this.opacity);

  /// The item.
  final String id;

  /// The two ends.
  final double left, right;

  /// The item's colour.
  final Color color;

  /// Their opacity.
  final double opacity;
}

/// A label under the thread with the stem it hangs from.
class PendantShape {
  /// Creates a pendant.
  const PendantShape({
    required this.id,
    required this.stemX,
    required this.top,
    required this.bottom,
    required this.jointY,
    required this.side,
    required this.color,
    required this.opacity,
    required this.showsStem,
  });

  /// The item.
  final String id;

  /// Where the stem leaves the thread.
  final double stemX;

  /// The top and bottom of the row.
  final double top, bottom;

  /// The middle of the title, where the stem ends.
  final double jointY;

  /// Which way the stem bends to its text: 1 right, -1 left.
  final double side;

  /// The item's colour.
  final Color color;

  /// Its opacity.
  final double opacity;

  /// Whether the stem is on screen.
  final bool showsStem;
}

/// The thread from the selected task to its deadline.
class DeadlineThread {
  /// Creates a thread along [curve].
  const DeadlineThread(this.curve, this.color, this.opacity, this.label, this.labelBox);

  /// Its path, from the task to the mark.
  final CurveSegment curve;

  /// The task's colour.
  final Color color;

  /// Its opacity.
  final double opacity;

  /// The time left.
  final TimelineText label;

  /// Where the time left goes, padding included.
  final Box labelBox;
}

/// An empty moment the user pointed at.
class OpeningShape {
  /// Creates the mark at [x].
  const OpeningShape(this.x, this.label, this.labelBox);

  /// Its place on the thread.
  final double x;

  /// The moment in words.
  final TimelineText label;

  /// Where the words go, padding included.
  final Box labelBox;
}

/// An item that is being moved or stretched.
class DragShape {
  /// Creates the picture of a drag.
  const DragShape(
    this.curve,
    this.x,
    this.y,
    this.color,
    this.label,
    this.labelBox, {
    this.endX,
    this.isRing = true,
    this.lift = 1,
  });

  /// The branch it is about to make, or null while it has not moved.
  final BranchCurve? curve;

  /// Where the item starts, and its height.
  final double x, y;

  /// Where it ends, or null when it takes no time.
  final double? endX;

  /// Whether it is a task, whose mark is a ring.
  final bool isRing;

  /// How far it is lifted, 0 to 1.
  final double lift;

  /// The item's colour.
  final Color color;

  /// The new time.
  final TimelineText label;

  /// Where the new time goes, padding included.
  final Box labelBox;
}

/// Something that reacts to a tap.
class TimelineTarget {
  /// Creates a target for [ids].
  const TimelineTarget(this.ids, this.box, {this.canPart = false, this.priority = 0});

  /// The items it stands for: one, or the members of a group.
  final List<String> ids;

  /// Where it is. Taps nearby count as well.
  final Box box;

  /// Whether zooming in takes the group apart.
  final bool canPart;

  /// Wins over a lower one at the same distance.
  final int priority;
}

/// Everything one frame draws, in screen coordinates, with the promise that
/// no label is crossed by a line or by another label.
class TimelineFrame {
  /// The chip over now on the axis, or null when now is off screen.
  PlacedLabel? nowChip;

  /// Where now is; may be off screen.
  double nowX = 0;

  /// Marks of the axis.
  final List<AxisMark> marks = [];

  /// Small graduations on the thread ahead.
  final List<AxisMark> graduations = [];

  /// Labels and headings of the axis.
  final List<PlacedLabel> axis = [];

  /// Logged ranges.
  final List<SpanShape> spans = [];

  /// Logged time per day or week.
  final List<BarShape> bars = [];

  /// Branches, inner lanes last.
  final List<BranchShape> branches = [];

  /// Deadline marks.
  final List<DeadlineShape> deadlines = [];

  /// Beads on the thread and tips of branches.
  final List<BeadShape> beads = [];

  /// The time items take.
  final List<BlockShape> blocks = [];

  /// The ends of the selected item, when they can be dragged.
  HandleShape? handles;

  /// Pendants under the thread.
  final List<PendantShape> pendants = [];

  /// All labels off the axis.
  final List<PlacedLabel> labels = [];

  /// The thread to the selected task's deadline.
  DeadlineThread? deadlineThread;

  /// The empty moment pointed at.
  OpeningShape? opening;

  /// The item being dragged.
  DragShape? drag;

  /// What can be tapped.
  final List<TimelineTarget> targets = [];

  /// Where the selected item is, or null when it is off screen.
  (double, double)? selectedAt;
}
