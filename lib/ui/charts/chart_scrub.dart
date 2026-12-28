import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_rate_limiter.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';

/// How a finger starts to inspect a chart.
enum ScrubActivation {
  /// A horizontal drag anywhere on the chart. The default; vertical drags
  /// still scroll the page.
  drag,

  /// A short hold, then a drag. Use it inside a horizontal pager, which needs
  /// plain horizontal drags for itself.
  hold,
}

/// Which mark of a chart is being inspected, and how its marker moves.
///
/// The value is the selected index, or `null`. [position] glides between
/// indexes without overshoot and [opacity] fades the marker in and out.
class ChartSelection extends ValueNotifier<int?> {
  /// Nothing is selected at first.
  ChartSelection({required TickerProvider vsync})
    : position = SpringController(vsync: vsync),
      opacity = SpringController(vsync: vsync, spring: AppSprings.effects),
      super(null);

  static final SpringDescription _follow = AppSprings.withoutBounce(AppSprings.interactive);

  /// The place of the marker, in indexes.
  final SpringController position;

  /// How visible the marker is, 0 to 1.
  final SpringController opacity;

  /// Repaints the marker.
  late final Listenable marker = Listenable.merge(<Listenable>[position, opacity]);

  /// The last index that was selected: what the marker shows while it fades.
  int? get lastIndex => value ?? _last;
  int? _last;

  /// Selects [index], or clears the selection with `null`.
  void select(int? index, MotionPolicy policy) {
    if (index == value) return;
    if (index != null) {
      _last = index;
      final wasHidden = value == null && opacity.value < 0.05;
      if (wasHidden || !policy.allowsSpatial) {
        position.jumpTo(index.toDouble());
      } else {
        position.animateTo(index.toDouble(), spring: _follow, policy: policy);
      }
    }
    opacity.animateTo(index == null ? 0 : 1, policy: policy);
    value = index;
  }

  /// Drops the selection with no fade, because the data changed under it.
  void reset() {
    _last = null;
    opacity.jumpTo(0);
    value = null;
  }

  @override
  void dispose() {
    position.dispose();
    opacity.dispose();
    super.dispose();
  }
}

/// Runs [callback] now, or after the frame when the tree is being built.
void notifyOutsideBuild(VoidCallback callback) {
  final scheduler = SchedulerBinding.instance;
  if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    scheduler.addPostFrameCallback((_) => callback());
  } else {
    callback();
  }
}

/// Makes a whole chart one inspection surface.
///
/// * Touch: tap a mark to read it for a few seconds (tap it again to let go),
///   or drag along the marks. Lifting the finger ends the inspection.
/// * Mouse: hover.
/// * Keyboard: the arrow keys step, Escape lets go.
///
/// A tap plays [FeedbackToken.selection]. A drag plays
/// [FeedbackToken.scrubTick] once per change of mark, at most every 50 ms.
class ChartScrubSurface extends StatefulWidget {
  /// Creates a surface over [child] that drives [selection].
  const ChartScrubSurface({
    super.key,
    required this.selection,
    required this.count,
    required this.indexAt,
    this.canSelect,
    this.activation = ScrubActivation.drag,
    this.horizontalStep = 1,
    this.verticalStep = 0,
    required this.child,
  });

  /// The selection to drive.
  final ChartSelection selection;

  /// How many marks there are. With 0 the surface does nothing.
  final int count;

  /// The mark at a position, or `null` for none.
  final int? Function(Offset position) indexAt;

  /// Whether a mark can be selected; the keys step over the others. All can
  /// when `null`.
  final bool Function(int index)? canSelect;

  /// How a finger starts to inspect.
  final ScrubActivation activation;

  /// How many marks the left and right keys step.
  final int horizontalStep;

  /// How many marks the up and down keys step. 0 leaves those keys alone.
  final int verticalStep;

  /// The chart.
  final Widget child;

  /// How long a tapped mark stays selected.
  static const Duration tapHold = Duration(seconds: 3);

  /// The shortest time between two ticks.
  static const Duration tickGap = FeedbackRateLimiter.scrubTickInterval;

  static const Duration _holdDelay = Duration(milliseconds: 180);

  @override
  State<ChartScrubSurface> createState() => _ChartScrubSurfaceState();
}

class _ChartScrubSurfaceState extends State<ChartScrubSurface> {
  Timer? _letGo;
  Timer? _tickGate;
  bool _focusRing = false;

  /// Read in [didChangeDependencies]: focus and hover can end while the
  /// widget is being removed, when looking up the tree is no longer allowed.
  MotionPolicy _policy = MotionPolicy.full;
  FeedbackService _feedback = const NoopFeedbackService();

  bool get _enabled => widget.count > 0;

  void _select(int? index, {FeedbackToken? token}) {
    if (index == null || index == widget.selection.value) return;
    widget.selection.select(index, _policy);
    if (token == null) return;
    if (token == FeedbackToken.scrubTick) {
      if (_tickGate?.isActive ?? false) return;
      _tickGate = Timer(ChartScrubSurface.tickGap, () {});
    }
    _feedback.play(token);
  }

  void _clear() {
    _letGo?.cancel();
    if (mounted) widget.selection.select(null, _policy);
  }

  void _scrubTo(Offset position) {
    _letGo?.cancel();
    _select(widget.indexAt(position), token: FeedbackToken.scrubTick);
  }

  void _tap(TapUpDetails details) {
    final index = widget.indexAt(details.localPosition);
    if (index == null) return;
    // A mouse has already selected the mark by hovering over it.
    if (details.kind == PointerDeviceKind.mouse) return _select(index);
    if (index == widget.selection.value) {
      _feedback.play(FeedbackToken.selection);
      return _clear();
    }
    _select(index, token: FeedbackToken.selection);
    _letGo?.cancel();
    _letGo = Timer(ChartScrubSurface.tapHold, _clear);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_enabled) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (widget.selection.value == null) return KeyEventResult.ignored;
      _clear();
      return KeyEventResult.handled;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => widget.horizontalStep,
      LogicalKeyboardKey.arrowLeft => -widget.horizontalStep,
      LogicalKeyboardKey.arrowDown => widget.verticalStep,
      LogicalKeyboardKey.arrowUp => -widget.verticalStep,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    _letGo?.cancel();
    final current = widget.selection.value;
    bool inside(int index) => index >= 0 && index < widget.count;
    final canSelect = widget.canSelect ?? (_) => true;
    // The first press lands on the latest mark.
    var next = current == null ? widget.count - 1 : current + step;
    while (inside(next) && !canSelect(next)) {
      next += current == null ? -1 : step;
    }
    if (inside(next)) _select(next, token: FeedbackToken.scrubTick);
    return KeyEventResult.handled;
  }

  void _focusChanged(bool focused) {
    if (!focused) _clear();
    final ring = focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (ring != _focusRing) setState(() => _focusRing = ring);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = MotionPolicy.of(context);
    _feedback = FeedbackScope.of(context);
  }

  @override
  void didUpdateWidget(ChartScrubSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) _letGo?.cancel();
  }

  @override
  void dispose() {
    _letGo?.cancel();
    _tickGate?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gestures = <Type, GestureRecognizerFactory>{
      if (_enabled) ...<Type, GestureRecognizerFactory>{
        TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
          () => TapGestureRecognizer(debugOwner: this),
          (r) => r.onTapUp = _tap,
        ),
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(
                duration: ChartScrubSurface._holdDelay,
                debugOwner: this,
              ),
              (r) => r
                ..onLongPressStart = ((d) => _scrubTo(d.localPosition))
                ..onLongPressMoveUpdate = ((d) => _scrubTo(d.localPosition))
                ..onLongPressEnd = ((_) => _clear()),
            ),
        if (widget.activation == ScrubActivation.drag)
          HorizontalDragGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<HorizontalDragGestureRecognizer>(
                () => HorizontalDragGestureRecognizer(debugOwner: this),
                (r) => r
                  ..onStart = ((d) => _scrubTo(d.localPosition))
                  ..onUpdate = ((d) => _scrubTo(d.localPosition))
                  ..onEnd = ((_) => _clear()),
              ),
      },
    };
    return Focus(
      canRequestFocus: _enabled,
      skipTraversal: !_enabled,
      onKeyEvent: _key,
      onFocusChange: _focusChanged,
      child: MouseRegion(
        onHover: _enabled ? (e) => _select(widget.indexAt(e.localPosition)) : null,
        onExit: _enabled ? (_) => _clear() : null,
        child: Listener(
          // A cancelled hold ends without a gesture callback.
          onPointerCancel: (_) => _clear(),
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: gestures,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: AppRadii.tileInnerBorder,
                border: _focusRing ? Border.all(color: AppColors.focusRing, width: 2) : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
