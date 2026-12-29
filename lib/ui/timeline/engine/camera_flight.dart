import 'dart:math' as math;

import 'timeline_viewport.dart';

/// The path of the camera between two views.
///
/// A short move slides, a change of level zooms, and a long journey rises,
/// travels and comes down again, so the eye can follow where it went. This is
/// the smooth zoom and pan of van Wijk and Nuij (2003): the perceived speed is
/// constant along the path. A spring drives the progress.
class CameraFlight {
  /// Plans the path from [from] to [to]. Both must have the same width.
  factory CameraFlight(TimelineViewport from, TimelineViewport to) {
    final w0 = from.spanMs / kMsPerDay;
    final w1 = to.spanMs / kMsPerDay;
    final d = (to.centerMs - from.centerMs) / kMsPerDay;
    // Under a hundredth of a pixel of travel is a pure zoom.
    if (d.abs() < w0 * 1e-5) {
      return CameraFlight._(from, to, w0, d, 0, (math.log(w1 / w0)).abs() / _rho, true);
    }
    final distance = d.abs();
    const rho2 = _rho * _rho;
    final spread = rho2 * rho2 * distance * distance;
    final b0 = (w1 * w1 - w0 * w0 + spread) / (2 * w0 * rho2 * distance);
    final b1 = (w1 * w1 - w0 * w0 - spread) / (2 * w1 * rho2 * distance);
    final r0 = _negativeAsinh(b0);
    final r1 = _negativeAsinh(b1);
    return CameraFlight._(from, to, w0, d, r0, (r1 - r0) / _rho, false);
  }

  const CameraFlight._(this.from, this.to, this._w0, this._d, this._r0, this.length, this._pure);

  /// How strongly long journeys rise. 1.42 is the paper's comfortable value.
  static const double _rho = 1.42;

  /// Where the flight starts.
  final TimelineViewport from;

  /// Where it lands.
  final TimelineViewport to;

  final double _w0, _d, _r0;
  final bool _pure;

  /// The perceived length of the path. A quarter screen is about 0.4, a day
  /// to a year about 4.
  final double length;

  /// The view at [progress], 0 to 1.
  TimelineViewport at(double progress) {
    if (progress <= 0) return from;
    if (progress >= 1) return to;
    if (_pure) {
      return TimelineViewport(
        centerMs: from.centerMs + (to.centerMs - from.centerMs) * progress,
        logScale: from.logScale + (to.logScale - from.logScale) * progress,
        width: to.width,
      );
    }
    final s = progress * length;
    const rho2 = _rho * _rho;
    final travelled = _w0 / rho2 * (_cosh(_r0) * _tanh(_rho * s + _r0) - _sinh(_r0));
    final span = _w0 * _cosh(_r0) / _cosh(_rho * s + _r0);
    return TimelineViewport(
      centerMs: from.centerMs + _d.sign * travelled * kMsPerDay,
      logScale: math.log(to.width / span),
      width: to.width,
    );
  }

  static double _negativeAsinh(double b) => -b.sign * math.log(b.abs() + math.sqrt(b * b + 1));
  static double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
  static double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
  static double _tanh(double x) {
    if (x > 20) return 1;
    if (x < -20) return -1;
    final e = math.exp(2 * x);
    return (e - 1) / (e + 1);
  }
}
