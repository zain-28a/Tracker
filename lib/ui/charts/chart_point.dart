import 'package:flutter/foundation.dart';

import 'chart_scale.dart';

/// One data point of a line or bar chart.
///
/// Charts hold no strings of their own: the caller formats and localises the
/// texts, so a chart never needs to know what it is showing.
@immutable
class ChartPoint {
  /// Creates a point.
  const ChartPoint({
    required this.value,
    required this.label,
    required this.valueLabel,
    this.axisLabel = '',
  });

  /// The value, or `null` when there is no data. Not a number and infinity
  /// count as no data.
  final double? value;

  /// The full name of the point, such as "Monday 28 December". Shown in the
  /// bubble and read by assistive technology.
  final String label;

  /// The formatted value with its unit, or the words for "no data".
  final String valueLabel;

  /// The short name under the axis, such as "Mon". Empty for none; labels
  /// that would touch are left out.
  final String axisLabel;

  @override
  bool operator ==(Object other) =>
      other is ChartPoint &&
      other.value == value &&
      other.label == label &&
      other.valueLabel == valueLabel &&
      other.axisLabel == axisLabel;

  @override
  int get hashCode => Object.hash(value, label, valueLabel, axisLabel);
}

/// What a chart draws, independent of its size: every value as a fraction of
/// the scale. Two models of the same length can be blended.
@immutable
class PlotModel {
  /// A model with ready [fractions].
  const PlotModel({
    required this.points,
    required this.scale,
    required this.fractions,
    required this.zero,
    this.goal,
  });

  /// Places [points] and the goal value on [scale].
  factory PlotModel.of(List<ChartPoint> points, ChartScale scale, {double? goal}) => PlotModel(
    points: List<ChartPoint>.unmodifiable(points),
    scale: scale,
    fractions: <double?>[
      for (final point in points)
        if (point.value case final value? when value.isFinite) scale.fractionOf(value) else null,
    ],
    zero: scale.fractionOf(0),
    goal: goal == null ? null : scale.fractionOf(goal),
  );

  /// The source points.
  final List<ChartPoint> points;

  /// The value axis.
  final ChartScale scale;

  /// The height of each point, 0 to 1; `null` without data.
  final List<double?> fractions;

  /// The height of the value zero, clamped to the plot. Bars grow from here.
  final double zero;

  /// The height of the goal line, if there is one.
  final double? goal;

  /// Whether no point has a value.
  bool get isEmpty => fractions.every((f) => f == null);

  /// Whether [other] has the same points along the axis, so only heights
  /// differ and the two can be blended.
  bool sameDomain(PlotModel other) {
    if (other.points.length != points.length) return false;
    for (var i = 0; i < points.length; i++) {
      if (other.points[i].label != points[i].label) return false;
    }
    return true;
  }

  /// Blends two models of the same domain. A point that appears or goes away
  /// takes its new state at once.
  static PlotModel lerp(PlotModel a, PlotModel b, double t) {
    double mix(double from, double to) => from + (to - from) * t;
    return PlotModel(
      points: b.points,
      scale: b.scale,
      fractions: <double?>[
        for (var i = 0; i < b.fractions.length; i++)
          if ((a.fractions[i], b.fractions[i]) case (final from?, final to?))
            mix(from, to)
          else
            b.fractions[i],
      ],
      zero: mix(a.zero, b.zero),
      goal: a.goal == null || b.goal == null ? b.goal : mix(a.goal!, b.goal!),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlotModel &&
      other.scale == scale &&
      other.goal == goal &&
      other.zero == zero &&
      listEquals(other.points, points) &&
      listEquals(other.fractions, fractions);

  @override
  int get hashCode => Object.hash(scale, goal, zero, Object.hashAll(points));
}
