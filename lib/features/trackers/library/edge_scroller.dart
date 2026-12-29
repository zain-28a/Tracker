import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Scrolls a list while something is held near its top or bottom edge, the
/// faster the nearer.
class EdgeScroller {
  /// Creates a scroller for [scrollable], whose view is covered by [insets].
  EdgeScroller({required TickerProvider vsync, required this.scrollable, required this.insets}) {
    _ticker = vsync.createTicker(_tick);
  }

  /// The scroll view, looked up when needed.
  final ScrollableState? Function() scrollable;

  /// The parts of the view that bars cover.
  final EdgeInsets Function() insets;

  /// How far from an edge the scrolling begins.
  static const double _edge = 64;

  /// Pixels per second right at the edge.
  static const double _maxSpeed = 1100;

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  Offset _pointer = Offset.zero;

  /// Takes the finger's new global position.
  void follow(Offset pointer) {
    _pointer = pointer;
    if (_ticker.isActive || _speed == 0) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  /// Stops scrolling.
  void stop() => _ticker.stop();

  /// Frees the ticker.
  void dispose() => _ticker.dispose();

  /// Pixels per second, negative upwards.
  double get _speed {
    final viewport = scrollable()?.context.findRenderObject();
    if (viewport is! RenderBox) return 0;
    final visible = insets().deflateRect(viewport.localToGlobal(Offset.zero) & viewport.size);
    final above = visible.top + _edge - _pointer.dy;
    final below = _pointer.dy - (visible.bottom - _edge);
    if (above > 0) return -_maxSpeed * (above / _edge).clamp(0.0, 1.0);
    if (below > 0) return _maxSpeed * (below / _edge).clamp(0.0, 1.0);
    return 0;
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    final position = scrollable()?.position;
    final speed = _speed;
    if (position == null || speed == 0) {
      _ticker.stop();
      return;
    }
    final target = (position.pixels + speed * dt).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target != position.pixels) position.jumpTo(target);
  }
}
