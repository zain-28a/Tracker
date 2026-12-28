import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_typography.dart';
import 'cartesian_painters.dart';
import 'chart_layout.dart';
import 'chart_motion.dart';
import 'chart_point.dart';
import 'chart_scale.dart';
import 'chart_scrub.dart';
import 'chart_text.dart';

/// The frame shared by the line and the bar chart: axes, entrance, data
/// changes, inspection and accessibility. [marks] draws the data itself.
///
/// Screens use `AreaLineChart` and `BarChart`, not this.
class CartesianChart extends StatefulWidget {
  /// Creates a chart of [points] drawn by [marks].
  const CartesianChart({
    super.key,
    required this.points,
    required this.scale,
    required this.marks,
    required this.semanticLabel,
    required this.height,
    required this.showAxis,
    required this.showBubble,
    required this.formatAxis,
    required this.activation,
    this.goal,
    this.emptyLabel,
    this.visitKey,
    this.onSelected,
  });

  /// The data, oldest first.
  final List<ChartPoint> points;

  /// The value axis.
  final ChartScale scale;

  /// Draws the data.
  final SeriesMarks marks;

  /// The whole chart in one sentence.
  final String semanticLabel;

  /// The height, labels and bubble included.
  final double height;

  /// Whether to draw grid lines, values and point names.
  final bool showAxis;

  /// Whether a bubble names the inspected point.
  final bool showBubble;

  /// Formats a tick value.
  final String Function(double value) formatAxis;

  /// How a finger starts to inspect.
  final ScrubActivation activation;

  /// The value of the dashed goal line.
  final double? goal;

  /// Shown in the middle when there is no data.
  final String? emptyLabel;

  /// Remembers that the entrance has played; see [ChartEntrance.start].
  final Object? visitKey;

  /// Called when the inspected index changes; `null` when it ends.
  final ValueChanged<int?>? onSelected;

  @override
  State<CartesianChart> createState() => _CartesianChartState();
}

class _CartesianChartState extends State<CartesianChart> with TickerProviderStateMixin {
  late final ChartEntrance _entrance = ChartEntrance(vsync: this);
  late final ChartSelection _selection = ChartSelection(vsync: this)..addListener(_selected);
  late final ChartMorph<PlotModel> _morph = ChartMorph<PlotModel>(
    vsync: this,
    value: _model(),
    lerp: PlotModel.lerp,
  );

  PlotModel _model() => PlotModel.of(widget.points, widget.scale, goal: widget.goal);

  void _selected() {
    final index = _selection.value;
    notifyOutsideBuild(() {
      if (mounted) widget.onSelected?.call(index);
    });
  }

  void _enter() {
    if (_morph.target.isEmpty) return;
    _entrance.start(
      context,
      visitKey: widget.visitKey,
      duration: widget.marks.entranceDuration(widget.points.length),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enter();
  }

  @override
  void didUpdateWidget(CartesianChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _model();
    final current = _morph.target;
    if (next == current) return;
    final sameDomain = next.sameDomain(current);
    if (!sameDomain) _selection.reset();
    if (_entrance.hasStarted) {
      _morph.retarget(next, sameDomain: sameDomain, policy: MotionPolicy.of(context));
    } else {
      _morph.jumpTo(next);
      _enter();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _selection.dispose();
    _morph.dispose();
    super.dispose();
  }

  int? _indexAt(Offset position, Rect plot) {
    final model = _morph.target;
    if (model.isEmpty) return null;
    final index = widget.marks.indexAt(position.dx, model.points.length, plot);
    return widget.marks.selectsEmpty ? index : nearestWithValue(model.fractions, index);
  }

  @override
  Widget build(BuildContext context) {
    final text = ChartTextSetting(
      direction: readingDirectionOf(context),
      scaler: MediaQuery.textScalerOf(context),
    );
    final model = _morph.target;
    final empty = model.isEmpty;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      textDirection: text.direction,
      child: GeometryLtr(
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              final frame = _frame(size, text);
              return ChartScrubSurface(
                selection: _selection,
                count: empty ? 0 : model.points.length,
                activation: widget.activation,
                canSelect: (i) => widget.marks.selectsEmpty || model.fractions[i] != null,
                indexAt: (position) => _indexAt(position, frame.plot),
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: AxisPainter(
                          morph: _morph,
                          marks: widget.marks,
                          frame: frame,
                          showAxis: widget.showAxis,
                          formatAxis: widget.formatAxis,
                        ),
                      ),
                    ),
                    ChartReveal(
                      entrance: _entrance,
                      clips: widget.marks.revealsByClip,
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: SeriesPainter(
                            morph: _morph,
                            marks: widget.marks,
                            frame: frame,
                            entrance: _entrance,
                            selection: _selection,
                          ),
                        ),
                      ),
                    ),
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: MarkerPainter(
                          morph: _morph,
                          marks: widget.marks,
                          frame: frame,
                          selection: _selection,
                          showBubble: widget.showBubble,
                          onSelect: (index) => _selection.select(index, MotionPolicy.of(context)),
                        ),
                      ),
                    ),
                    if (empty && widget.emptyLabel != null)
                      Center(
                        child: ReadingDirection(
                          child: Text(
                            widget.emptyLabel!,
                            style: AppText.caption,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Works out the plot area from the size of the labels around it.
  PlotFrame _frame(Size size, ChartTextSetting text) {
    var left = 0.0;
    var bottom = 1.0;
    var top = widget.marks.topRoom;
    if (widget.showAxis) {
      var lineHeight = 0.0;
      for (final tick in widget.scale.ticks) {
        final label = text.measureAxis(widget.formatAxis(tick));
        if (label.width > left) left = label.width;
        lineHeight = label.height;
      }
      left += 8;
      if (top < lineHeight / 2) top = lineHeight / 2;
      bottom = widget.points.any((p) => p.axisLabel.isNotEmpty) ? lineHeight + 6 : lineHeight / 2;
    }
    var bubbleHeight = 0.0;
    if (widget.showBubble) {
      bubbleHeight = ChartBubble.heightFor(text);
      top += bubbleHeight + ChartBubble.gap;
    }
    // A chart too short for its labels keeps an empty plot, never a negative one.
    final plotBottom = (size.height - bottom).clamp(0.0, double.infinity);
    return PlotFrame(
      size: size,
      plot: Rect.fromLTRB(
        left.clamp(0.0, size.width),
        top.clamp(0.0, plotBottom),
        size.width,
        plotBottom,
      ),
      bubbleHeight: bubbleHeight,
      text: text,
    );
  }
}

/// The default tick format: a grouped number with Western digits.
String defaultAxisFormat(double value) => AppFormat.number(value);
