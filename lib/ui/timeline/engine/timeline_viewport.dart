import 'dart:math' as math;

/// Milliseconds in 24 hours. Scales are expressed in pixels per this day,
/// whatever the length of a given calendar day.
const double kMsPerDay = 86400000;

/// A smooth ramp from 0 at [from] to 1 at [to] (either may be the larger).
double smoothRamp(double value, double from, double to) {
  final t = ((value - from) / (to - from)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Which part of time a strip [width] pixels wide shows, and how large.
///
/// Time is milliseconds since the epoch as a double, x is logical pixels from
/// the left edge, and time always runs left to right. The zoom is held as a
/// logarithm so that equal steps feel equal at every level.
class TimelineViewport {
  /// Shows [centerMs] in the middle at exp([logScale]) pixels per day.
  const TimelineViewport({required this.centerMs, required this.logScale, required this.width});

  /// Shows [spanMs] across [width], centred on [centerMs].
  factory TimelineViewport.showing({
    required double centerMs,
    required double spanMs,
    required double width,
  }) => TimelineViewport(
    centerMs: centerMs,
    logScale: math.log(width / spanMs * kMsPerDay),
    width: width,
  );

  /// The instant in the middle.
  final double centerMs;

  /// Natural logarithm of [pxPerDay].
  final double logScale;

  /// The width of the strip in logical pixels.
  final double width;

  /// How many pixels 24 hours take.
  double get pxPerDay => math.exp(logScale);

  /// How many pixels a millisecond takes.
  double get pxPerMs => pxPerDay / kMsPerDay;

  /// How much time is on screen.
  double get spanMs => width / pxPerMs;

  /// The instant at the left edge.
  double get startMs => centerMs - spanMs / 2;

  /// The instant at the right edge.
  double get endMs => centerMs + spanMs / 2;

  /// Where [ms] falls on screen.
  double xOf(double ms) => width / 2 + (ms - centerMs) * pxPerMs;

  /// The instant under [x].
  double msAt(double x) => centerMs + (x - width / 2) / pxPerMs;

  /// The same zoom with [ms] placed under [x].
  TimelineViewport placing(double ms, double x) => placingAtScale(ms, x, logScale);

  /// Zoom [log] with [ms] placed under [x]: how a pinch keeps the instant
  /// between the fingers where it is.
  TimelineViewport placingAtScale(double ms, double x, double log) => TimelineViewport(
    centerMs: ms - (x - width / 2) / (math.exp(log) / kMsPerDay),
    logScale: log,
    width: width,
  );

  /// Moves the content by [dx] pixels: positive drags the past into view.
  TimelineViewport panBy(double dx) =>
      TimelineViewport(centerMs: centerMs - dx / pxPerMs, logScale: logScale, width: width);

  /// Zooms by exp([logDelta]) and keeps the instant under [focalX] still.
  TimelineViewport zoomAbout(double focalX, double logDelta) =>
      placingAtScale(msAt(focalX), focalX, logScale + logDelta);

  /// The same instant and zoom in a strip of another [width].
  TimelineViewport withWidth(double width) =>
      TimelineViewport(centerMs: centerMs, logScale: logScale, width: width);

  @override
  bool operator ==(Object other) =>
      other is TimelineViewport &&
      other.centerMs == centerMs &&
      other.logScale == logScale &&
      other.width == width;

  @override
  int get hashCode => Object.hash(centerMs, logScale, width);

  @override
  String toString() =>
      'TimelineViewport(${DateTime.fromMillisecondsSinceEpoch(centerMs.round())}, '
      '${pxPerDay.toStringAsFixed(2)} px/day, $width px)';
}

/// The elastic give past a limit, as on a scroll view.
///
/// [over] is how far the finger went past the limit, [dimension] the size of
/// the thing that stretches. The slope starts at 0.52 and falls off as
/// 0.52 x (1 - stretch / dimension)², so the stretch never reaches it.
abstract final class RubberBand {
  static const double _friction = 0.52;

  /// The visible stretch for [over].
  static double stretch(double over, double dimension) {
    final distance = over.abs();
    return over.sign * dimension * (1 - 1 / (1 + _friction * distance / dimension));
  }

  /// The finger travel that shows [stretch]: the inverse, for a finger that
  /// catches the content while it is stretched.
  static double travel(double stretch, double dimension) {
    final part = (stretch.abs() / dimension).clamp(0.0, 0.98);
    return stretch.sign * dimension * part / (1 - part) / _friction;
  }
}

/// How far the timeline zooms and pans.
class TimelineLimits {
  /// Limits the centre to [firstMs]..[lastMs] and the zoom to
  /// [minPxPerDay]..[maxPxPerDay].
  TimelineLimits({
    required this.firstMs,
    required this.lastMs,
    this.minPxPerDay = 0.5,
    this.maxPxPerDay = 5400,
  }) : assert(firstMs <= lastMs),
       assert(minPxPerDay < maxPxPerDay),
       minLog = math.log(minPxPerDay),
       maxLog = math.log(maxPxPerDay);

  /// The earliest instant that can be centred.
  final double firstMs;

  /// The latest instant that can be centred.
  final double lastMs;

  /// The smallest zoom: over two years across a phone.
  final double minPxPerDay;

  /// The largest zoom: under two hours across a phone.
  final double maxPxPerDay;

  /// [minPxPerDay] as a logarithm.
  final double minLog;

  /// [maxPxPerDay] as a logarithm.
  final double maxLog;

  /// How far the zoom stretches past a limit, in log units.
  static const double _logStretch = 0.5;

  /// [viewport] inside the limits, keeping the instant under [focalX] still
  /// while the zoom is corrected.
  TimelineViewport clamp(TimelineViewport viewport, {double? focalX}) {
    final x = focalX ?? viewport.width / 2;
    final log = viewport.logScale.clamp(minLog, maxLog);
    final zoomed = log == viewport.logScale
        ? viewport
        : viewport.placingAtScale(viewport.msAt(x), x, log);
    return TimelineViewport(
      centerMs: zoomed.centerMs.clamp(firstMs, lastMs),
      logScale: log,
      width: viewport.width,
    );
  }

  /// Whether [viewport] is inside the limits, give or take a hair.
  bool allows(TimelineViewport viewport) =>
      viewport.logScale >= minLog - 1e-6 &&
      viewport.logScale <= maxLog + 1e-6 &&
      viewport.centerMs >= firstMs - 1 / viewport.pxPerMs &&
      viewport.centerMs <= lastMs + 1 / viewport.pxPerMs;

  /// The zoom to show for the zoom the fingers ask for: elastic past the
  /// limits.
  double bandLog(double raw) {
    if (raw > maxLog) return maxLog + RubberBand.stretch(raw - maxLog, _logStretch);
    if (raw < minLog) return minLog + RubberBand.stretch(raw - minLog, _logStretch);
    return raw;
  }

  /// The inverse of [bandLog].
  double unbandLog(double shown) {
    if (shown > maxLog) return maxLog + RubberBand.travel(shown - maxLog, _logStretch);
    if (shown < minLog) return minLog + RubberBand.travel(shown - minLog, _logStretch);
    return shown;
  }

  /// [raw] with its centre held elastically at the ends of the range.
  TimelineViewport bandCenter(TimelineViewport raw) => _mapOver(raw, RubberBand.stretch);

  /// The inverse of [bandCenter].
  TimelineViewport unbandCenter(TimelineViewport shown) => _mapOver(shown, RubberBand.travel);

  TimelineViewport _mapOver(TimelineViewport v, double Function(double, double) map) {
    final edge = v.centerMs.clamp(firstMs, lastMs);
    final over = (v.centerMs - edge) * v.pxPerMs;
    if (over == 0 || v.width == 0) return v;
    return TimelineViewport(
      centerMs: edge + map(over, v.width) / v.pxPerMs,
      logScale: v.logScale,
      width: v.width,
    );
  }
}
