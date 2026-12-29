import 'package:flutter/widgets.dart';

import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';

/// The first appearance of a chart: it plays once per visit, never on every
/// rebuild or return.
///
/// Full motion draws the chart in; reduced motion fades the finished chart
/// in; minimal motion shows it at once.
class ChartEntrance {
  /// Creates an entrance that has not played yet.
  ChartEntrance({required TickerProvider vsync}) : _controller = AnimationController(vsync: vsync);

  final AnimationController _controller;
  bool _fades = false;
  bool _started = false;

  /// Whether the entrance has begun (or was skipped).
  bool get hasStarted => _started;

  /// The raw progress, 0 to 1.
  Animation<double> get progress => _controller.view;

  /// How much of the chart is drawn, 0 to 1. Always 1 when motion is reduced.
  double get drawn => _fades ? 1 : _controller.value;

  /// The opacity of the chart. Always 1 at full motion once started.
  double get opacity => _fades ? _controller.value : 1;

  /// Plays the entrance unless it has begun already.
  ///
  /// With a [visitKey] the visit is remembered in the route's [PageStorage],
  /// so a chart that is scrolled away, disposed and built again does not draw
  /// itself a second time. The key must be unique within the route.
  void start(BuildContext context, {Object? visitKey, Duration duration = AppDurations.chartDraw}) {
    final policy = MotionPolicy.of(context);
    if (_started) {
      if (policy.isMinimal) _controller.value = 1;
      return;
    }
    _started = true;
    var seen = false;
    if (visitKey != null) {
      final bucket = PageStorage.maybeOf(context);
      final id = ('chartEntrance', visitKey);
      seen = bucket?.readState(context, identifier: id) == true;
      bucket?.writeState(context, true, identifier: id);
    }
    if (seen || !policy.animates) {
      _controller.value = 1;
      return;
    }
    _fades = !policy.allowsSpatial;
    _controller
      ..duration = policy.duration(duration, reduced: AppDurations.reducedFade)
      ..forward();
  }

  /// Releases the ticker.
  void dispose() => _controller.dispose();
}

/// Shows [child] as far as [entrance] has come: uncovered from the left by a
/// moving clip, or faded in. The child is neither rebuilt nor repainted.
class ChartReveal extends StatelessWidget {
  /// Reveals [child]. With [clips] false only the fade of reduced motion is
  /// applied, for charts that draw their own entrance.
  const ChartReveal({super.key, required this.entrance, this.clips = true, required this.child});

  /// The entrance to follow.
  final ChartEntrance entrance;

  /// Whether to uncover the child from the left.
  final bool clips;

  /// The chart layer.
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _EntranceOpacity(entrance),
    child: ClipRect(clipper: clips ? _RevealClipper(entrance) : const _NoClipper(), child: child),
  );
}

class _EntranceOpacity extends Animation<double> with AnimationWithParentMixin<double> {
  _EntranceOpacity(this.entrance);

  final ChartEntrance entrance;

  @override
  Animation<double> get parent => entrance.progress;

  @override
  double get value => entrance.opacity;
}

/// Marks may stick out of the plot a little (the last point's halo).
const double _overhang = 24;

class _RevealClipper extends CustomClipper<Rect> {
  _RevealClipper(this.entrance) : super(reclip: entrance.progress);

  final ChartEntrance entrance;

  @override
  Rect getClip(Size size) {
    final full = (Offset.zero & size).inflate(_overhang);
    final shown = AppCurves.standard.transform(entrance.drawn.clamp(0.0, 1.0));
    if (shown >= 1) return full;
    return Rect.fromLTRB(shown <= 0 ? 0 : full.left, full.top, size.width * shown, full.bottom);
  }

  @override
  bool shouldReclip(_RevealClipper oldClipper) => oldClipper.entrance != entrance;
}

class _NoClipper extends CustomClipper<Rect> {
  const _NoClipper();

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(_overhang);

  @override
  bool shouldReclip(_NoClipper oldClipper) => false;
}

/// Moves a chart from one state of its data to the next.
///
/// When only heights change they glide to their new places. When the axis
/// itself changes (another period) the old chart fades out before the new one
/// fades in, because sliding between unrelated points would tell a false
/// story. A change in the middle of a change continues from what is on screen.
class ChartMorph<T> extends ChangeNotifier {
  /// Starts at rest on [value]. [lerp] blends two states that share a domain.
  ChartMorph({required TickerProvider vsync, required T value, required this.lerp})
    : _from = value,
      _to = value,
      _controller = AnimationController(vsync: vsync, value: 1) {
    _controller.addListener(notifyListeners);
  }

  /// Blends two states that share a domain.
  final T Function(T a, T b, double t) lerp;

  final AnimationController _controller;
  T _from;
  T _to;
  bool _swaps = false;

  /// The state being moved to, or rested on.
  T get target => _to;

  /// The state being left.
  T get source => _from;

  /// The progress of the change, 0 to 1.
  double get progress =>
      _swaps ? _controller.value : AppCurves.standard.transform(_controller.value);

  /// What to draw now, and at what opacity.
  (T, double) get frame {
    final t = _controller.value;
    if (t >= 1) return (_to, 1);
    if (!_swaps) return (lerp(_from, _to, progress), 1);
    return t < AppCurves.swapOut.end
        ? (_from, 1 - AppCurves.swapOut.transform(t))
        : (_to, AppCurves.swapIn.transform(t));
  }

  /// Moves to [next]. [sameDomain] says whether only heights changed.
  void retarget(T next, {required bool sameDomain, required MotionPolicy policy}) {
    if (!policy.animates) return jumpTo(next);
    final (shown, opacity) = frame;
    _from = shown;
    _to = next;
    _swaps = !sameDomain || !policy.allowsSpatial || opacity < 1;
    _controller
      ..duration = policy.duration(AppDurations.medium, reduced: AppDurations.reducedFade)
      ..forward(from: _swaps ? (1 - opacity) * AppCurves.swapOut.end : 0);
  }

  /// Shows [next] at once.
  void jumpTo(T next) {
    _from = next;
    _to = next;
    _controller.value = 1;
    notifyListeners();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
