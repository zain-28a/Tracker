import 'dart:math' as math;

/// The few statistics the insights rest on. Rank-based throughout, so that
/// one wild day does not decide the answer.

/// The mean of [values], which must not be empty.
double meanOf(Iterable<double> values) {
  var sum = 0.0;
  var count = 0;
  for (final value in values) {
    sum += value;
    count++;
  }
  return sum / count;
}

/// The median of [values], which must not be empty.
double medianOf(Iterable<double> values) {
  final sorted = values.toList()..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}

/// The rank of each value from 1; equal values share their mean rank.
List<double> ranksOf(List<double> values) {
  final order = List<int>.generate(values.length, (i) => i)
    ..sort((a, b) => values[a].compareTo(values[b]));
  final ranks = List<double>.filled(values.length, 0);
  for (var i = 0; i < order.length;) {
    var end = i;
    while (end + 1 < order.length && values[order[end + 1]] == values[order[i]]) {
      end++;
    }
    for (var j = i; j <= end; j++) {
      ranks[order[j]] = (i + end) / 2 + 1;
    }
    i = end + 1;
  }
  return ranks;
}

/// Pearson's correlation; 0 when either side does not vary.
double correlation(List<double> a, List<double> b) {
  assert(a.length == b.length);
  if (a.length < 2) return 0;
  final meanA = meanOf(a);
  final meanB = meanOf(b);
  var product = 0.0;
  var squareA = 0.0;
  var squareB = 0.0;
  for (var i = 0; i < a.length; i++) {
    final da = a[i] - meanA;
    final db = b[i] - meanB;
    product += da * db;
    squareA += da * da;
    squareB += db * db;
  }
  if (squareA <= 1e-12 || squareB <= 1e-12) return 0;
  return (product / math.sqrt(squareA * squareB)).clamp(-1.0, 1.0);
}

/// Spearman's rank correlation.
double rankCorrelation(List<double> a, List<double> b) => correlation(ranksOf(a), ranksOf(b));

/// The chance of a standard normal value at least as far from 0 as [z].
double twoSidedP(double z) {
  final x = z.abs() / math.sqrt2;
  // Complementary error function, Numerical Recipes' Chebyshev fit.
  final t = 1 / (1 + 0.5 * x);
  const coefficients = <double>[
    -1.26551223, 1.00002368, 0.37409196, 0.09678418, -0.18628806, //
    0.27886807, -1.13520398, 1.48851587, -0.82215223, 0.17087277,
  ];
  var sum = 0.0;
  for (final c in coefficients.reversed) {
    sum = sum * t + c;
  }
  return (t * math.exp(-x * x + sum)).clamp(0.0, 1.0);
}

/// Two-sided p of the rank-sum (Mann-Whitney) test that [a] and [b] come from
/// the same place, by the normal approximation with tie correction.
double rankSumP(List<double> a, List<double> b) {
  if (a.isEmpty || b.isEmpty) return 1;
  final all = <double>[...a, ...b];
  final ranks = ranksOf(all);
  var rankSum = 0.0;
  for (var i = 0; i < a.length; i++) {
    rankSum += ranks[i];
  }
  final n = all.length;
  final u = rankSum - a.length * (a.length + 1) / 2;
  final counts = <double, int>{};
  for (final value in all) {
    counts[value] = (counts[value] ?? 0) + 1;
  }
  final ties = counts.values.fold<double>(0, (sum, t) => sum + (t * t * t - t));
  final variance = a.length * b.length / 12 * ((n + 1) - ties / (n * (n - 1)));
  if (variance <= 1e-12) return 1;
  final distance = math.max(0, (u - a.length * b.length / 2).abs() - 0.5);
  return twoSidedP(distance / math.sqrt(variance));
}

/// Which of [pValues] stay believable when all of them were tried, by the
/// Benjamini-Hochberg rule at [rate].
List<bool> survivors(List<double> pValues, {double rate = 0.05}) {
  final order = List<int>.generate(pValues.length, (i) => i)
    ..sort((a, b) => pValues[a].compareTo(pValues[b]));
  var last = -1;
  for (var i = 0; i < order.length; i++) {
    if (pValues[order[i]] <= rate * (i + 1) / order.length) last = i;
  }
  final kept = List<bool>.filled(pValues.length, false);
  for (var i = 0; i <= last; i++) {
    kept[order[i]] = true;
  }
  return kept;
}

/// The median slope between all pairs of points (Theil-Sen).
double medianSlope(List<double> x, List<double> y) {
  final slopes = <double>[
    for (var i = 0; i < x.length; i++)
      for (var j = i + 1; j < x.length; j++)
        if (x[j] != x[i]) (y[j] - y[i]) / (x[j] - x[i]),
  ];
  return slopes.isEmpty ? 0 : medianOf(slopes);
}

/// Two-sided p of the Mann-Kendall test that [y], in order of time, neither
/// rises nor falls.
double trendP(List<double> y) {
  final n = y.length;
  if (n < 3) return 1;
  var s = 0;
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      s += y[j].compareTo(y[i]).sign;
    }
  }
  final counts = <double, int>{};
  for (final value in y) {
    counts[value] = (counts[value] ?? 0) + 1;
  }
  final ties = counts.values.fold<double>(0, (sum, t) => sum + t * (t - 1) * (2 * t + 5));
  final variance = (n * (n - 1) * (2 * n + 5) - ties) / 18;
  if (variance <= 0 || s == 0) return 1;
  return twoSidedP((s.abs() - 1) / math.sqrt(variance));
}
