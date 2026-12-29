import 'dart:math' as math;

/// The index in [values] closest to [index] that holds a value, preferring
/// the earlier one on a tie. `null` when nothing holds a value.
int? nearestWithValue(List<double?> values, int index) {
  if (values.isEmpty) return null;
  final start = index.clamp(0, values.length - 1);
  for (var d = 0; d < values.length; d++) {
    final before = start - d;
    final after = start + d;
    if (before >= 0 && values[before] != null) return before;
    if (after < values.length && values[after] != null) return after;
  }
  return null;
}

/// Splits [values] into runs of consecutive indexes that hold a value, so a
/// line breaks where there is no data. With [bridge] the gaps are ignored and
/// there is one run.
List<List<int>> valueRuns(List<double?> values, {bool bridge = false}) {
  final runs = <List<int>>[];
  var open = false;
  for (var i = 0; i < values.length; i++) {
    if (values[i] == null) {
      open = open && bridge;
      continue;
    }
    if (open) {
      runs.last.add(i);
    } else {
      runs.add(<int>[i]);
      open = true;
    }
  }
  return runs;
}

/// Which axis labels fit without touching.
///
/// Label i is [widths] i wide (0 for no label), centred on [centers] i and
/// kept between 0 and [bounds], as it is drawn. The last label is always
/// kept, because it names the present, and the others are spaced evenly back
/// from it.
List<int> visibleLabels(
  List<double> widths,
  List<double> centers, {
  required double bounds,
  double gap = 8,
}) {
  assert(widths.length == centers.length);
  final labelled = <int>[
    for (var i = 0; i < widths.length; i++)
      if (widths[i] > 0) i,
  ];
  double leftOf(int i) => clampedLeft(centers[i], widths[i], bounds);
  for (var stride = 1; stride < labelled.length; stride++) {
    final kept = <int>[for (var k = labelled.length - 1; k >= 0; k -= stride) labelled[k]];
    var fits = true;
    for (var k = 1; k < kept.length && fits; k++) {
      fits = leftOf(kept[k]) + widths[kept[k]] + gap <= leftOf(kept[k - 1]);
    }
    if (fits) return kept.reversed.toList();
  }
  return <int>[if (labelled.isNotEmpty) labelled.last];
}

/// The left edge of a box of [width] centred on [center] and kept between 0
/// and [bounds]. A box wider than the bounds starts at 0.
double clampedLeft(double center, double width, double bounds) =>
    (center - width / 2).clamp(0.0, math.max(0.0, bounds - width));
