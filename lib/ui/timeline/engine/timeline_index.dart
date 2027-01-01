import 'dart:math' as math;

import '../../../core/time/logical_day.dart';
import '../timeline_items.dart';
import 'activity_histogram.dart';
import 'branch_lanes.dart';
import 'cluster_tree.dart';

/// Milliseconds since the epoch, as the engine counts time.
double msOf(DateTime instant) => instant.millisecondsSinceEpoch.toDouble();

/// The first index in [length] items whose [key] is at least [value], by
/// binary search. The keys must be ascending.
int lowerBound(int length, double Function(int) key, double value) {
  var low = 0;
  var high = length;
  while (low < high) {
    final middle = (low + high) >> 1;
    if (key(middle) < value) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  return low;
}

/// The data sorted into what each part of the drawing needs.
///
/// Building it costs a sort; reading it per frame costs a binary search. It
/// is rebuilt when the data changes and when a task becomes overdue
/// ([isStaleAt]), not on every tick of the clock.
class TimelineIndex {
  /// Indexes [data] as seen at [nowMs].
  factory TimelineIndex(TimelineData data, double nowMs, LogicalDay logicalDay) {
    final spans = [...data.spans]..sort((a, b) => a.start.compareTo(b.start));
    var longest = 0.0;
    for (final span in spans) {
      longest = math.max(longest, (span.end == null ? nowMs : msOf(span.end!)) - msOf(span.start));
    }

    var longestPoint = 0.0;
    for (final point in data.points) {
      if (point.end == null || point.allDay) continue;
      longestPoint = math.max(longestPoint, msOf(point.end!) - msOf(point.start));
    }

    final anchors = {for (final p in data.points) p.id: anchorOf(p, logicalDay)};
    final onThread = <TimelinePoint>[];
    final branches = <BranchExtent>[];
    final overdue = <String>{};
    var nextChange = double.infinity;
    for (final point in data.points) {
      final due = overdueAt(point, logicalDay);
      final isOverdue = due <= nowMs;
      if (due > nowMs) nextChange = math.min(nextChange, due);
      final anchor = anchors[point.id]!;
      final left = branchStartOf(point, anchor);
      if (isOverdue) {
        overdue.add(point.id);
        branches.add(
          BranchExtent(
            id: point.id,
            fromMs: math.min(left, nowMs),
            toMs: nowMs,
            postponements: math.max(1, point.postponements),
            isOpen: true,
          ),
        );
        continue;
      }
      onThread.add(point);
      if (point.isTask && left < anchor) {
        branches.add(
          BranchExtent(
            id: point.id,
            fromMs: left,
            toMs: anchor,
            postponements: math.max(1, point.postponements),
          ),
        );
      }
    }
    onThread.sort((a, b) {
      final byTime = anchors[a.id]!.compareTo(anchors[b.id]!);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
    branches.sort((a, b) => a.fromMs.compareTo(b.fromMs));
    final deadlines = data.points.where((p) => p.isTask && !p.isDone && p.deadline != null).toList()
      ..sort((a, b) => a.deadline!.compareTo(b.deadline!));

    return TimelineIndex._(
      data: data,
      logicalDay: logicalDay,
      spans: spans,
      longestSpanMs: longest,
      longestPointMs: longestPoint,
      spansById: {for (final span in spans) span.id: span},
      points: {for (final p in data.points) p.id: p},
      anchors: anchors,
      onThread: onThread,
      tree: ClusterTree([for (final p in onThread) anchors[p.id]!]),
      branches: branches,
      overdue: overdue,
      deadlines: deadlines,
      activity: ActivityHistogram(spans, nowMs, logicalDay),
      nextChangeMs: nextChange,
    );
  }

  TimelineIndex._({
    required this.data,
    required this.logicalDay,
    required this.spans,
    required this.longestSpanMs,
    required this.longestPointMs,
    required this.spansById,
    required this.points,
    required this.anchors,
    required this.onThread,
    required this.tree,
    required this.branches,
    required this.overdue,
    required this.deadlines,
    required this.activity,
    required this.nextChangeMs,
  });

  /// What was indexed.
  final TimelineData data;

  /// The rule for day boundaries.
  final LogicalDay logicalDay;

  /// The logged ranges by start.
  final List<TimelineSpan> spans;

  /// The longest logged range: how far left of the screen to look.
  final double longestSpanMs;

  /// The longest task or appointment.
  final double longestPointMs;

  /// The logged ranges by id.
  final Map<String, TimelineSpan> spansById;

  /// The points by id.
  final Map<String, TimelinePoint> points;

  /// Where each point sits in time.
  final Map<String, double> anchors;

  /// The points that sit on the thread, in time order: all but the overdue.
  final List<TimelinePoint> onThread;

  /// The grouping of [onThread], index for index.
  final ClusterTree tree;

  /// Every branch, by where it leaves.
  final List<BranchExtent> branches;

  /// The ids of overdue tasks.
  final Set<String> overdue;

  /// Open tasks with a deadline, by deadline.
  final List<TimelinePoint> deadlines;

  /// Logged time per day and week.
  final ActivityHistogram activity;

  /// The next instant a task becomes overdue.
  final double nextChangeMs;

  /// Where each point is in [onThread].
  late final Map<String, int> placeOnThread = {
    for (var i = 0; i < onThread.length; i++) onThread[i].id: i,
  };

  BranchLanes? _lanes;
  (int, int)? _lanesFor;

  /// The branches' lanes when there is room for [maxLanes], and for [easyLanes]
  /// of them without moving closer together.
  BranchLanes lanes(int maxLanes, {int? easyLanes}) {
    final wanted = (maxLanes, easyLanes ?? maxLanes);
    if (_lanes == null || _lanesFor != wanted) {
      _lanes = assignBranchLanes(branches, maxLanes: maxLanes, easyLanes: easyLanes);
      _lanesFor = wanted;
    }
    return _lanes!;
  }

  /// Whether the sorting no longer holds at [nowMs].
  bool isStaleAt(double nowMs) => nowMs >= nextChangeMs;

  /// Where [point] sits: when it was done, the middle of the day when only
  /// the date matters, else its start. [at] asks for another start.
  static double anchorOf(TimelinePoint point, LogicalDay logicalDay, {DateTime? at}) {
    if (at == null && point.completedAt != null) return msOf(point.completedAt!);
    final instant = at ?? point.start;
    if (!point.allDay) return msOf(instant);
    final date = logicalDay.dateOf(instant);
    return (msOf(logicalDay.startOf(date)) + msOf(logicalDay.endOf(date))) / 2;
  }

  /// Where the branch of [point] leaves the thread for [anchor]: where it was
  /// planned before, and never before the task was there.
  static double branchStartOf(TimelinePoint point, double anchor) {
    final original = point.originalStart;
    final planned = original == null ? anchor : math.min(msOf(original), anchor);
    return point.since == null ? planned : math.max(planned, msOf(point.since!));
  }

  /// When [point] becomes overdue: infinity for one that never does.
  static double overdueAt(TimelinePoint point, LogicalDay logicalDay) {
    if (!point.isTask || point.isDone) return double.infinity;
    // One with a length is still being done until that is over.
    if (!point.allDay) return msOf(point.end ?? point.start);
    return msOf(logicalDay.endOf(logicalDay.dateOf(point.start)));
  }

  /// The first and last instant anything happens, or null when empty.
  (double, double)? get extent {
    var first = double.infinity;
    var last = double.negativeInfinity;
    void add(double ms) {
      first = math.min(first, ms);
      last = math.max(last, ms);
    }

    if (spans.isNotEmpty) {
      add(msOf(spans.first.start));
      add(msOf(spans.last.start) + longestSpanMs);
    }
    anchors.values.forEach(add);
    for (final branch in branches) {
      add(branch.fromMs);
    }
    for (final point in deadlines) {
      add(msOf(point.deadline!));
    }
    return first <= last ? (first, last) : null;
  }
}
