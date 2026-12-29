import 'dart:math' as math;

import 'timeline_viewport.dart';

/// How much detail the timeline shows, from coarse to fine.
///
/// A band follows the density of time on screen, not the width of the
/// screen: a laptop showing a week has room for hours.
enum TimelineBand {
  /// Months are the smallest mark.
  year,

  /// Weeks and days are marks, activity is one bar a day.
  month,

  /// Days have names.
  week,

  /// Hours appear.
  day,

  /// Every hour is named.
  hours,
}

/// The boundaries between bands, with hysteresis.
abstract final class DetailBands {
  /// Pixels per day at the lower edge of month, week, day and hours.
  static const List<double> edges = <double>[6.5, 30, 150, 700];

  /// How far past an edge the zoom has to go before the band changes, as a
  /// fraction: a finger resting on an edge never makes it flicker.
  static const double hysteresis = 0.08;

  /// The band at [pxPerDay], given the one shown before.
  static TimelineBand resolve(double pxPerDay, [TimelineBand? previous]) {
    var index = 0;
    for (var i = 0; i < edges.length; i++) {
      final wasAbove = previous != null && previous.index > i;
      final wasBelow = previous != null && previous.index <= i;
      final edge =
          edges[i] *
          (wasAbove
              ? 1 - hysteresis
              : wasBelow
              ? 1 + hysteresis
              : 1);
      if (pxPerDay >= edge) index = i + 1;
    }
    return TimelineBand.values[index];
  }
}

/// The five spans worth stopping at. The zoom settles on one after a pinch
/// that ends close to it, and a level control can ask for one.
enum TimelineLevel {
  /// Six hours across the screen.
  hours(0.25),

  /// One day.
  day(1),

  /// Seven days.
  week(7),

  /// One month.
  month(30.44),

  /// One year.
  year(365.25);

  const TimelineLevel(this.days);

  /// How many days it shows across the screen.
  final double days;

  /// The zoom that shows it across [width], as a logarithm.
  double logScaleFor(double width) => math.log(width / days);

  /// A pinch settles on a level only when it ends within this fraction.
  static const double snapRange = 0.08;

  /// The level nearest to [viewport].
  static TimelineLevel nearest(TimelineViewport viewport) {
    var best = TimelineLevel.hours;
    var distance = double.infinity;
    for (final level in values) {
      final d = (level.logScaleFor(viewport.width) - viewport.logScale).abs();
      if (d < distance) {
        distance = d;
        best = level;
      }
    }
    return best;
  }

  /// The level a pinch that ended at [viewport] should settle on, or null
  /// when none is close enough or it is already there.
  static TimelineLevel? snapFor(TimelineViewport viewport) {
    final level = nearest(viewport);
    final distance = (level.logScaleFor(viewport.width) - viewport.logScale).abs();
    return distance > 1e-4 && distance <= math.log(1 + snapRange) ? level : null;
  }
}
