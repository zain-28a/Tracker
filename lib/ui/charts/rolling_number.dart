import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import 'rolling_model.dart';
import 'rolling_render.dart';

/// A number whose digits roll to each new value, place by place.
///
/// Digits roll up when the value grows and down when it falls. The motion
/// never overshoots, and a change in the middle of a roll carries on from
/// what is on screen. Every digit takes the same width, and the figure is
/// laid out left to right in every language.
///
/// Under reduced motion the old and the new number cross-fade; at minimal
/// motion the number simply changes.
///
/// The figure is painted, so tests find it with `find.bySemanticsLabel`, not
/// `find.text`.
class RollingNumber extends StatefulWidget {
  /// Creates a figure showing [value].
  const RollingNumber({
    super.key,
    required this.value,
    required this.style,
    this.format = AppFormat.number,
    this.scrubbing = false,
    this.rollFrom,
    this.duration = AppDurations.roll,
    this.semanticLabel,
  });

  /// The number.
  final num value;

  /// The text style; use one of the figure styles of `AppText`.
  final TextStyle style;

  /// Writes the number with Western digits, grouped by commas, with a point.
  final String Function(num value) format;

  /// While true, changes show at once: a finger on a chart needs the figure
  /// to keep up with it.
  final bool scrubbing;

  /// Rolls in from this value when first built, instead of standing still.
  final num? rollFrom;

  /// How long a roll takes.
  final Duration duration;

  /// What assistive technology reads. The formatted number when `null`.
  final String? semanticLabel;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber>
    with SingleTickerProviderStateMixin, _RollingState {
  late num _shown = widget.rollFrom ?? widget.value;

  @override
  String get initialText => widget.format(_shown);

  @override
  List<RollingSlot> parse(String text) => numberSlots(text);

  void _update({required bool animates}) {
    final direction = widget.value.compareTo(_shown);
    _shown = widget.value;
    change(
      widget.format(widget.value),
      direction: direction,
      duration: animates ? widget.duration : Duration.zero,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown != widget.value) _update(animates: true);
  }

  @override
  void didUpdateWidget(RollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update(animates: !widget.scrubbing);
  }

  @override
  Widget build(BuildContext context) =>
      figure(context, style: widget.style, semanticLabel: widget.semanticLabel);
}

/// A running or paused timer, `01:24:10`, in which only the digits that
/// change roll, briefly, on the second.
///
/// It counts nothing itself: at each second boundary it asks [elapsed], so it
/// is right after the app was in the background. It sleeps while paused,
/// while the app is in the background and while its route or tab is hidden.
class RollingClock extends StatefulWidget {
  /// Creates a clock that shows [elapsed].
  const RollingClock({
    super.key,
    required this.elapsed,
    required this.running,
    required this.style,
    this.padHours = true,
    this.semanticLabel,
  });

  /// The time to show, computed from the stored start of the timer.
  final ValueGetter<Duration> elapsed;

  /// Whether the time moves on.
  final bool running;

  /// The text style; use one of the figure styles of `AppText`.
  final TextStyle style;

  /// Whether hours are always shown, with two digits.
  final bool padHours;

  /// What assistive technology reads. The shown time when `null`.
  final String? semanticLabel;

  @override
  State<RollingClock> createState() => _RollingClockState();
}

class _RollingClockState extends State<RollingClock>
    with SingleTickerProviderStateMixin, _RollingState {
  late final AppLifecycleListener _lifecycle;
  late Duration _shown = widget.elapsed();
  Timer? _timer;
  bool _visible = true;

  /// Below this a wake-up is not worth scheduling; the next frame is later.
  static const Duration _shortestWait = Duration(milliseconds: 16);

  @override
  String get initialText => AppFormat.timer(_shown, padHours: widget.padHours);

  @override
  List<RollingSlot> parse(String text) => clockSlots(text);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onPause: () => _timer?.cancel(), onResume: _tick);
  }

  void _tick() {
    if (!mounted) return;
    setState(_refresh);
    _schedule();
  }

  void _refresh() {
    final now = widget.elapsed();
    final direction = now.compareTo(_shown);
    _shown = now;
    change(
      AppFormat.timer(now, padHours: widget.padHours),
      direction: direction,
      duration: AppDurations.base,
    );
  }

  void _schedule() {
    _timer?.cancel();
    if (!widget.running || !_visible) return;
    const second = Duration.microsecondsPerSecond;
    final wait = Duration(microseconds: second - widget.elapsed().inMicroseconds % second);
    _timer = Timer(wait < _shortestWait ? _shortestWait : wait, _tick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _refresh();
    _schedule();
  }

  @override
  void didUpdateWidget(RollingClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refresh();
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      figure(context, style: widget.style, semanticLabel: widget.semanticLabel);
}

/// What a rolling number and a rolling clock share: the current text, the
/// model on its way to it and the controller that moves it.
mixin _RollingState<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController _controller = AnimationController(vsync: this, value: 1);

  /// An ease-out that lands without passing the target, as in the mock.
  late final CurvedAnimation _progress = CurvedAnimation(
    parent: _controller,
    curve: AppCurves.roll,
  );
  late String _text = initialText;
  late RollingModel _model = RollingModel.still(parse(_text));
  RollingModel? _fadesFrom;

  /// The text at the first build.
  String get initialText;

  /// Splits a text into places.
  List<RollingSlot> parse(String text);

  /// Moves to [text]; at once when [duration] is zero.
  void change(String text, {required int direction, required Duration duration}) {
    final policy = MotionPolicy.of(context);
    final jumps = duration == Duration.zero || !policy.animates;
    if (text == _text) {
      // Scrubbing back onto the target of a roll still has to stop it.
      if (jumps && _controller.isAnimating) _controller.value = 1;
      return;
    }
    final slots = parse(text);
    if (jumps) {
      _fadesFrom = null;
      _model = RollingModel.still(slots);
      _controller.value = 1;
    } else if (policy.allowsSpatial) {
      _model = _model.retarget(slots, direction: direction, t: _progress.value);
      _fadesFrom = null;
      _controller
        ..duration = duration
        ..forward(from: 0);
    } else {
      _fadesFrom = RollingModel.still(parse(_text));
      _model = RollingModel.still(slots);
      _controller
        ..duration = AppDurations.reducedFade
        ..forward(from: 0);
    }
    _text = text;
  }

  /// The painted figure with its semantics.
  Widget figure(BuildContext context, {required TextStyle style, String? semanticLabel}) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    return Semantics(
      label: semanticLabel ?? _text,
      textDirection: semanticLabel == null ? TextDirection.ltr : readingDirectionOf(context),
      child: RepaintBoundary(
        child: RollingFigure(
          model: _model,
          fadesFrom: _fadesFrom,
          progress: _progress,
          style: base.copyWith(
            fontFeatures: <FontFeature>[
              ...?base.fontFeatures,
              if (!(base.fontFeatures?.contains(const FontFeature.tabularFigures()) ?? false))
                const FontFeature.tabularFigures(),
            ],
          ),
          scaler: MediaQuery.textScalerOf(context),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }
}
