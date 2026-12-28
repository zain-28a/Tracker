import 'feedback_service.dart';

/// Keeps the tokens that repeat during a gesture from running together into a
/// buzz. Every other token always passes.
class FeedbackRateLimiter {
  /// Creates a limiter. [elapsed] is a clock that only moves forward; the
  /// default measures real time and tests pass their own.
  FeedbackRateLimiter({Duration Function()? elapsed}) : _elapsed = elapsed ?? _monotonicClock();

  /// The shortest time between two [FeedbackToken.tick]s.
  static const Duration tickInterval = Duration(milliseconds: 40);

  /// The shortest time between two [FeedbackToken.scrubTick]s.
  static const Duration scrubTickInterval = Duration(milliseconds: 50);

  /// The time between two [FeedbackToken.resist]s at the start of a pull. It
  /// shrinks to [resistIntervalAtThreshold] as the intensity rises.
  static const Duration resistIntervalAtRest = Duration(milliseconds: 140);

  /// The time between two [FeedbackToken.resist]s at full intensity.
  static const Duration resistIntervalAtThreshold = Duration(milliseconds: 50);

  final Duration Function() _elapsed;
  final Map<FeedbackToken, Duration> _lastPlayed = <FeedbackToken, Duration>{};

  /// Whether [token] may play now. A yes counts as played.
  bool allow(FeedbackToken token, {double intensity = 1}) {
    final interval = switch (token) {
      FeedbackToken.tick => tickInterval,
      FeedbackToken.scrubTick => scrubTickInterval,
      FeedbackToken.resist =>
        resistIntervalAtRest + (resistIntervalAtThreshold - resistIntervalAtRest) * intensity,
      _ => null,
    };
    if (interval == null) return true;
    final now = _elapsed();
    final last = _lastPlayed[token];
    if (last != null && now - last < interval) return false;
    _lastPlayed[token] = now;
    return true;
  }

  static Duration Function() _monotonicClock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }
}
