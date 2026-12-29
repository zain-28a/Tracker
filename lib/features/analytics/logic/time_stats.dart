import 'dart:math' as math;

/// The average of a set of clock times and how closely they keep to it.
///
/// Times are compared round the clock, so 23:50 and 00:10 average to midnight
/// and not to noon.
class ClockStats {
  const ClockStats._({required this.mean, required this.spread, required this.count});

  /// Works out the statistics of [minutes] since midnight. `null` when there
  /// are none, or when they are spread so evenly round the clock that no time
  /// is their average.
  static ClockStats? of(Iterable<double> minutes) {
    var x = 0.0;
    var y = 0.0;
    var count = 0;
    for (final m in minutes) {
      final angle = m / _day * 2 * math.pi;
      x += math.cos(angle);
      y += math.sin(angle);
      count++;
    }
    if (count == 0 || math.sqrt(x * x + y * y) / count < 0.05) return null;
    final centre = math.atan2(y, x) / (2 * math.pi) * _day;
    // The arithmetic mean of the distances from the centre is exact, where
    // the angle alone leans toward clusters.
    var shift = 0.0;
    for (final m in minutes) {
      shift += _offset(m, centre);
    }
    final mean = (centre + shift / count) % _day;
    var away = 0.0;
    for (final m in minutes) {
      away += _offset(m, mean).abs();
    }
    return ClockStats._(mean: mean, spread: away / count, count: count);
  }

  static const double _day = 24 * 60;

  static double _offset(double minutes, double centre) =>
      (minutes - centre + _day / 2) % _day - _day / 2;

  /// The average time, in minutes since midnight.
  final double mean;

  /// How far a time is from [mean] on average, in minutes.
  final double spread;

  /// How many times there were.
  final int count;
}

/// Minutes since midnight of [instant] on the local clock.
double clockMinutes(DateTime instant) {
  final local = instant.toLocal();
  return local.hour * 60 + local.minute + local.second / 60;
}
