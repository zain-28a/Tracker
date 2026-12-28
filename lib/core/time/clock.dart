/// Tells the current time. Injected everywhere "now" is needed, so tests can
/// set the time and nothing in the app calls `DateTime.now()` directly.
abstract interface class Clock {
  /// The current instant, in local time.
  DateTime now();
}

/// The device's clock.
class SystemClock implements Clock {
  /// Creates the device clock.
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock that shows the time it was given until it is moved. For tests and
/// previews.
class FixedClock implements Clock {
  /// Creates a clock stopped at [time].
  FixedClock(this.time);

  /// The instant [now] returns.
  DateTime time;

  @override
  DateTime now() => time;

  /// Moves the clock forward by [duration].
  void advance(Duration duration) => time = time.add(duration);
}
