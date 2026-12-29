import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/floating_surface.dart';
import 'buttons.dart';

/// What an undo toast says and does.
@immutable
class UndoToastData {
  /// Describes a toast.
  const UndoToastData({
    required this.message,
    required this.undoLabel,
    required this.onUndo,
    this.onExpired,
    this.duration = const Duration(seconds: 6),
  });

  /// A message with nothing to take back: [closeLabel] only sends it away. It
  /// stays for less time.
  const UndoToastData.notice({required this.message, required String closeLabel})
    : undoLabel = closeLabel,
      onUndo = _nothing,
      onExpired = null,
      duration = const Duration(seconds: 4);

  static void _nothing() {}

  /// What just happened, in a few words.
  final String message;

  /// The label of the undo button.
  final String undoLabel;

  /// Reverses the action.
  final VoidCallback onUndo;

  /// Called once when the toast goes without an undo: its time ran out, it
  /// was flicked away, or another toast took its place.
  final VoidCallback? onExpired;

  /// How long the toast stays. Longer where a device asks for more time; see
  /// [UndoToastHost.patience].
  final Duration duration;
}

/// Shows undo toasts above everything in [child], one at a time.
///
/// Place one near the root, above the navigator, so that a toast outlives
/// the screen that caused it. Show one with
/// `UndoToastHost.of(context).show(...)`.
///
/// A toast always leaves by itself (owner decision 60). A line drains along the
/// bottom as its time runs out; the time stops only while a finger is on it. A
/// swipe down or to either side sends it away at once.
class UndoToastHost extends StatefulWidget {
  /// Hosts toasts over [child].
  const UndoToastHost({
    super.key,
    required this.child,
    this.surfaceBuilder,
    this.bottomInset = AppSpacing.lg,
  });

  /// The app.
  final Widget child;

  /// The material of the toast. By default the one in [FloatingSurfaceScope].
  final FloatingSurfaceBuilder? surfaceBuilder;

  /// The space kept between the toast and the bottom of the safe area, for
  /// the floating bottom bar.
  final double bottomInset;

  /// The least time a toast stays while an accessibility service is on. Many
  /// phones have such a service that reads nothing out, so a toast may not wait
  /// for one for ever.
  static const Duration patience = Duration(seconds: 10);

  /// The nearest host.
  static UndoToastHostState of(BuildContext context) {
    final host = maybeOf(context);
    assert(host != null, 'No UndoToastHost above this context.');
    return host!;
  }

  /// The nearest host, or `null`.
  static UndoToastHostState? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_ToastScope>()?.host;

  /// The room a toast on screen takes from the bottom of the content, 0
  /// without one. Scroll views add it to their padding, so that what lies
  /// under a toast can always be scrolled clear of it.
  static double clearanceOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ToastClearance>()?.height ?? 0;

  @override
  State<UndoToastHost> createState() => UndoToastHostState();
}

/// The state of an [UndoToastHost], through which toasts are shown.
class UndoToastHostState extends State<UndoToastHost> with TickerProviderStateMixin {
  /// 0 away, 1 in place.
  late final SpringController _presence = SpringController(vsync: this)..addListener(_dropWhenGone);

  /// How far the finger has moved the toast along [_axis], in pixels.
  late final SpringController _pull = SpringController(
    vsync: this,
    tolerance: const Tolerance(distance: 0.3, velocity: 5),
  );

  /// The way the finger set out in; it keeps to it until it lets go.
  Axis _axis = Axis.vertical;
  bool _setsOut = false;

  /// The time left, from 1 to 0. This is a clock, not a motion: it must keep
  /// real time even when the system shortens animations.
  late final AnimationController _time = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_handleTime);

  /// The height of a toast's content at normal text size.
  static const double _lineRoom = 58;

  UndoToastData? _data;
  bool _leaving = false;
  int _id = 0;
  int _touches = 0;
  Locale? _locale;

  /// The toast on screen, if any.
  UndoToastData? get current => _leaving ? null : _data;

  /// Shows [data], replacing the toast on screen.
  void show(UndoToastData data) {
    final previous = current;
    final patient = MediaQuery.maybeAccessibleNavigationOf(context) ?? false;
    setState(() {
      _data = data;
      _leaving = false;
      _id++;
    });
    _time
      ..duration = patient && data.duration < UndoToastHost.patience
          ? UndoToastHost.patience
          : data.duration
      ..value = 1;
    _axis = Axis.vertical;
    _pull.jumpTo(0);
    _presence.animateTo(
      1,
      spring: MotionPolicy.of(context).isFull ? AppSprings.smooth : AppSprings.effects,
      policy: MotionPolicy.of(context),
    );
    _resume();
    previous?.onExpired?.call();
  }

  /// Takes the toast away as if its time had run out.
  void dismiss() {
    final data = current;
    if (data == null) return;
    _leave();
    data.onExpired?.call();
  }

  void _undo() {
    final data = current;
    if (data == null) return;
    _leave();
    data.onUndo();
  }

  void _leave() {
    _time.stop();
    setState(() => _leaving = true);
    _presence.animateTo(
      0,
      spring: MotionPolicy.of(context).isFull ? AppSprings.snappy : AppSprings.effects,
      policy: MotionPolicy.of(context),
    );
  }

  /// Dismisses once the present build is over.
  void _leaveSoon() {
    final id = _id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && id == _id) dismiss();
    });
  }

  void _dropWhenGone() {
    if (!_leaving || _data == null || _presence.value > 0.004) return;
    setState(() => _data = null);
    _touches = 0;
  }

  void _handleTime(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) dismiss();
  }

  void _resume() {
    if (current == null || _touches > 0) return;
    _time.reverse();
  }

  void _pause() => _time.stop();

  void _setTouch(int change) {
    _touches = (_touches + change).clamp(0, 10);
    _touches > 0 ? _pause() : _resume();
  }

  void _drag(DragUpdateDetails details) {
    final delta = details.delta;
    if (_setsOut && delta != Offset.zero) {
      _setsOut = false;
      final axis = delta.dx.abs() > delta.dy.abs() ? Axis.horizontal : Axis.vertical;
      if (axis != _axis) _pull.jumpTo(0);
      _axis = axis;
    }
    if (_axis == Axis.horizontal) {
      _pull.jumpTo(_pull.value + delta.dx);
      return;
    }
    final next = _pull.value + delta.dy;
    // Up there is nowhere to go: follow a little and resist.
    _pull.jumpTo(next < 0 ? _pull.value + delta.dy * 0.2 : next);
  }

  void _dragEnd(Offset velocity) {
    final sideways = _axis == Axis.horizontal;
    final speed = sideways ? velocity.dx : velocity.dy;
    final heading = _pull.value + speed * 0.2;
    final policy = MotionPolicy.of(context);
    if (sideways ? heading.abs() > 90 : heading > 44) {
      dismiss();
      // On with the finger while it fades.
      if (sideways) {
        final width = context.size?.width ?? 400;
        _pull.animateTo(
          heading < 0 ? -width : width,
          spring: AppSprings.travel,
          velocity: speed,
          policy: policy,
        );
      }
    } else {
      _pull.animateTo(0, spring: AppSprings.gesture, velocity: speed, policy: policy);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A message in the old language would stay on the screen.
    final locale = Localizations.maybeLocaleOf(context);
    if (_locale != null && locale != _locale && current != null) _leaveSoon();
    _locale = locale;
  }

  @override
  void dispose() {
    _presence.dispose();
    _pull.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return _ToastScope(
      host: this,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: _ToastClearance(
              height: current == null
                  ? 0
                  : MediaQuery.textScalerOf(context).scale(_lineRoom) + AppSpacing.xl,
              child: widget.child,
            ),
          ),
          if (data != null) _positioned(context, data),
        ],
      ),
    );
  }

  Widget _positioned(BuildContext context, UndoToastData data) {
    final keyboard = MediaQuery.maybeViewInsetsOf(context)?.bottom ?? 0;
    final safe = MediaQuery.maybeViewPaddingOf(context)?.bottom ?? 0;
    final spatial = MotionPolicy.of(context).allowsSpatial;
    return Positioned(
      left: AppSpacing.screenMargin,
      right: AppSpacing.screenMargin,
      bottom: keyboard > 0 ? keyboard + AppSpacing.md : safe + widget.bottomInset,
      child: IgnorePointer(
        ignoring: _leaving,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[_presence, _pull]),
              builder: (context, child) => Transform.translate(
                offset: _axis == Axis.horizontal
                    ? Offset(_pull.value, 0)
                    : Offset(0, _pull.value + (spatial ? 28 * (1 - _presence.value) : 0)),
                child: child,
              ),
              child: Listener(
                onPointerDown: (_) => _setTouch(1),
                onPointerUp: (_) => _setTouch(-1),
                onPointerCancel: (_) => _setTouch(-1),
                child: GestureDetector(
                  excludeFromSemantics: true,
                  dragStartBehavior: DragStartBehavior.down,
                  onPanStart: (_) => _setsOut = true,
                  onPanUpdate: _drag,
                  onPanEnd: (d) => _dragEnd(d.velocity.pixelsPerSecond),
                  onPanCancel: () => _dragEnd(Offset.zero),
                  child: _toast(context, data),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _toast(BuildContext context, UndoToastData data) {
    final surface = widget.surfaceBuilder ?? FloatingSurfaceScope.of(context);
    return surface(
      context,
      FloatingSurface(
        kind: FloatingSurfaceKind.toast,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.tile)),
        presence: _presence,
      ),
      Material(
        type: MaterialType.transparency,
        textStyle: AppText.body,
        // The material fades itself through `presence`; only the text and the
        // button fade here, so no opacity layer wraps a backdrop filter.
        child: FadeTransition(
          opacity: _presence.opacity,
          child: Semantics(
            container: true,
            liveRegion: true,
            onDismiss: dismiss,
            child: CustomPaint(
              foregroundPainter: MotionPolicy.of(context).animates ? _DrainPainter(_time) : null,
              child: Padding(
                key: ValueKey<int>(_id),
                padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 10, 10),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        data.message,
                        style: AppText.rowTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    PrimaryButton.compact(label: data.undoLabel, onPressed: _undo),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastScope extends InheritedWidget {
  const _ToastScope({required this.host, required super.child});

  final UndoToastHostState host;

  @override
  bool updateShouldNotify(_ToastScope oldWidget) => host != oldWidget.host;
}

/// Tells the content how much of it a toast covers.
class _ToastClearance extends InheritedWidget {
  const _ToastClearance({required this.height, required super.child});

  final double height;

  @override
  bool updateShouldNotify(_ToastClearance oldWidget) => height != oldWidget.height;
}

/// The time left, as a thin line that shortens toward the left.
class _DrainPainter extends CustomPainter {
  const _DrainPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 22.0;
    final full = size.width - inset * 2;
    final paint = Paint()..color = AppColors.ink.withValues(alpha: 0.12);
    final track = Rect.fromLTWH(inset, size.height - 5, full, 2);
    canvas.drawRRect(RRect.fromRectAndRadius(track, const Radius.circular(1)), paint);
    if (time.value <= 0) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inset, size.height - 5, full * time.value, 2),
        const Radius.circular(1),
      ),
      paint..color = AppColors.ink.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_DrainPainter oldDelegate) => oldDelegate.time != time;
}
