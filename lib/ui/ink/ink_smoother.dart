import 'dart:math' as math;
import 'dart:ui';

import 'ink_stroke.dart';

/// One reading of a pen, finger or mouse, in the canvas's own pixels.
class InkSample {
  /// Creates a reading.
  const InkSample(this.position, this.time, {this.pressure, this.tilt = 0});

  /// Where the pointer is.
  final Offset position;

  /// When it was there, on the clock of the pointer events.
  final Duration time;

  /// How hard it presses, 0 to 1, or `null` when the device cannot tell.
  final double? pressure;

  /// How far it leans, 0 (upright) to 1 (flat).
  final double tilt;
}

/// Steadies a moving pointer.
///
/// A "one euro" filter: a low-pass filter whose cutoff rises with speed.
/// A slow hand, whose tremor shows, is smoothed firmly; a fast one, where a
/// lag would show, hardly at all. The line trails the pointer by about two
/// pixels at any speed, and the live stroke bridges those to the true
/// position, so nothing appears to lag.
///
/// Where the device reports no pressure, a plausible one is derived from
/// speed: a quick line is thinner.
class InkSmoother {
  /// Creates a smoother. A [precise] pointer (a stylus) needs less.
  InkSmoother({required bool precise})
    : _slowCutoff = precise ? 5 : 3,
      _speedGain = precise ? 0.09 : 0.06;

  /// Cutoff in hertz at rest, and its rise per pixel per second.
  final double _slowCutoff;
  final double _speedGain;

  static const double _speedCutoff = 6;
  static const double _pressureCutoff = 12;

  /// Speed, in pixels per second, at which a simulated line is thinnest.
  static const double _fastSpeed = 2200;

  Offset? _position;
  Offset _raw = Offset.zero;
  Duration _time = Duration.zero;
  Offset _velocity = Offset.zero;
  double _pressure = 0.5;

  /// Takes the next reading and returns the steadied point, in the same
  /// pixels as the reading.
  InkPoint add(InkSample sample) {
    final last = _position;
    if (last == null) {
      _position = _raw = sample.position;
      _time = sample.time;
      _pressure = sample.pressure ?? 0.5;
      return _point(sample);
    }
    // Readings can share a time stamp when the platform batches them.
    final elapsed = (sample.time - _time).inMicroseconds / Duration.microsecondsPerSecond;
    final dt = elapsed.clamp(0.001, 0.1);
    final rate = (sample.position - _raw) / dt;
    _velocity += (rate - _velocity) * _weight(_speedCutoff, dt);
    final cutoff = _slowCutoff + _speedGain * _velocity.distance;
    final position = last + (sample.position - last) * _weight(cutoff, dt);
    final pressure = sample.pressure ?? _pressureFromSpeed(_velocity.distance);
    _pressure += (pressure - _pressure) * _weight(_pressureCutoff, dt);
    _position = position;
    _raw = sample.position;
    if (sample.time > _time) _time = sample.time;
    return _point(sample);
  }

  /// The latest reading itself, unsmoothed, with the smoothed pressure.
  InkPoint tip(double tilt) => InkPoint(_raw.dx, _raw.dy, pressure: _pressure, tilt: tilt);

  InkPoint _point(InkSample sample) =>
      InkPoint(_position!.dx, _position!.dy, pressure: _pressure, tilt: sample.tilt);

  static double _pressureFromSpeed(double speed) =>
      0.6 - 0.28 * math.sqrt((speed / _fastSpeed).clamp(0.0, 1.0));

  static double _weight(double cutoff, double dt) {
    final k = 2 * math.pi * cutoff * dt;
    return k / (k + 1);
  }
}
