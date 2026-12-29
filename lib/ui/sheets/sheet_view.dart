import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/floating_surface.dart';
import 'app_sheet.dart';
import 'sheet_detent.dart';
import 'sheet_page_view.dart';
import 'sheet_route.dart';
import 'sheet_scroll.dart';

/// The moving sheet: springs, drags, detents, scrim and keyboard.
class SheetView extends StatefulWidget {
  /// Creates the view for [route].
  const SheetView({super.key, required this.route});

  /// The route this sheet lives in.
  final AppSheetRoute route;

  @override
  State<SheetView> createState() => _SheetViewState();
}

class _SheetViewState extends State<SheetView>
    with TickerProviderStateMixin, WidgetsBindingObserver
    implements AppSheetController, SheetDragTarget {
  /// How many pixels of the sheet show, keyboard aside.
  late final SpringController _extent = SpringController(
    vsync: this,
    tolerance: const Tolerance(distance: 0.3, velocity: 5),
  )..addListener(_handleExtent);

  /// How present the sheet is with reduced motion, where it fades in place.
  late final SpringController _fade = SpringController(vsync: this);
  late final _Presence _presence = _Presence(this);

  /// 0 while the sheet floats, 1 once it fills the screen.
  final ValueNotifier<double> _solidity = ValueNotifier<double>(0);

  /// Cross-fades from the replaced content.
  late final AnimationController _swap = AnimationController(vsync: this, value: 1)
    ..addStatusListener(_dropOutgoing);

  late AppSheetPage _page = widget.route.page.value;
  AppSheetPage? _outgoing;
  final Map<AppSheetPage, GlobalKey> _keys = <AppSheetPage, GlobalKey>{};

  late SheetDetent _detent = _page.initialDetent;
  double _content = 0;
  double _available = 0;
  bool _opened = false;
  bool _closing = false;
  bool _dragging = false;
  bool _reduced = false;

  /// The speed of the drag that is closing the sheet.
  double? _closeVelocity;

  /// Whether new content is waiting for its first measurement.
  bool _pageArrived = false;

  /// A detent change that has not landed yet; it gets one `dragSnap`.
  bool _snapPending = false;

  Animation<double>? _routeAnimation;

  SheetMetrics get _metrics =>
      SheetMetrics(available: _available, content: _content, detents: _page.detents);

  // The controller given to the content.

  @override
  SheetDetent get detent => _detent;

  @override
  void animateTo(SheetDetent detent) {
    if (_closing || !_opened) return;
    _detent = _metrics.nearest(detent);
    _settle();
  }

  @override
  void close([Object? result]) => Navigator.of(context).pop(result);

  // Dragging, from the header and from the scrolling body.

  @override
  bool get canGrow => _extent.value < _metrics.largest - 0.5;

  @override
  void dragBy(double delta) {
    if (_closing || !_opened) return;
    if (!_dragging) {
      _dragging = true;
      _snapPending = false;
      _extent.stop();
    }
    final metrics = _metrics;
    final next = _extent.value + delta;
    if (next > metrics.largest && delta > 0) {
      _extent.jumpTo(_extent.value + delta * _resistance(_extent.value - metrics.largest));
    } else if (!_page.dismissible && next < metrics.smallest && delta < 0) {
      _extent.jumpTo(_extent.value + delta * _resistance(metrics.smallest - _extent.value));
    } else {
      _extent.jumpTo(next < 0 ? 0 : next);
    }
  }

  /// The rubber band of `BouncingScrollPhysics`.
  double _resistance(double past) {
    final left = 1 - (past.clamp(0.0, double.infinity) / _available).clamp(0.0, 1.0);
    return 0.52 * left * left;
  }

  @override
  void endDrag(double velocity) {
    if (!_dragging) return;
    _dragging = false;
    final target = _metrics.target(_extent.value, velocity, dismissible: _page.dismissible);
    if (target == null) {
      _requestClose(velocity);
      return;
    }
    _snapPending = target != _detent;
    _detent = target;
    _settle(velocity: velocity);
  }

  Future<void> _requestClose(double velocity) async {
    _closeVelocity = velocity;
    await Navigator.of(context).maybePop();
    // The content may have refused: go back to where the sheet was.
    if (!mounted || _closing) return;
    _closeVelocity = null;
    _settle();
  }

  // Android's back gesture: the sheet gives way downward with the finger, and
  // carries on from there.

  /// How much of the sheet's height the whole gesture takes.
  static const double _backShare = 0.45;

  /// The height the back gesture started from, while there is one.
  double? _backFrom;

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    final route = widget.route;
    final free =
        route.isCurrent && route.popDisposition != RoutePopDisposition.doNotPop && !_reduced;
    if (backEvent.isButtonEvent || !free || !_opened || _closing || _dragging) return false;
    _dragging = true;
    _snapPending = false;
    _extent.stop();
    _backFrom = _extent.value;
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    final from = _backFrom;
    if (from != null && !_closing) _extent.jumpTo(from * (1 - _backShare * backEvent.progress));
  }

  @override
  void handleCommitBackGesture() {
    if (!_endBack()) return;
    _requestClose(0);
  }

  @override
  void handleCancelBackGesture() {
    if (_endBack() && !_closing) _settle();
  }

  bool _endBack() {
    if (_backFrom == null || !mounted) return false;
    _backFrom = null;
    _dragging = false;
    return true;
  }

  // Movement.

  /// Half a pixel from its place the sheet is there.
  static const double _rest = 0.5;

  void _settle({double? velocity}) {
    final height = _metrics.heightOf(_detent);
    if (_reduced) {
      // Resizing in place: critically damped, no overshoot.
      _extent.animateTo(
        height,
        spring: AppSprings.travel,
        velocity: 0,
        restWithin: _rest,
        policy: MotionPolicy.of(context),
      );
    } else {
      _extent.animateTo(height, spring: AppSprings.travel, velocity: velocity, restWithin: _rest);
    }
  }

  void _open() {
    _opened = true;
    _detent = _metrics.nearest(_page.initialDetent);
    if (_reduced) {
      _extent.jumpTo(_metrics.heightOf(_detent));
      _fade.animateTo(1, spring: AppSprings.effects, policy: MotionPolicy.of(context));
    } else {
      _fade.jumpTo(1);
      _settle();
    }
  }

  void _handleRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.reverse || _closing) return;
    _closing = true;
    _dragging = false;
    if (_reduced) {
      _fade.animateTo(0, spring: AppSprings.effects, policy: MotionPolicy.of(context));
    } else {
      // Aim below the edge, so that the last pixels do not crawl.
      _extent.animateTo(
        -_extent.value * 0.08 - 12,
        spring: AppSprings.travel,
        velocity: _closeVelocity,
      );
    }
  }

  void _handleExtent() {
    final metrics = _available > 0 ? _metrics : null;
    if (metrics == null) return;
    // Glass turns opaque over the last stretch before the full height.
    final from = _available * SheetMetrics.halfFraction;
    _solidity.value = _page.detents.contains(SheetDetent.full)
        ? ((_extent.value - from) / (_available - from)).clamp(0.0, 1.0)
        : 0;
    if (_snapPending && !_dragging && (_extent.value - _extent.target).abs() < 1) {
      _snapPending = false;
      FeedbackScope.of(context).play(FeedbackToken.dragSnap);
    }
  }

  // Content.

  void _handlePage() {
    final next = widget.route.page.value;
    if (next == _page) return;
    setState(() {
      _keys.remove(_outgoing);
      _outgoing = _page;
      _page = next;
      _detent = next.initialDetent;
      _pageArrived = true;
    });
    _swap
      ..duration = MotionPolicy.of(context)
          .duration(AppDurations.medium, reduced: AppDurations.reducedFade)
      ..forward(from: 0);
  }

  void _dropOutgoing(AnimationStatus status) {
    if (status != AnimationStatus.completed || _outgoing == null) return;
    setState(() {
      _keys.remove(_outgoing);
      _outgoing = null;
    });
  }

  /// Called after layout, when the content wants another height.
  void _handleContentHeight(double height) {
    if (!mounted || _closing) return;
    final changed = _pageArrived || (_content - height).abs() > 0.5;
    _pageArrived = false;
    _content = height;
    if (!_opened) {
      _open();
    } else if (changed && !_dragging) {
      _detent = _metrics.nearest(_detent);
      _settle();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.route.page.addListener(_handlePage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = !MotionPolicy.of(context).allowsSpatial;
    final animation = widget.route.animation;
    if (animation != _routeAnimation) {
      _routeAnimation?.removeStatusListener(_handleRouteStatus);
      _routeAnimation = animation?..addStatusListener(_handleRouteStatus);
    }

    final media = MediaQuery.of(context);
    final available = media.size.height - media.viewPadding.top - AppSpacing.sm;
    if (available != _available) {
      _available = available;
      // The window changed size or the phone turned.
      if (_opened && !_closing && !_dragging) _extent.jumpTo(_metrics.heightOf(_detent));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.route.page.removeListener(_handlePage);
    _routeAnimation?.removeStatusListener(_handleRouteStatus);
    _presence.dispose();
    _extent.dispose();
    _fade.dispose();
    _swap.dispose();
    _solidity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final safe = media.viewPadding.bottom;
    // The keyboard covers the safe area, so it only adds the rest.
    final lift = (keyboard - safe).clamp(0.0, double.infinity);
    final bottom = keyboard > safe ? keyboard : safe;

    final sheet = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_extent, _fade]),
      child: _surface(context, bottom),
      builder: (context, child) {
        // Laid out at full height, unseen, until the content is measured.
        var height = _available;
        var offset = 0.0;
        if (_opened) {
          final smallest = _metrics.smallest;
          final shown = _extent.value;
          final past = (shown - _available).clamp(0.0, double.infinity);
          // Below its lowest detent the sheet slides; above it, it resizes.
          height = ((shown > smallest ? shown : smallest) + lift).clamp(0.0, _available + past);
          if (shown < smallest) offset = (shown / smallest - 1) * height;
          if (_reduced) offset -= 14 * (1 - _fade.value.clamp(0.0, 1.0));
        }
        return Positioned(
          left: 0,
          right: 0,
          bottom: offset,
          height: height,
          child: Visibility.maintain(visible: _opened, child: child!),
        );
      },
    );

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: IgnorePointer(
            child: ValueListenableBuilder<double>(
              valueListenable: _presence,
              builder: (context, t, _) =>
                  ColoredBox(color: AppColors.scrim.withValues(alpha: AppColors.scrim.a * t)),
            ),
          ),
        ),
        sheet,
      ],
    );
  }

  Widget _surface(BuildContext context, double bottom) {
    final content = Stack(
      children: <Widget>[
        if (_outgoing != null)
          Positioned.fill(child: _pageView(_outgoing!, bottom, incoming: false)),
        Positioned.fill(child: _pageView(_page, bottom, incoming: true)),
      ],
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.compactMaxWidth),
        child: AppSheetScope(
          controller: this,
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: _page.title,
            child: GestureDetector(
              excludeFromSemantics: true,
              // Taps on the sheet must not reach the barrier.
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (d) => dragBy(-d.delta.dy),
              onVerticalDragEnd: (d) => endDrag(-d.velocity.pixelsPerSecond.dy),
              onVerticalDragCancel: () => endDrag(0),
              child: widget.route.surfaceBuilder(
                context,
                FloatingSurface(
                  kind: FloatingSurfaceKind.sheet,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
                  presence: _fade,
                  solidity: _solidity,
                ),
                Material(
                  type: MaterialType.transparency,
                  textStyle: AppText.body,
                  child: FadeTransition(opacity: _fade.opacity, child: content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pageView(AppSheetPage page, double bottom, {required bool incoming}) =>
      SheetPageTransition(
        key: _keys.putIfAbsent(page, GlobalKey.new),
        swap: _swap,
        incoming: incoming,
        child: SheetPageView(
          page: page,
          dragTarget: this,
          bottomInset: bottom,
          safeInset: MediaQuery.viewPaddingOf(context).bottom,
          onHeight: incoming ? _reportHeight : null,
        ),
      );

  void _reportHeight(double height) =>
      SchedulerBinding.instance.addPostFrameCallback((_) => _handleContentHeight(height));
}

/// How far the scrim has come up: with the sheet's lowest detent, or with the
/// fade when motion is reduced.
class _Presence extends ChangeNotifier implements ValueListenable<double> {
  _Presence(this._sheet) {
    _sheet._extent.addListener(notifyListeners);
    _sheet._fade.addListener(notifyListeners);
  }

  final _SheetViewState _sheet;

  @override
  double get value {
    if (!_sheet._opened) return 0;
    if (_sheet._reduced) return _sheet._fade.value.clamp(0.0, 1.0);
    final smallest = _sheet._metrics.smallest;
    return smallest <= 0 ? 0 : (_sheet._extent.value / smallest).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _sheet._extent.removeListener(notifyListeners);
    _sheet._fade.removeListener(notifyListeners);
    super.dispose();
  }
}
