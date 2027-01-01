import 'dart:math' as math;

import '../engine/geometry.dart';
import '../engine/label_field.dart';
import '../engine/timeline_index.dart';
import '../engine/timeline_viewport.dart';
import '../timeline_colors.dart';
import 'frame_context.dart';
import 'timeline_frame.dart';
import 'timeline_text.dart';

/// Lays out the thread itself: logged ranges, or bars of logged time when it
/// is far away, and deadline marks.
class ThreadBuilder {
  /// Creates the builder; it holds no state.
  const ThreadBuilder();

  /// Hours a day that fill a bar to its full reach.
  static const double _fullHours = 9;

  /// How far the light of a logged range reaches beyond its ends.
  static const double _glow = 24;

  /// How long the caption of a deadline may be, and how far from its mark it is.
  static const double _maxCaption = 150, _captionInset = 11;

  /// Adds logged ranges and bars.
  void buildActivity(FrameContext c) {
    final ppd = c.viewport.pxPerDay;
    final sections = smoothRamp(ppd, 74, 120);
    if (sections > 0) _addSpans(c, sections);
    if (sections < 1) {
      final daily = smoothRamp(ppd, 3, 4.6);
      if (daily > 0) _addBars(c, weekly: false, opacity: (1 - sections) * daily);
      if (daily < 1) _addBars(c, weekly: true, opacity: 1 - daily);
    }
  }

  void _addSpans(FrameContext c, double weight) {
    final spans = c.index.spans;
    final from = lowerBound(
      spans.length,
      (i) => msOf(spans[i].start),
      c.viewport.msAt(-_glow) - c.index.longestSpanMs,
    );
    final endMs = c.viewport.msAt(c.viewport.width + _glow);
    for (var i = from; i < spans.length; i++) {
      final span = spans[i];
      final startMs = msOf(span.start);
      if (startMs > endMs) break;
      final left = c.viewport.xOf(startMs);
      final right = c.viewport.xOf(span.end == null ? c.nowMs : msOf(span.end!));
      if (right < -_glow) continue;
      final opacity = weight * c.presence(span.id) * c.dragPresence(span.id);
      c.frame.spans.add(
        SpanShape(
          span.id,
          left,
          math.max(right, left + 2),
          span.color,
          opacity,
          isSelected: c.isSelected(span.id),
        ),
      );
      if (c.isSelected(span.id)) {
        c.frame.selectedAt = ((left + right) / 2, c.metrics.threadY);
        if (c.canStretch && span.bounds != null && right - left >= 30 && c.drag == null) {
          c.frame.handles = HandleShape(span.id, left, right, span.color, c.focus * weight);
        }
      }
      c.frame.targets.add(
        TimelineTarget([span.id], Box(left, c.metrics.threadY - 9, right, c.metrics.threadY + 9)),
      );
    }
  }

  void _addBars(FrameContext c, {required bool weekly, required double opacity}) {
    final buckets = weekly ? c.index.activity.weeks : c.index.activity.days;
    final reach = c.metrics.barReach;
    final from = lowerBound(buckets.length, (i) => buckets[i].endMs, c.viewport.startMs);
    for (var i = from; i < buckets.length; i++) {
      final bucket = buckets[i];
      if (bucket.startMs > c.viewport.endMs) break;
      final left = c.viewport.xOf(bucket.startMs);
      // The present day or week stops at now: time ahead is never drawn lit.
      final right = c.viewport.xOf(math.min(bucket.endMs, c.nowMs));
      final gap = math.min((right - left) * 0.22, 7.0);
      if (right - left < 0.5) continue;
      final total = bucket.hoursPerDay;
      final height = reach * math.sqrt((total / _fullHours).clamp(0.0, 1.0));
      var filled = 0.0;
      final parts = [
        for (final MapEntry(key: color, value: ms) in bucket.byColor.entries)
          (color, height * ((filled += ms) / bucket.totalMs)),
      ];
      c.frame.bars.add(
        BarShape(left + gap / 2, right - gap / 2, parts, opacity * c.presence(null)),
      );
    }
  }

  /// Adds the names under logged ranges, wherever they fit.
  void buildSpanLabels(FrameContext c) {
    final height = c.measurer.heightOf(TimelineTextRole.span);
    final top = c.metrics.threadY + 15;
    // Ranges may lie over each other. Names that are there go first, and a new
    // one needs more room to come than an old one to stay; otherwise two that
    // compete for a place would take turns.
    final shown = <(SpanShape, TimelineText, TimelineText, bool)>[];
    final fresh = <(SpanShape, TimelineText, TimelineText, bool)>[];
    (double, double) visible(SpanShape shape) =>
        (math.max(shape.left, 10.0), math.min(shape.right, c.viewport.width - 10));
    for (final shape in c.frame.spans) {
      final span = c.index.spansById[shape.id]!;
      final end = span.end ?? DateTime.fromMillisecondsSinceEpoch(c.nowMs.round());
      final full = TimelineText(
        TimelineTextRole.span,
        span.title,
        secondary: c.strings.duration(end.difference(span.start)),
        color: span.color,
      );
      final short = TimelineText(TimelineTextRole.span, span.title, color: span.color);
      final (left, right) = visible(shape);
      // The long form has faded before the short one comes, and that one before
      // the range is too narrow for it. Each comes as a name of its own.
      final isFull = shape.isSelected || right - left - c.measurer.widthOf(full) > 3;
      final isShown = shape.isSelected || c.memory.slotOf(shape.id) == (isFull ? 0 : 1);
      (isShown ? shown : fresh).add((shape, full, short, isFull));
    }
    for (final (index, (shape, full, short, isFull)) in [...shown, ...fresh].indexed) {
      final (left, right) = visible(shape);
      final room = right - left - c.measurer.widthOf(full);
      final text = isFull ? full : short;
      final width = c.measurer.widthOf(text);
      final fits = isFull
          ? mix(smoothRamp(room, 3, 6), 1, shape.isSelected ? c.focus : 0)
          : smoothRamp(room, 3, 0) * smoothRamp(right - left - width, 0, 3);
      if (fits <= 0) continue;
      final middle = (left + right - width) / 2;
      final x = shape.isSelected
          // Whole while its range is on screen, and gone with it.
          ? middle
                .clamp(8.0, math.max(8.0, c.viewport.width - width - 8))
                .clamp(
                  math.min(shape.left, shape.right - width),
                  math.max(shape.left, shape.right - width),
                )
          : middle;
      final box = Box.at(x.toDouble(), top, width, height);
      final clearance = c.below.clearance(box);
      if (clearance <= (index < shown.length ? LabelField.gone : LabelField.arrival)) continue;
      final opacity =
          shape.opacity *
          LabelField.opacityFor(clearance) *
          fits *
          c.memory.show(shape.id, isFull ? 0 : 1);
      c.below.place(box);
      c.frame.labels.add(PlacedLabel(text, box, opacity, ownerId: shape.id));
    }
  }

  /// Adds deadline marks, also those of which only the caption is on screen.
  void buildDeadlines(FrameContext c) {
    final marks = c.index.deadlines;
    final from = lowerBound(
      marks.length,
      (i) => msOf(marks[i].deadline!),
      c.viewport.msAt(-_captionInset - _maxCaption),
    );
    final y = c.metrics.threadY;
    for (var i = from; i < marks.length; i++) {
      final point = marks[i];
      final x = c.viewport.xOf(msOf(point.deadline!));
      if (x > c.viewport.width + _glow) break;
      c.frame.deadlines.add(
        DeadlineShape(
          point.id,
          x,
          point.color ?? TimelineColors.neutral,
          c.presence(point.id) * c.dragPresence(point.id),
          isSelected: c.isSelected(point.id),
        ),
      );
      final box = Box(x - 7, y - 25, x + 7, y + 4);
      c.above.addBox(box, owner: 'deadline:${point.id}');
      c.below.addBox(Box(x - 2, y, x + 2, y + 4));
      c.frame.targets.add(TimelineTarget([point.id], box, priority: 2));
    }
  }

  /// Adds captions over deadline marks where nothing else needs the room.
  void buildDeadlineLabels(FrameContext c) {
    final detail = smoothRamp(c.viewport.pxPerDay, 32, 38);
    if (detail <= 0) return;
    final height = c.measurer.heightOf(TimelineTextRole.meta);
    bool isShown(DeadlineShape mark) => c.memory.slotOf('deadline:${mark.id}') != null;
    for (final mark in [
      ...c.frame.deadlines.where(isShown),
      ...c.frame.deadlines.where((mark) => !isShown(mark)),
    ]) {
      final point = c.index.points[mark.id]!;
      final text = TimelineText(
        TimelineTextRole.meta,
        c.strings.deadlineOf(point),
        maxWidth: _maxCaption,
      );
      final width = c.measurer.widthOf(text);
      final id = 'deadline:${point.id}';
      final box = Box.at(
        mark.x + _captionInset,
        c.metrics.threadY - 17 - height / 2,
        width,
        height,
      );
      final clearance = c.roomIn(box, owner: id);
      if (clearance <= (isShown(mark) ? LabelField.gone : LabelField.arrival)) continue;
      final opacity =
          mark.opacity *
          detail *
          c.visibilityOf(box, clearance, owner: id) *
          c.memory.show(id, 0) *
          // The selected task's mark is named by its thread.
          (mark.isSelected ? 1 - c.focus : 1);
      if (opacity <= 0) continue;
      c.above.place(box);
      if (c.isInView(box)) {
        c.frame.labels.add(PlacedLabel(text, box, opacity, ownerId: point.id));
      }
    }
  }
}
