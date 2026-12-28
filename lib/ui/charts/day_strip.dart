import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import '../depth/surface_painting.dart';
import 'chart_text.dart';
import 'day_strip_layout.dart';

/// One logical day as a line, from the day start hour on the left to the same
/// hour of the next day on the right, in every language.
///
/// Coloured bars show the time ranges logged on it and a white bead marks the
/// present. The bead, and the end of a range that is still running, move on
/// the minute. A day that is not today has no bead. The strip is not
/// interactive.
class DayStrip extends StatefulWidget {
  /// Creates a strip for logical day [date].
  const DayStrip({
    super.key,
    required this.date,
    required this.day,
    required this.clock,
    required this.ranges,
    required this.semanticLabel,
    this.nowLabel,
  });

  /// The day to show.
  final LogicalDate date;

  /// The rule that says when the day starts.
  final LogicalDay day;

  /// The source of "now".
  final Clock clock;

  /// What to show on the line.
  final List<DayStripRange> ranges;

  /// The whole strip in one sentence, for assistive technology.
  final String semanticLabel;

  /// Turns the time of day into the label under the bead, such as "Now 7:00
  /// PM". Without it the bead has no label.
  final String Function(String time)? nowLabel;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> with SingleTickerProviderStateMixin {
  late final SpringController _bead = SpringController(vsync: this);
  late final AppLifecycleListener _lifecycle;
  late DateTime _now = widget.clock.now();
  Timer? _timer;

  bool get _isToday => widget.day.contains(widget.date, _now);
  double get _place => widget.day.fractionOf(widget.date, _now);

  @override
  void initState() {
    super.initState();
    _bead.jumpTo(_place);
    _lifecycle = AppLifecycleListener(onPause: () => _timer?.cancel(), onResume: _tick);
    _schedule();
  }

  /// Wakes up when the clock next shows a new minute.
  void _schedule() {
    _timer?.cancel();
    final intoMinute = Duration(
      seconds: _now.second,
      milliseconds: _now.millisecond,
      microseconds: _now.microsecond,
    );
    _timer = Timer(const Duration(minutes: 1) - intoMinute, _tick);
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _now = widget.clock.now());
    _moveBead();
    _schedule();
  }

  void _moveBead() {
    final policy = MotionPolicy.of(context);
    if (policy.allowsSpatial) {
      _bead.animateTo(_place, spring: AppSprings.smooth, policy: policy);
    } else {
      _bead.jumpTo(_place);
    }
  }

  @override
  void didUpdateWidget(DayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _now = widget.clock.now();
    if (oldWidget.date != widget.date || oldWidget.day != widget.day) {
      _bead.jumpTo(_place);
    } else if (_bead.target != _place) {
      _moveBead();
    }
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _bead.dispose();
    super.dispose();
  }

  String _clockText(BuildContext context) {
    final l10n = context.l10n;
    final now = _now.toLocal();
    return AppFormat.clock(
      now.hour,
      now.minute,
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
      am: l10n.timeAm,
      pm: l10n.timePm,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = ChartTextSetting(
      direction: readingDirectionOf(context),
      scaler: MediaQuery.textScalerOf(context),
    );
    final hour = AppFormat.hourLabel(
      widget.day.startHour,
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
      am: l10n.timeAm,
      pm: l10n.timePm,
    );
    final now = _isToday ? widget.nowLabel?.call(_clockText(context)) : null;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      value: now,
      textDirection: text.direction,
      child: SizedBox(
        width: double.infinity,
        height: _StripPainter.labelTop + text.measureAxis(hour).height,
        child: RepaintBoundary(
          child: CustomPaint(
            foregroundPainter: _BeadPainter(bead: _isToday ? _bead : null),
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _StripPainter(
                  segments: dayStripSegments(
                    widget.ranges,
                    day: widget.day,
                    date: widget.date,
                    now: _now,
                  ),
                  text: text,
                  hourLabel: hour,
                  nowLabel: now,
                  now: _isToday ? _place : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bead's radius is kept free at both ends, so it is whole at 0 and 1.
const double _inset = 7;
const double _center = 14;

double _xOf(double fraction, Size size) => _inset + (size.width - _inset * 2) * fraction;

/// The track, the bars and the labels: repainted when the data or the minute
/// changes.
class _StripPainter extends CustomPainter {
  const _StripPainter({
    required this.segments,
    required this.text,
    required this.hourLabel,
    required this.nowLabel,
    required this.now,
  });

  final List<DayStripSegment> segments;
  final ChartTextSetting text;
  final String hourLabel;
  final String? nowLabel;
  final double? now;

  static const double labelTop = 27;
  static const double _trackHeight = 5;
  static const double _barHeight = 10;

  /// The shortest bar that still reads as one.
  static const double _minBar = 4;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= _inset * 2) return;
    _paintTrack(canvas, size);
    for (final segment in segments) {
      _paintBar(canvas, _barRect(segment, size), segment.range.color);
    }
    _paintLabels(canvas, size);
  }

  void _paintTrack(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, _center - _trackHeight / 2, size.width, _trackHeight);
    drawWell(canvas, rect, _trackHeight / 2);
  }

  Rect _barRect(DayStripSegment segment, Size size) {
    final from = _xOf(segment.from, size);
    final to = _xOf(segment.to, size);
    final width = math.max(_minBar, to - from);
    final left = math.min(from, size.width - _inset - width);
    return Rect.fromLTWH(left, _center - _barHeight / 2, width, _barHeight);
  }

  void _paintBar(Canvas canvas, Rect rect, Color color) {
    final radius = math.min(_barHeight, rect.width) / 2;
    // A black edge keeps neighbours apart.
    drawSoftRect(canvas, rect.inflate(1), radius + 1, Paint()..color = AppColors.black);
    drawLitColor(canvas, rect, radius, color);
  }

  void _paintLabels(Canvas canvas, Size size) {
    final hourWidth = text.measureAxis(hourLabel).width;
    final nowText = nowLabel ?? '';
    final place = DayStripLabels.place(
      width: size.width,
      startWidth: hourWidth,
      endWidth: hourWidth,
      nowX: now == null ? null : _xOf(now!, size),
      nowWidth: nowText.isEmpty ? 0 : text.measureAxis(nowText).width,
    );
    if (place.showStart) text.paintAxis(canvas, hourLabel, (_) => const Offset(0, labelTop));
    if (place.showEnd) {
      text.paintAxis(canvas, hourLabel, (label) => Offset(size.width - label.width, labelTop));
    }
    if (place.nowLeft case final left?) {
      text.paintAxis(canvas, nowText, (_) => Offset(left, labelTop));
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (Size size) => <CustomPainterSemantics>[
        for (final segment in segments)
          if (segment.range.label case final label?)
            CustomPainterSemantics(
              rect: _barRect(segment, size).inflate(4),
              properties: SemanticsProperties(label: label, textDirection: text.direction),
            ),
      ];

  bool _sameSegments(_StripPainter other) {
    if (other.segments.length != segments.length) return false;
    for (var i = 0; i < segments.length; i++) {
      final a = segments[i];
      final b = other.segments[i];
      if (a.range != b.range || a.from != b.from || a.to != b.to) return false;
    }
    return true;
  }

  @override
  bool shouldRepaint(_StripPainter oldDelegate) =>
      oldDelegate.now != now ||
      oldDelegate.nowLabel != nowLabel ||
      oldDelegate.hourLabel != hourLabel ||
      oldDelegate.text != text ||
      !_sameSegments(oldDelegate);
}

/// The white "now" bead with its thin halo.
class _BeadPainter extends CustomPainter {
  _BeadPainter({required this.bead}) : super(repaint: bead);

  /// The bead's place, or `null` when the day is not today.
  final ValueListenable<double>? bead;

  @override
  void paint(Canvas canvas, Size size) {
    final place = bead?.value;
    if (place == null || size.width <= _inset * 2) return;
    final center = Offset(_xOf(place.clamp(0.0, 1.0), size), _center);
    final body = Rect.fromCircle(center: center, radius: _inset);
    canvas
      ..drawCircle(
        center,
        _inset + 2.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = AppColors.ink.withValues(alpha: 0.14),
      )
      ..drawCircle(
        center,
        _inset,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.4),
            radius: 0.85,
            colors: <Color>[AppColors.ink, Color(0xFFBDBDC2)],
          ).createShader(body),
      );
  }

  @override
  bool shouldRepaint(_BeadPainter oldDelegate) => oldDelegate.bead != bead;
}
