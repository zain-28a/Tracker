import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';
import 'chart_layout.dart';
import 'chart_motion.dart';
import 'chart_point.dart';
import 'chart_scrub.dart';
import 'chart_text.dart';

/// The measured layout of a chart: where the plot is inside the widget.
@immutable
class PlotFrame {
  /// Creates a frame.
  const PlotFrame({
    required this.size,
    required this.plot,
    required this.bubbleHeight,
    required this.text,
  });

  /// The whole chart.
  final Size size;

  /// Where the data is drawn.
  final Rect plot;

  /// The height of the value bubble, or 0 when there is none.
  final double bubbleHeight;

  /// How labels are set.
  final ChartTextSetting text;

  /// Whether there is any room to draw in.
  bool get isDrawable => plot.width > 0 && plot.height > 0;

  @override
  bool operator ==(Object other) =>
      other is PlotFrame &&
      other.size == size &&
      other.plot == plot &&
      other.bubbleHeight == bubbleHeight &&
      other.text == text;

  @override
  int get hashCode => Object.hash(size, plot, bubbleHeight, text);
}

/// How one kind of chart places and draws its data. Implementations compare
/// by value, so an unchanged chart is not repainted.
@immutable
abstract class SeriesMarks {
  /// Allows constant subclasses.
  const SeriesMarks();

  /// Room above the highest mark, for a dot or a halo.
  double get topRoom;

  /// Whether the entrance uncovers the marks from the left. When false,
  /// [paint] draws the entrance itself.
  bool get revealsByClip;

  /// Whether a point without data can be inspected.
  bool get selectsEmpty;

  /// How long the entrance of [count] marks takes.
  Duration entranceDuration(int count);

  /// The horizontal centre of mark [index] (which may be fractional while the
  /// marker glides) of [count].
  double xOf(double index, int count, Rect plot);

  /// The mark nearest to [x].
  int indexAt(double x, int count, Rect plot);

  /// Draws the data. [drawn] is the progress of the entrance; [selected] and
  /// [emphasis] describe the inspected place, for marks that respond to it.
  void paint(
    Canvas canvas,
    PlotModel model,
    Rect plot, {
    required double drawn,
    required double selected,
    required double emphasis,
  });

  /// Where the marker touches the data at a possibly fractional [index].
  Offset? anchorAt(PlotModel model, double index, Rect plot);

  /// Whether the hairline stops at the anchor instead of crossing the plot.
  bool get hairlineStopsAtMark;

  /// Draws the marker on the data at [anchor].
  void paintMarker(Canvas canvas, Offset anchor, double opacity);
}

/// The still layer: grid, labels and the goal line.
class AxisPainter extends CustomPainter {
  /// Creates the painter.
  AxisPainter({
    required this.morph,
    required this.marks,
    required this.frame,
    required this.showAxis,
    required this.formatAxis,
  }) : super(repaint: morph);

  /// The data, for its scale and names.
  final ChartMorph<PlotModel> morph;

  /// Places the point names.
  final SeriesMarks marks;

  /// The layout.
  final PlotFrame frame;

  /// Whether to draw anything but the baseline and the goal.
  final bool showAxis;

  /// Formats a tick value.
  final String Function(double value) formatAxis;

  @override
  void paint(Canvas canvas, Size size) {
    if (!frame.isDrawable) return;
    final from = morph.source;
    final to = morph.target;
    final t = morph.progress;
    if (showAxis) {
      if (t >= 1 || from.scale == to.scale) {
        _paintTicks(canvas, to, 1);
      } else {
        _paintTicks(canvas, from, 1 - t);
        _paintTicks(canvas, to, t);
      }
      final (shown, opacity) = morph.frame;
      _paintNames(canvas, shown, opacity);
    }
    final (shown, opacity) = morph.frame;
    if (shown.isEmpty && !showAxis) {
      // An empty chart without axes keeps its ground line.
      _line(canvas, frame.plot.bottom, AppColors.hairline);
    }
    if (shown.goal case final goal?) _paintGoal(canvas, goal, opacity);
  }

  void _line(Canvas canvas, double y, Color color) => canvas.drawLine(
    Offset(frame.plot.left, y),
    Offset(frame.plot.right, y),
    Paint()
      ..color = color
      ..strokeWidth = 1,
  );

  void _paintTicks(Canvas canvas, PlotModel model, double opacity) {
    if (opacity <= 0) return;
    final plot = frame.plot;
    for (final tick in model.scale.ticks) {
      final y = plot.bottom - model.scale.fractionOf(tick) * plot.height;
      _line(canvas, y, AppColors.hairline.withValues(alpha: opacity));
      frame.text.paintAxis(
        canvas,
        formatAxis(tick),
        (label) => Offset(plot.left - 8 - label.width, y - label.height / 2),
        opacity: opacity,
      );
    }
  }

  void _paintNames(Canvas canvas, PlotModel model, double opacity) {
    final plot = frame.plot;
    final count = model.points.length;
    final widths = <double>[
      for (final point in model.points)
        point.axisLabel.isEmpty ? 0 : frame.text.measureAxis(point.axisLabel).width,
    ];
    final centers = <double>[for (var i = 0; i < count; i++) marks.xOf(i.toDouble(), count, plot)];
    for (final i in visibleLabels(widths, centers, bounds: frame.size.width)) {
      frame.text.paintAxis(
        canvas,
        model.points[i].axisLabel,
        (label) => Offset(clampedLeft(centers[i], label.width, frame.size.width), plot.bottom + 6),
        opacity: opacity,
      );
    }
  }

  void _paintGoal(Canvas canvas, double goal, double opacity) {
    const dash = 4.0;
    const space = 4.0;
    final plot = frame.plot;
    final y = plot.bottom - goal * plot.height;
    final paint = Paint()
      ..color = AppColors.muted.withValues(alpha: 0.7 * opacity)
      ..strokeWidth = 1;
    for (var x = plot.left; x < plot.right; x += dash + space) {
      canvas.drawLine(Offset(x, y), Offset((x + dash).clamp(0, plot.right), y), paint);
    }
  }

  @override
  bool shouldRepaint(AxisPainter oldDelegate) =>
      oldDelegate.morph != morph ||
      oldDelegate.marks != marks ||
      oldDelegate.frame != frame ||
      oldDelegate.showAxis != showAxis ||
      oldDelegate.formatAxis != formatAxis;
}

/// The data layer.
class SeriesPainter extends CustomPainter {
  /// Creates the painter. It listens only to what its marks respond to, so a
  /// line is not repainted while it is uncovered or inspected.
  SeriesPainter({
    required this.morph,
    required this.marks,
    required this.frame,
    required this.entrance,
    required this.selection,
  }) : super(
         repaint: marks.revealsByClip
             ? morph
             : Listenable.merge(<Listenable>[morph, entrance.progress, selection.marker]),
       );

  /// The data.
  final ChartMorph<PlotModel> morph;

  /// Draws it.
  final SeriesMarks marks;

  /// The layout.
  final PlotFrame frame;

  /// The entrance.
  final ChartEntrance entrance;

  /// The inspected place.
  final ChartSelection selection;

  @override
  void paint(Canvas canvas, Size size) {
    if (!frame.isDrawable) return;
    final (model, opacity) = morph.frame;
    if (model.isEmpty || opacity <= 0) return;
    final fades = opacity < 1;
    if (fades) {
      canvas.saveLayer(
        (Offset.zero & size).inflate(12),
        Paint()..color = const Color(0xFF000000).withValues(alpha: opacity),
      );
    }
    marks.paint(
      canvas,
      model,
      frame.plot,
      drawn: marks.revealsByClip ? 1 : entrance.drawn,
      selected: selection.position.value,
      emphasis: selection.opacity.value.clamp(0.0, 1.0),
    );
    if (fades) canvas.restore();
  }

  @override
  bool shouldRepaint(SeriesPainter oldDelegate) =>
      oldDelegate.morph != morph || oldDelegate.marks != marks || oldDelegate.frame != frame;
}

/// The moving layer: hairline, dot and bubble. It also carries one semantics
/// node per point.
class MarkerPainter extends CustomPainter {
  /// Creates the painter.
  MarkerPainter({
    required this.morph,
    required this.marks,
    required this.frame,
    required this.selection,
    required this.showBubble,
    required this.onSelect,
  }) : super(repaint: Listenable.merge(<Listenable>[morph, selection.marker]));

  /// The data.
  final ChartMorph<PlotModel> morph;

  /// Places the marker.
  final SeriesMarks marks;

  /// The layout.
  final PlotFrame frame;

  /// What is inspected.
  final ChartSelection selection;

  /// Whether to name the inspected point.
  final bool showBubble;

  /// Selects a point for assistive technology.
  final ValueChanged<int> onSelect;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = selection.opacity.value.clamp(0.0, 1.0);
    final index = selection.lastIndex;
    if (!frame.isDrawable || opacity <= 0 || index == null) return;
    final (model, _) = morph.frame;
    if (index >= model.points.length) return;
    final plot = frame.plot;
    final place = selection.position.value;
    final x = marks.xOf(place, model.points.length, plot);
    final top = showBubble ? frame.bubbleHeight : plot.top - marks.topRoom;
    final anchor = marks.anchorAt(model, place, plot);
    final stop = marks.hairlineStopsAtMark ? anchor?.dy ?? plot.bottom : plot.bottom;
    canvas.drawLine(
      Offset(x, top),
      Offset(x, stop),
      Paint()
        ..color = AppColors.ink.withValues(alpha: 0.35 * opacity)
        ..strokeWidth = 1,
    );
    if (anchor != null) marks.paintMarker(canvas, anchor, opacity);
    if (!showBubble) return;
    final point = model.points[index];
    ChartBubble.paint(
      canvas,
      text: frame.text,
      label: point.label,
      value: point.valueLabel,
      centerX: x,
      top: 0,
      width: size.width,
      opacity: opacity,
    );
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (Size size) {
    final model = morph.target;
    final count = model.points.length;
    if (!frame.isDrawable || model.isEmpty) return const <CustomPainterSemantics>[];
    final plot = frame.plot;
    final width = plot.width / count;
    return <CustomPainterSemantics>[
      for (var i = 0; i < count; i++)
        CustomPainterSemantics(
          key: ValueKey<int>(i),
          rect: Rect.fromLTWH(plot.left + width * i, plot.top, width, plot.height),
          properties: SemanticsProperties(
            label: model.points[i].label,
            value: model.points[i].valueLabel,
            textDirection: frame.text.direction,
            onTap: marks.selectsEmpty || model.fractions[i] != null ? () => onSelect(i) : null,
          ),
        ),
    ];
  };

  @override
  bool shouldRebuildSemantics(MarkerPainter oldDelegate) => true;

  @override
  bool shouldRepaint(MarkerPainter oldDelegate) =>
      oldDelegate.morph != morph ||
      oldDelegate.marks != marks ||
      oldDelegate.frame != frame ||
      oldDelegate.selection != selection ||
      oldDelegate.showBubble != showBubble;
}
