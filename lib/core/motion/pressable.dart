import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../feedback/feedback_service.dart';
import '../theme/app_colors.dart';
import 'app_springs.dart';
import 'motion_policy.dart';
import 'spring_controller.dart';

/// The press response shared by every tappable thing in the app.
///
/// The child sinks the moment a pointer touches it (raw pointer down, before
/// any gesture is recognised), holds while pressed, and springs back on
/// release. Sliding the finger off the child, or a scroll taking the gesture,
/// cancels the press without activating it. As with any tap, a finger that
/// travels more than the touch slop no longer activates.
///
/// * Full motion: scale to [pressedScale] with [AppSprings.press], back with
///   [AppSprings.release].
/// * Reduced and minimal motion: no scale, a brightness change only.
///
/// It is a button to assistive technology, takes keyboard focus, activates on
/// Enter and Space, shows a focus ring for keyboard users and a click cursor
/// for the mouse.
///
/// [feedback] plays when the press activates. [downFeedback] plays at pointer
/// down; use it only for buttons outside scrolling content (the primary white
/// button plays [FeedbackToken.press] there), or every scroll that starts on
/// the button would buzz.
class Pressable extends StatefulWidget {
  /// Creates a pressable around [child].
  const Pressable({
    super.key,
    required this.child,
    required this.onPressed,
    this.onLongPress,
    this.feedback = FeedbackToken.selection,
    this.downFeedback,
    this.longPressFeedback = FeedbackToken.longPress,
    this.pressedScale = 0.97,
    this.semanticLabel,
    this.selected,
    this.excludeSemantics = false,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.behavior = HitTestBehavior.opaque,
    this.focusNode,
    this.autofocus = false,
    this.onPressedChanged,
  }) : assert(pressedScale > 0 && pressedScale <= 1);

  /// The surface that is pressed.
  final Widget child;

  /// Called when the press activates. With `null` (and no [onLongPress]) the
  /// pressable is disabled: no response, no focus, announced as disabled.
  final VoidCallback? onPressed;

  /// Called on a long press.
  final VoidCallback? onLongPress;

  /// Played when the press activates. `null` plays nothing.
  final FeedbackToken? feedback;

  /// Played at pointer down. See the class comment before using it.
  final FeedbackToken? downFeedback;

  /// Played when a long press fires. `null` plays nothing.
  final FeedbackToken? longPressFeedback;

  /// The scale at full press. 0.97 by default; use a value nearer 1 for
  /// large surfaces so the travel in pixels stays small.
  final double pressedScale;

  /// What assistive technology reads. When `null` the child's own semantics
  /// name the button.
  final String? semanticLabel;

  /// Announces a selected state, for tabs, chips and segments.
  final bool? selected;

  /// Whether the child's own semantics are dropped in favour of
  /// [semanticLabel].
  final bool excludeSemantics;

  /// The corner radius of the child, used to draw the keyboard focus ring.
  final BorderRadius borderRadius;

  /// How the pressable takes part in hit testing.
  final HitTestBehavior behavior;

  /// An optional focus node, to control keyboard focus from outside.
  final FocusNode? focusNode;

  /// Whether to take focus when first shown.
  final bool autofocus;

  /// Called when the pressed look turns on or off, for surfaces that change
  /// more than their scale (a tile dims its rim light while pressed).
  final ValueChanged<bool>? onPressedChanged;

  /// The opacity of the child at full press when motion is reduced.
  static const double reducedPressedOpacity = 0.72;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  /// 0 at rest, 1 fully pressed. Dips a little below 0 as the release settles.
  late final SpringController _press = SpringController(vsync: this);

  int? _pointer;
  Offset _origin = Offset.zero;
  bool _down = false;
  bool _focusRing = false;

  /// Read in [didChangeDependencies]: a press may be cancelled while the
  /// widget is being removed, when looking up the tree is no longer allowed.
  MotionPolicy _policy = MotionPolicy.full;

  /// Starting velocity of the keyboard dip, in press units per second.
  static const double _keyboardKick = 40;

  bool get _enabled => widget.onPressed != null || widget.onLongPress != null;

  void _setDown(bool down) {
    if (_down == down) return;
    _down = down;
    final policy = _policy;
    if (policy.isMinimal) {
      _press.jumpTo(down ? 1 : 0);
    } else if (policy.isReduced) {
      _press.animateTo(down ? 1 : 0, spring: AppSprings.effects);
    } else {
      _press.animateTo(down ? 1 : 0, spring: down ? AppSprings.press : AppSprings.release);
    }
    widget.onPressedChanged?.call(down);
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (!_enabled || _pointer != null) return;
    if (event.kind == PointerDeviceKind.mouse && event.buttons != kPrimaryButton) return;
    _pointer = event.pointer;
    _origin = event.position;
    _setDown(true);
    final token = widget.downFeedback;
    if (token != null) FeedbackScope.of(context).play(token);
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || !_down) return;
    // A drag that carries the surface along keeps the finger over it, but it is
    // no tap any more.
    if ((event.position - _origin).distance > kTouchSlop) return _setDown(false);
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    // The finger may wander a little past the edge before the press lets go.
    final bounds = (Offset.zero & box.size).inflate(kTouchSlop);
    if (!bounds.contains(event.localPosition)) _setDown(false);
  }

  void _handlePointerEnd(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _setDown(false);
  }

  void _activate() {
    final onPressed = widget.onPressed;
    if (onPressed == null) return;
    final token = widget.feedback;
    if (token != null) FeedbackScope.of(context).play(token);
    onPressed();
  }

  void _handleLongPress() {
    final onLongPress = widget.onLongPress;
    if (onLongPress == null) return;
    final token = widget.longPressFeedback;
    if (token != null) FeedbackScope.of(context).play(token);
    _setDown(false);
    onLongPress();
  }

  /// Keyboard activation: a short press so the key has a visible effect.
  void _activateFromKeyboard() {
    if (widget.onPressed == null) return;
    if (_policy.allowsSpatial) {
      // A kick of velocity: the surface dips and returns on the release spring.
      _press.animateTo(0, spring: AppSprings.release, velocity: _keyboardKick);
    }
    _activate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = MotionPolicy.of(context);
  }

  @override
  void didUpdateWidget(Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _down) {
      _pointer = null;
      _setDown(false);
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final policy = _policy;
    final enabled = _enabled;

    Widget result = AnimatedBuilder(
      animation: _press,
      child: widget.child,
      builder: (context, child) {
        // Both wrappers stay in the tree at every motion level, so a level
        // change never rebuilds the child from scratch.
        final p = _press.value;
        final spatial = policy.allowsSpatial;
        return Transform.scale(
          scale: spatial ? 1 - (1 - widget.pressedScale) * p.clamp(-0.5, 1.2) : 1,
          child: Opacity(
            opacity: spatial ? 1 : 1 - (1 - Pressable.reducedPressedOpacity) * p.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
    );

    if (_focusRing) {
      result = CustomPaint(
        foregroundPainter: _FocusRingPainter(widget.borderRadius),
        child: result,
      );
    }

    result = Listener(
      behavior: widget.behavior,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: _handlePointerEnd,
      onPointerCancel: _handlePointerEnd,
      child: GestureDetector(
        behavior: widget.behavior,
        excludeFromSemantics: true,
        onTap: widget.onPressed == null ? null : _activate,
        onTapCancel: enabled ? () => _setDown(false) : null,
        onLongPress: widget.onLongPress == null ? null : _handleLongPress,
        child: result,
      ),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      excludeSemantics: widget.excludeSemantics,
      onTap: widget.onPressed == null ? null : _activate,
      onLongPress: widget.onLongPress == null ? null : _handleLongPress,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        includeFocusSemantics: true,
        onShowFocusHighlight: (show) {
          if (show != _focusRing) setState(() => _focusRing = show);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activateFromKeyboard()),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => _activateFromKeyboard(),
          ),
        },
        child: result,
      ),
    );
  }
}

/// A 2 px white ring, 2 px outside the child, shown for keyboard focus only.
class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter(this.radius);

  final BorderRadius radius;

  static const double _gap = 2;
  static const double _width = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = radius.toRRect(Offset.zero & size).inflate(_gap + _width / 2);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width
        ..color = AppColors.focusRing,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) => oldDelegate.radius != radius;
}
