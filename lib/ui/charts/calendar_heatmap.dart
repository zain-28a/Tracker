import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/time/logical_day.dart';
import 'chart_motion.dart';
import 'chart_scrub.dart';
import 'chart_text.dart';
import 'heatmap_layout.dart';

/// What a [CalendarHeatmap] shows for one day.
@immutable
class HeatmapDay {
  /// Creates a day.
  const HeatmapDay({required this.score, this.goalMet = false});

  /// How much was done, 0 to 1.
  final double score;

  /// Whether the goal was met: marked with a dot, not by colour alone.
  final bool goalMet;

  @override
  bool operator ==(Object other) =>
      other is HeatmapDay && other.score == score && other.goalMet == goalMet;

  @override
  int get hashCode => Object.hash(score, goalMet);
}

/// A calendar of days coloured by how much was done: up to a year or more,
/// drawn by one painter.
///
/// Colour has five discrete steps (nothing, then four shades of the
/// tracker's colour), today is outlined and a dot marks a day whose goal was
/// met. The whole calendar is one surface: tap a day or drag across days to
/// read them. Weeks run left to right in every language and wrap into
/// stacked bands on a narrow screen.
///
/// Its height follows from its width, so do not put it inside an intrinsic
/// size measurement.
class CalendarHeatmap extends StatefulWidget {
  /// Creates a heatmap of [first] to [last], both included.
  const CalendarHeatmap({
    super.key,
    required this.first,
    required this.last,
    required this.days,
    required this.today,
    required this.color,
    required this.semanticLabel,
    required this.dayLabel,
    required this.valueLabel,
    required this.monthLabel,
    this.firstWeekday,
    this.showBubble = true,
    this.activation = ScrubActivation.drag,
    this.visitKey,
    this.onSelected,
  });

  /// The first day shown.
  final LogicalDate first;

  /// The last day shown.
  final LogicalDate last;

  /// The days that have data.
  final Map<LogicalDate, HeatmapDay> days;

  /// The day to outline.
  final LogicalDate today;

  /// The tracker's colour.
  final Color color;

  /// The whole calendar in one sentence, for assistive technology.
  final String semanticLabel;

  /// The full name of a day, such as "Monday 28 December".
  final String Function(LogicalDate date) dayLabel;

  /// The value of a day in words, "no data" included.
  final String Function(LogicalDate date) valueLabel;

  /// The short name of the month of a date.
  final String Function(LogicalDate date) monthLabel;

  /// The weekday of the top row, 1 for Monday. The app's week
  /// start ([kWeekStart]) when `null`.
  final int? firstWeekday;

  /// Whether a bubble names the inspected day.
  final bool showBubble;

  /// How a finger starts to inspect.
  final ScrubActivation activation;

  /// Remembers in the route that the calendar has drawn itself in.
  final Object? visitKey;

  /// Called when the inspected day changes; `null` when it ends.
  final ValueChanged<LogicalDate?>? onSelected;

  /// How many shades there are above "nothing".
  static const int levels = 4;

  static const List<double> _strength = <double>[0.28, 0.5, 0.74, 1];

  /// The colour of [level] (0 to [levels]) for a tracker of [color].
  static Color colorOf(int level, Color color) =>
      level <= 0 ? AppColors.hairline : Color.lerp(AppColors.black, color, _strength[level - 1])!;

  @override
  State<CalendarHeatmap> createState() => _CalendarHeatmapState();
}

class _CalendarHeatmapState extends State<CalendarHeatmap> with TickerProviderStateMixin {
  late final ChartEntrance _entrance = ChartEntrance(vsync: this);
  late final ChartSelection _selection = ChartSelection(vsync: this)..addListener(_selected);

  void _selected() {
    final index = _selection.value;
    final date = index == null ? null : widget.first.addDays(index);
    notifyOutsideBuild(() {
      if (mounted) widget.onSelected?.call(date);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _entrance.start(context, visitKey: widget.visitKey);
  }

  @override
  void didUpdateWidget(CalendarHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.first != widget.first || oldWidget.last != widget.last) _selection.reset();
  }

  @override
  void dispose() {
    _entrance.dispose();
    _selection.dispose();
    super.dispose();
  }

  /// Material counts weekdays from Sunday = 0; dates from Monday = 1.
  int get _firstWeekday => widget.firstWeekday ?? kWeekStart;

  @override
  Widget build(BuildContext context) {
    final text = ChartTextSetting(
      direction: readingDirectionOf(context),
      scaler: MediaQuery.textScalerOf(context),
    );
    final firstWeekday = _firstWeekday;
    final labelHeight = text.measureAxis('0').height + 3;
    final bubble = widget.showBubble ? ChartBubble.heightFor(text) + ChartBubble.gap : 0.0;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      textDirection: text.direction,
      child: GeometryLtr(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final layout = HeatmapLayout(
              first: widget.first,
              last: widget.last,
              firstWeekday: firstWeekday,
              width: constraints.maxWidth,
              // The bubble of the top row may cover the month names, no more.
              headroom: (bubble - labelHeight).clamp(0.0, double.infinity),
              labelHeight: labelHeight,
            );
            return ChartScrubSurface(
              selection: _selection,
              count: layout.days,
              activation: widget.activation,
              indexAt: layout.indexAt,
              horizontalStep: 7,
              verticalStep: 1,
              child: SizedBox(
                width: constraints.maxWidth,
                height: layout.height,
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    ChartReveal(
                      entrance: _entrance,
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _HeatmapPainter(
                            layout: layout,
                            days: Map<LogicalDate, HeatmapDay>.of(widget.days),
                            today: widget.today,
                            color: widget.color,
                            text: text,
                            monthLabel: widget.monthLabel,
                          ),
                        ),
                      ),
                    ),
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _HeatmapMarker(
                          layout: layout,
                          selection: _selection,
                          text: text,
                          showBubble: widget.showBubble,
                          dayLabel: widget.dayLabel,
                          valueLabel: widget.valueLabel,
                          onSelect: (index) => _selection.select(index, MotionPolicy.of(context)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Every cell and the month names: repainted only when the data changes.
class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.layout,
    required this.days,
    required this.today,
    required this.color,
    required this.text,
    required this.monthLabel,
  });

  final HeatmapLayout layout;
  final Map<LogicalDate, HeatmapDay> days;
  final LogicalDate today;
  final Color color;
  final ChartTextSetting text;
  final String Function(LogicalDate date) monthLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (layout.cell <= 0) return;
    final radius = Radius.circular(layout.cell * 0.28);
    final fills = <Paint>[
      for (var level = 0; level <= CalendarHeatmap.levels; level++)
        Paint()..color = CalendarHeatmap.colorOf(level, color),
    ];
    final onDark = Paint()..color = AppColors.ink;
    final onLight = Paint()..color = AppColors.black;
    for (var i = 0; i < layout.days; i++) {
      final date = layout.dateAt(i);
      final day = days[date];
      final level = heatLevel(day?.score, levels: CalendarHeatmap.levels);
      final cell = layout.cellAt(i);
      canvas.drawRRect(RRect.fromRectAndRadius(cell, radius), fills[level]);
      if (day?.goalMet ?? false) {
        final light = fills[level].color.computeLuminance() > 0.18;
        canvas.drawCircle(cell.center, layout.cell * 0.17, light ? onLight : onDark);
      }
      if (date == today) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(cell, radius).inflate(0.25),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = AppColors.ink,
        );
      }
    }
    _paintMonths(canvas, size);
  }

  void _paintMonths(Canvas canvas, Size size) {
    var taken = double.negativeInfinity;
    var band = -1;
    final starts = layout.monthStarts;
    for (var k = 0; k < starts.length; k++) {
      final slot = starts[k] + layout.offset;
      final week = slot ~/ 7;
      final row = week ~/ layout.columns;
      if (row != band) {
        band = row;
        taken = double.negativeInfinity;
      }
      final x = (week % layout.columns) * layout.pitch;
      final label = monthLabel(layout.dateAt(starts[k]));
      final width = text.measureAxis(label).width;
      if (x < taken || x + width > size.width) continue;
      // A month cut short at the start leaves its place to the next one.
      if (k == 0 && starts.length > 1) {
        final next = (starts[1] + layout.offset) ~/ 7;
        if (next < layout.columns && x + width + 6 > next * layout.pitch) continue;
      }
      text.paintAxis(canvas, label, (_) => Offset(x, layout.bandTop(row) - layout.labelHeight));
      taken = x + width + 6;
    }
  }

  @override
  bool shouldRepaint(_HeatmapPainter oldDelegate) =>
      oldDelegate.layout.first != layout.first ||
      oldDelegate.layout.days != layout.days ||
      oldDelegate.layout.offset != layout.offset ||
      oldDelegate.layout.width != layout.width ||
      oldDelegate.layout.height != layout.height ||
      oldDelegate.today != today ||
      oldDelegate.color != color ||
      oldDelegate.text != text ||
      !mapEquals(oldDelegate.days, days);
}

/// The ring on the inspected day and its bubble. The ring jumps from cell to
/// cell: gliding across a grid would pass over days that are not meant.
class _HeatmapMarker extends CustomPainter {
  _HeatmapMarker({
    required this.layout,
    required this.selection,
    required this.text,
    required this.showBubble,
    required this.dayLabel,
    required this.valueLabel,
    required this.onSelect,
  }) : super(repaint: Listenable.merge(<Listenable>[selection, selection.opacity]));

  final HeatmapLayout layout;
  final ChartSelection selection;
  final ChartTextSetting text;
  final bool showBubble;
  final String Function(LogicalDate date) dayLabel;
  final String Function(LogicalDate date) valueLabel;
  final ValueChanged<int> onSelect;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = selection.opacity.value.clamp(0.0, 1.0);
    final index = selection.lastIndex;
    if (opacity <= 0 || index == null || index >= layout.days || layout.cell <= 0) return;
    final cell = layout.cellAt(index);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cell, Radius.circular(layout.cell * 0.28)).inflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.ink.withValues(alpha: opacity),
    );
    if (!showBubble) return;
    final date = layout.dateAt(index);
    final top = cell.top - ChartBubble.gap - ChartBubble.heightFor(text);
    ChartBubble.paint(
      canvas,
      text: text,
      label: dayLabel(date),
      value: valueLabel(date),
      centerX: cell.center.dx,
      top: top < 0 ? 0 : top,
      width: size.width,
      opacity: opacity,
    );
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (Size size) => <CustomPainterSemantics>[
        for (var i = 0; i < layout.days; i++)
          CustomPainterSemantics(
            key: ValueKey<int>(i),
            rect: layout.cellAt(i),
            properties: SemanticsProperties(
              label: dayLabel(layout.dateAt(i)),
              value: valueLabel(layout.dateAt(i)),
              textDirection: text.direction,
              onTap: () => onSelect(i),
            ),
          ),
      ];

  @override
  bool shouldRebuildSemantics(_HeatmapMarker oldDelegate) => true;

  @override
  bool shouldRepaint(_HeatmapMarker oldDelegate) => true;
}
