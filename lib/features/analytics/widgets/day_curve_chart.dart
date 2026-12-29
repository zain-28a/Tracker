import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/scoring/scoring.dart';
import '../../../ui/charts/cartesian_chart.dart';
import '../../../ui/charts/cartesian_painters.dart';
import '../../../ui/charts/chart_point.dart';
import '../../../ui/charts/charts.dart';
import '../logic/analytics_report.dart';
import '../logic/analytics_text.dart';

/// The adherence of one day over its hours: a line that steps at the moments
/// entries moved it, with a dot on each, and ends where the day has got to.
/// A finger reads it moment by moment, like the other charts.
class DayCurveChart extends StatelessWidget {
  /// Creates the chart.
  const DayCurveChart({
    super.key,
    required this.curve,
    required this.report,
    required this.text,
    required this.onSelected,
  });

  /// See `dayCurve`.
  final List<DayCurvePoint> curve;

  /// The report of the day.
  final AnalyticsReport report;

  /// Words and times.
  final AnalyticsText text;

  /// Called with the inspected point, or `null`.
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    // The axis is the whole day, whatever has passed of it. A day of 23 or 25
    // hours keeps its own length.
    final start = curve.first.at;
    final dayEnd = DateTime(start.year, start.month, start.day + 1, start.hour);
    final length = dayEnd.difference(start).inSeconds;
    double placeOf(DateTime at) => (at.difference(start).inSeconds / length).clamp(0.0, 1.0);
    final points = <_Moment>[
      for (final point in curve)
        _Moment(
          place: placeOf(point.at),
          value: point.value * 100,
          label: text.clock(point.at.hour * 60 + point.at.minute),
          valueLabel: context.l10n.analyticsPercentValue(AppFormat.percent(point.value)),
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        CartesianChart(
          points: points,
          scale: const ChartScale(min: 0, max: 100, step: 50),
          marks: _DayMarks(<double>[for (final p in points) p.place]),
          semanticLabel: context.l10n.analyticsDayChart(
            text.day(report.period.first, today: report.today),
            AppFormat.percent(curve.first.value),
            AppFormat.percent(curve.last.value),
          ),
          height: 96,
          showAxis: false,
          showBubble: false,
          formatAxis: defaultAxisFormat,
          activation: ScrubActivation.drag,
          // Full adherence, to read the line against.
          goal: 100,
          onSelected: onSelected,
        ),
        _Hours(startHour: start.hour, text: text),
      ],
    );
  }
}

/// A point of the line that also knows when in the day it is, 0 to 1.
@immutable
class _Moment extends ChartPoint {
  const _Moment({
    required this.place,
    required super.value,
    required super.label,
    required super.valueLabel,
  });

  final double place;

  @override
  bool operator ==(Object other) => other is _Moment && other.place == place && super == other;

  @override
  int get hashCode => Object.hash(super.hashCode, place);
}

class _DayMarks extends SeriesMarks {
  const _DayMarks(this.places);

  final List<double> places;

  static const double _halo = 8;

  @override
  double get topRoom => _halo;

  @override
  bool get revealsByClip => true;

  @override
  bool get selectsEmpty => false;

  @override
  Duration entranceDuration(int count) => AppDurations.chartDraw;

  static double _x(double place, Rect plot) => plot.left + _halo + (plot.width - _halo * 2) * place;

  static double _y(double fraction, Rect plot) => plot.bottom - fraction * plot.height;

  /// The place of a possibly fractional [index].
  double _placeAt(double index) {
    final low = index.floor().clamp(0, places.length - 1);
    final high = index.ceil().clamp(0, places.length - 1);
    return places[low] + (places[high] - places[low]) * (index - low).clamp(0.0, 1.0);
  }

  @override
  double xOf(double index, int count, Rect plot) => _x(_placeAt(index), plot);

  @override
  int indexAt(double x, int count, Rect plot) {
    var nearest = 0;
    for (var i = 1; i < places.length; i++) {
      if ((_x(places[i], plot) - x).abs() < (_x(places[nearest], plot) - x).abs()) nearest = i;
    }
    return nearest;
  }

  @override
  void paint(
    Canvas canvas,
    PlotModel model,
    Rect plot, {
    required double drawn,
    required double selected,
    required double emphasis,
  }) {
    final marks = <Offset>[
      for (var i = 0; i < model.points.length; i++)
        Offset(_x((model.points[i] as _Moment).place, plot), _y(model.fractions[i]!, plot)),
    ];
    // Level until an entry, then straight up or down, the corners just eased.
    final line = Path()..moveTo(marks.first.dx, marks.first.dy);
    for (var i = 1; i < marks.length; i++) {
      final from = marks[i - 1];
      final to = marks[i];
      final rise = to.dy - from.dy;
      final r = math.min(4.0, math.min((to.dx - from.dx) / 2, rise.abs() / 2));
      line
        ..lineTo(to.dx - r, from.dy)
        ..quadraticBezierTo(to.dx, from.dy, to.dx, from.dy + r * rise.sign)
        ..lineTo(to.dx, to.dy);
    }
    final area = Path.from(line)
      ..lineTo(marks.last.dx, plot.bottom)
      ..lineTo(marks.first.dx, plot.bottom)
      ..close();
    canvas
      ..drawLine(
        plot.bottomLeft,
        plot.bottomRight,
        Paint()
          ..color = AppColors.hairline
          ..strokeWidth = 1,
      )
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              AppColors.ink.withValues(alpha: 0.22),
              AppColors.ink.withValues(alpha: 0),
            ],
          ).createShader(plot),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.ink,
      );
    // A dot where an entry moved the figure; the first point is only the
    // start of the day and the last one is where the day has got to.
    for (var i = 1; i < marks.length; i++) {
      if (i == marks.length - 1 && model.fractions[i] == model.fractions[i - 1]) continue;
      canvas
        ..drawCircle(marks[i], 4, Paint()..color = AppColors.black)
        ..drawCircle(marks[i], 2.5, Paint()..color = AppColors.ink);
    }
    canvas
      ..drawCircle(marks.last, _halo, Paint()..color = AppColors.ink.withValues(alpha: 0.18))
      ..drawCircle(marks.last, 4, Paint()..color = AppColors.ink);
  }

  @override
  Offset? anchorAt(PlotModel model, double index, Rect plot) {
    if (model.isEmpty) return null;
    final fraction = model.fractions[index.round().clamp(0, model.fractions.length - 1)]!;
    return Offset(_x(_placeAt(index), plot), _y(fraction, plot));
  }

  @override
  bool get hairlineStopsAtMark => false;

  @override
  void paintMarker(Canvas canvas, Offset anchor, double opacity) {
    canvas
      ..drawCircle(anchor, 6, Paint()..color = AppColors.black.withValues(alpha: opacity))
      ..drawCircle(anchor, 4, Paint()..color = AppColors.ink.withValues(alpha: opacity));
  }

  @override
  bool operator ==(Object other) => other is _DayMarks && listEquals(other.places, places);

  @override
  int get hashCode => Object.hashAll(places);
}

/// The hours under the line: the start of the day, every sixth hour after it
/// and its end. Time runs left to right in every language.
class _Hours extends StatelessWidget {
  const _Hours({required this.startHour, required this.text});

  final int startHour;
  final AnalyticsText text;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 6),
      child: GeometryLtr(
        child: Stack(
          children: <Widget>[
            for (var i = 0; i <= 4; i++)
              Align(
                alignment: Alignment(i / 2 - 1, 0),
                child: ReadingDirection(
                  child: Text(text.hour((startHour + i * 6) % 24), style: AppText.figureSmall),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
