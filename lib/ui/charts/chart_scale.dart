import 'dart:math' as math;

/// The nearest "nice" step (1, 2, 2.5 or 5 times a power of ten) that is not
/// smaller than [raw]. Returns 1 when [raw] is not a positive finite number.
double niceStep(double raw) {
  if (!raw.isFinite || raw <= 0) return 1;
  final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final lead = raw / power;
  for (final step in const <double>[1, 2, 2.5, 5]) {
    if (lead <= step + 1e-9) return step * power;
  }
  return 10 * power;
}

/// The value axis of a chart: a range with nice ends and evenly spaced ticks.
///
/// It is always usable: no data gives 0 to 1, and a flat series gets room
/// around it, so nothing ever divides by zero.
class ChartScale {
  /// A scale from [min] to [max] with a tick every [step].
  const ChartScale({required this.min, required this.max, required this.step})
    : assert(max > min),
      assert(step > 0);

  /// Fits a scale to [values]. Missing and non-finite values are ignored.
  ///
  /// * [include]: another value that must be visible, such as the goal.
  /// * [zeroBased]: keep zero on the axis. Turn it off for a series whose
  ///   small changes matter more than its size.
  /// * [min] and [max]: fix an end exactly, for example 0 and 100 for a
  ///   percentage. Values outside a fixed end are drawn at that end.
  /// * [minStep]: the smallest distance between ticks; 1 for counts.
  factory ChartScale.fit(
    Iterable<double?> values, {
    double? include,
    bool zeroBased = true,
    double? min,
    double? max,
    double? minStep,
    int targetTicks = 3,
  }) {
    assert(targetTicks > 0);
    var lo = double.infinity;
    var hi = double.negativeInfinity;
    for (final value in <double?>[...values, include]) {
      if (value == null || !value.isFinite) continue;
      lo = math.min(lo, value);
      hi = math.max(hi, value);
    }
    if (lo > hi) {
      lo = 0;
      hi = 1;
    }
    if (zeroBased) {
      lo = math.min(lo, 0);
      hi = math.max(hi, 0);
    }
    if (lo == hi) {
      if (zeroBased) {
        hi = 1;
      } else {
        final room = math.max(lo.abs() * 0.1, minStep ?? 1e-6);
        lo -= room;
        hi += room;
      }
    }
    lo = min ?? lo;
    hi = max ?? hi;
    if (hi <= lo) {
      if (max != null && min == null) {
        lo = hi - 1;
      } else {
        hi = lo + 1;
      }
    }
    final step = math.max(niceStep((hi - lo) / targetTicks), minStep ?? 0);
    return ChartScale(
      min: min ?? _clean((lo / step + 1e-9).floor() * step),
      max: max ?? _clean((hi / step - 1e-9).ceil() * step),
      step: step,
    );
  }

  /// The value at the bottom.
  final double min;

  /// The value at the top.
  final double max;

  /// The distance between two ticks.
  final double step;

  /// The tick values inside the range, lowest first.
  List<double> get ticks {
    final first = (min / step - 1e-9).ceil();
    final last = (max / step + 1e-9).floor();
    return <double>[for (var i = first; i <= last; i++) _clean(i * step)];
  }

  /// Where [value] sits, 0 at the bottom to 1 at the top. Clamped, so a mark
  /// never leaves the plot.
  double fractionOf(double value) => ((value - min) / (max - min)).clamp(0.0, 1.0);

  /// Removes binary noise such as 0.30000000000000004, and negative zero.
  static double _clean(double value) => double.parse(value.toStringAsPrecision(12)) + 0.0;

  @override
  bool operator ==(Object other) =>
      other is ChartScale && other.min == min && other.max == max && other.step == step;

  @override
  int get hashCode => Object.hash(min, max, step);

  @override
  String toString() => 'ChartScale($min..$max by $step)';
}
