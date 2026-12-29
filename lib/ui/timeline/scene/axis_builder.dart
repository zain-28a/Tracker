import 'dart:math' as math;

import '../engine/axis_ticks.dart';
import '../engine/geometry.dart';
import '../engine/timeline_viewport.dart';
import 'frame_context.dart';
import 'timeline_frame.dart';
import 'timeline_text.dart';

/// Lays out the axis: a heading that names the day, month or year on screen
/// and sticks to the left edge, and a row of finer labels under it.
///
/// Which labels show is decided by measuring them: a unit appears as soon as
/// its widest label fits its spacing, and fades with the zoom itself, so the
/// fingers drive the change. Labels of one unit are never thinned out one by
/// one.
class AxisBuilder {
  /// Keeps measured widths between frames.
  AxisBuilder();

  final Map<(TimelineUnit, bool), double> _widths = {};

  /// The space at the left edge and between headings.
  static const double _margin = 18;

  /// Forgets measured widths, after a change of language or text size.
  void reset() => _widths.clear();

  /// Adds the axis to the frame.
  void build(FrameContext c) {
    final ppd = c.viewport.pxPerDay;
    final clock = smoothRamp(ppd, 120, 176);
    final months = smoothRamp(ppd, 5.4, 4);
    final days = math.max(0.0, 1 - clock - months);

    _addNowChip(c);
    if (clock > 0) {
      _addClock(c, clock);
      _addHeadings(c, TimelineUnit.day, clock);
    }
    if (days > 0) {
      _addDays(c, days);
      _addHeadings(c, TimelineUnit.month, days);
    }
    if (months > 0) {
      _addMonths(c, months);
      _addHeadings(c, TimelineUnit.year, months);
    }
    _addGraduations(c);
  }

  void _addNowChip(FrameContext c) {
    c.frame.nowX = c.nowX;
    final now = DateTime.fromMillisecondsSinceEpoch(c.nowMs.round());
    final text = TimelineText(TimelineTextRole.chip, c.strings.now(now));
    final width = c.measurer.widthOf(text) + 16;
    if (c.nowX < -width / 2 || c.nowX > c.viewport.width + width / 2) return;
    final height = c.measurer.heightOf(TimelineTextRole.chip) + 5;
    c.frame.nowChip = PlacedLabel(
      text,
      Box.at(c.nowX - width / 2, c.metrics.axisY - height / 2, width, height),
      1,
    );
  }

  void _addClock(FrameContext c, double weight) {
    const units = [
      TimelineUnit.hour12,
      TimelineUnit.hour6,
      TimelineUnit.hour3,
      TimelineUnit.hour,
      TimelineUnit.minute30,
    ];
    final strengths = {for (final unit in units) unit: _strength(c, unit)};
    var finest = TimelineUnit.hour12;
    for (final unit in units) {
      if (strengths[unit]! > 0) finest = unit;
    }
    // Marks run one unit finer than the labels.
    final marked = TimelineUnit.values[math.min(finest.index + 1, TimelineUnit.minute15.index)];
    for (final tick in _ticks(c, marked)) {
      final x = c.viewport.xOf(tick.ms);
      final strength = tick.unit == TimelineUnit.minute15 ? 0.0 : strengths[tick.unit] ?? 0.0;
      c.frame.marks.add(AxisMark(x, weight * (0.35 + 0.65 * strength), isBoundary: false));
      if (strength > 0) {
        _label(c, _text(c, tick.unit, tick.date, compact: false), x, weight * strength);
      }
    }
  }

  void _addDays(FrameContext c, double weight) {
    final full = _strength(c, TimelineUnit.day);
    final compact = _strength(c, TimelineUnit.day, compact: true);
    final weekly = _strength(c, TimelineUnit.week, compact: true);
    if (c.viewport.pxPerDay > 7) {
      for (final tick in _ticks(c, TimelineUnit.day)) {
        final strength = smoothRamp(c.viewport.pxPerDay, 7, 16);
        c.frame.marks.add(
          AxisMark(c.viewport.xOf(tick.ms), weight * strength * 0.5, isBoundary: false),
        );
        final x = c.viewport.xOf((tick.ms + tick.endMs) / 2);
        // The shorter form leaves before the longer one arrives.
        final shown = compact * (1 - smoothRamp(full, 0, 0.4));
        if (full > 0.4) {
          final text = _text(c, TimelineUnit.day, tick.date, compact: false);
          _label(c, text, x, weight * smoothRamp(full, 0.4, 1));
        }
        if (shown > 0) {
          _label(c, _text(c, TimelineUnit.day, tick.date, compact: true), x, weight * shown);
        }
      }
    }
    final rest = weekly * (1 - compact);
    for (final tick in _ticks(c, TimelineUnit.week)) {
      c.frame.marks.add(AxisMark(c.viewport.xOf(tick.ms), weight, isBoundary: false));
      if (rest <= 0) continue;
      // Over the first day, exactly where the day's own number will be.
      final x = c.viewport.xOf(tick.ms + kMsPerDay / 2);
      _label(c, _text(c, TimelineUnit.day, tick.date, compact: true), x, weight * rest);
    }
  }

  void _addMonths(FrameContext c, double weight) {
    final monthly = _strength(c, TimelineUnit.month);
    for (final tick in _ticks(c, TimelineUnit.month)) {
      final opensQuarter = (tick.date.month - 1) % 3 == 0;
      final strength = opensQuarter ? 1.0 : monthly;
      final from = c.viewport.xOf(tick.ms);
      c.frame.marks.add(AxisMark(from, weight * (0.4 + 0.6 * strength), isBoundary: false));
      if (strength <= 0) continue;
      final text = _text(c, TimelineUnit.month, tick.date, compact: true);
      _label(c, text, (from + c.viewport.xOf(tick.endMs)) / 2, weight * strength);
    }
  }

  void _addHeadings(FrameContext c, TimelineUnit unit, double weight) {
    for (final tick in _ticks(c, unit)) {
      final from = c.viewport.xOf(tick.ms);
      final to = c.viewport.xOf(tick.endMs);
      if (from > 0 && from < c.viewport.width) {
        c.frame.marks.add(AxisMark(from, weight, isBoundary: true));
      }
      final text = TimelineText(TimelineTextRole.context, c.strings.axisContext(unit, tick.date));
      final width = c.measurer.widthOf(text);
      // Sticks to the edge until the next one pushes it out.
      final x = math.min(math.max(from + 10, _margin), to - width - 14);
      if (x + width < 0 || x > c.viewport.width) continue;
      final room = smoothRamp(to - from - width, 24, 40);
      final height = c.measurer.heightOf(TimelineTextRole.context);
      if (room > 0 && x >= from) {
        c.frame.axis.add(
          PlacedLabel(
            text,
            Box.at(x, c.metrics.contextY - height / 2, width, height),
            weight * room,
          ),
        );
      }
    }
  }

  /// Ticks on the thread ahead, so that the plan reads as something still to
  /// be filled in.
  void _addGraduations(FrameContext c) {
    const candidates = [
      TimelineUnit.minute15,
      TimelineUnit.hour,
      TimelineUnit.hour6,
      TimelineUnit.day,
      TimelineUnit.week,
      TimelineUnit.month,
    ];
    if (c.nowX > c.viewport.width) return;
    for (final unit in candidates) {
      final spacing = unit.days * c.viewport.pxPerDay;
      if (spacing < 11) continue;
      final strength = smoothRamp(spacing, 11, 20);
      for (final tick in _ticks(c, unit)) {
        if (tick.ms <= c.nowMs) continue;
        final x = c.viewport.xOf(tick.ms);
        c.frame.graduations.add(AxisMark(x, strength, isBoundary: tick.unit != unit));
      }
      return;
    }
  }

  List<AxisTick> _ticks(FrameContext c, TimelineUnit unit) =>
      AxisTicks(c.index.logicalDay).of(unit, c.viewport.startMs, c.viewport.endMs);

  TimelineText _text(FrameContext c, TimelineUnit unit, DateTime date, {required bool compact}) =>
      TimelineText(TimelineTextRole.axis, c.strings.axisLabel(unit, date, compact: compact));

  void _label(FrameContext c, TimelineText text, double centerX, double opacity) {
    if (opacity <= 0.01) return;
    final width = c.measurer.widthOf(text);
    if (centerX + width / 2 < 0 || centerX - width / 2 > c.viewport.width) return;
    final height = c.measurer.heightOf(TimelineTextRole.axis);
    final box = Box.at(centerX - width / 2, c.metrics.axisY - height / 2, width, height);
    final chip = c.frame.nowChip?.box ?? c.pill;
    final clear = chip == null ? 1.0 : smoothRamp(box.distanceTo(chip), 3, 12);
    if (clear > 0) c.frame.axis.add(PlacedLabel(text, box, opacity * clear));
  }

  /// How well the labels of [unit] fit: 0 when they would touch, 1 with room
  /// to breathe.
  double _strength(FrameContext c, TimelineUnit unit, {bool compact = false}) {
    final widest = _widths.putIfAbsent((unit, compact), () => _widest(c, unit, compact));
    return smoothRamp(unit.days * c.viewport.pxPerDay - widest, 9, 20);
  }

  double _widest(FrameContext c, TimelineUnit unit, bool compact) {
    // Any year will do: only the widths matter.
    final dates = switch (unit) {
      _ when unit.isClock => [
        for (var h = 0; h < 24; h++)
          DateTime(2024, 1, 1, h, unit == TimelineUnit.minute30 ? 30 : 0),
      ],
      TimelineUnit.month => [for (var m = 1; m <= 12; m++) DateTime(2024, m)],
      _ => [for (var d = 22; d < 29; d++) DateTime(2024, 1, d)],
    };
    final asked = unit == TimelineUnit.week ? TimelineUnit.day : unit;
    return dates
        .map((date) => c.measurer.widthOf(_text(c, asked, date, compact: compact)))
        .reduce(math.max);
  }
}
