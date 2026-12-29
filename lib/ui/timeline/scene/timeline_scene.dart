import 'dart:math' as math;

import '../../../core/time/logical_day.dart';
import '../engine/geometry.dart';
import '../engine/timeline_index.dart';
import '../engine/timeline_viewport.dart';
import '../timeline_items.dart';
import '../timeline_strings.dart';
import 'frame_builder.dart';
import 'frame_context.dart';
import 'label_memory.dart';
import 'timeline_frame.dart';
import 'timeline_metrics.dart';
import 'timeline_text.dart';

/// Holds what lives between frames (the sorted data, measured widths, the
/// last places of labels) and makes the next frame from it.
class TimelineScene {
  /// Creates a scene over [data].
  TimelineScene({required this._data, required this._logicalDay, required this.strings});

  /// The words.
  TimelineStrings strings;

  /// Remembers labels from frame to frame.
  final LabelMemory memory = LabelMemory();

  final FrameBuilder _builder = FrameBuilder();
  TimelineData _data;
  LogicalDay _logicalDay;
  TimelineIndex? _index;
  double _indexedAt = 0;

  /// The last frame made, for hit testing.
  TimelineFrame? frame;

  /// Replaces the data. Does nothing when it is equal.
  void update(TimelineData data, LogicalDay logicalDay) {
    if (data == _data && logicalDay.startHour == _logicalDay.startHour) return;
    _data = data;
    _logicalDay = logicalDay;
    _index = null;
  }

  /// Forgets measured text, after a change of language or text size.
  void resetText() {
    _builder.reset();
    memory.reset();
  }

  /// The sorted data as of [nowMs].
  TimelineIndex index(double nowMs) {
    final current = _index;
    // A running range grows; a minute's growth is not worth a sort.
    final isOld = nowMs - _indexedAt > 60000 && _data.spans.any((span) => span.end == null);
    if (current != null && !current.isStaleAt(nowMs) && !isOld && nowMs >= _indexedAt) {
      return current;
    }
    _indexedAt = nowMs;
    return _index = TimelineIndex(_data, nowMs, _logicalDay);
  }

  /// Makes the frame for [viewport].
  TimelineFrame build({
    required TimelineViewport viewport,
    required double nowMs,
    required TimelineMetrics metrics,
    required TimelineTextMeasurer measurer,
    required double maxPxPerDay,
    required double seconds,
    String? selectedId,
    double focus = 0,
    TimelineDrag? drag,
    Box? pill,
    TimelineOpening? opening,
    bool canStretch = false,
  }) {
    final context = FrameContext(
      viewport: viewport,
      nowMs: nowMs,
      index: index(nowMs),
      metrics: metrics,
      strings: strings,
      measurer: measurer,
      memory: memory,
      maxPxPerDay: maxPxPerDay,
      selectedId: selectedId,
      focus: focus,
      drag: drag,
      pill: pill,
      opening: opening,
      canStretch: canStretch,
    );
    return frame = _builder.build(context, seconds: seconds);
  }

  /// The end of the selected item that a finger at ([x], [y]) takes hold of, or
  /// null. The nearer one wins; the middle of the item stays free.
  (String, TimelineGrip, double)? gripAt(double x, double y, double threadY) {
    final handles = frame?.handles;
    if (handles == null || handles.opacity < 0.5 || (y - threadY).abs() > 28) return null;
    const outside = 26.0;
    final inside = math.min(18.0, (handles.right - handles.left) / 3);
    if (x >= handles.left - outside && x <= handles.left + inside) {
      return (handles.id, TimelineGrip.start, handles.left);
    }
    if (x >= handles.right - inside && x <= handles.right + outside) {
      return (handles.id, TimelineGrip.end, handles.right);
    }
    return null;
  }

  /// What a tap at ([x], [y]) means, or null for the ground. Targets reach
  /// [slop] pixels beyond what is drawn; the nearest wins.
  TimelineTarget? targetAt(double x, double y, {double slop = 20}) {
    TimelineTarget? best;
    var bestScore = double.infinity;
    for (final target in frame?.targets ?? const <TimelineTarget>[]) {
      final distance = target.box.distanceToPoint(x, y);
      if (distance > slop) continue;
      final score = distance * 4 - target.priority;
      if (score < bestScore) {
        bestScore = score;
        best = target;
      }
    }
    return best;
  }
}
