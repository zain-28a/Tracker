import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../depth/surface_painting.dart';

/// An on/off switch: a well that fills with light and a thumb that slides
/// across it. On is at the right in both languages.
///
/// Tap it, or drag the thumb and let go: the release is judged by where the
/// thumb is heading, so a flick is enough.
class AppToggle extends StatefulWidget {
  /// Creates a switch.
  const AppToggle({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.color = AppColors.ink,
  });

  /// Whether it is on.
  final bool value;

  /// Called with the new state; `null` disables the switch.
  final ValueChanged<bool>? onChanged;

  /// What the switch controls.
  final String semanticLabel;

  /// The fill when on: white, or a tracker's own colour.
  final Color color;

  /// The visible track.
  static const Size trackSize = Size(50, 30);

  @override
  State<AppToggle> createState() => _AppToggleState();
}

class _AppToggleState extends State<AppToggle> with TickerProviderStateMixin {
  late final SpringController _slide = SpringController(vsync: this, value: widget.value ? 1 : 0);
  late final SpringController _grip = SpringController(vsync: this);
  bool _dragging = false;

  static const double _travel = 20;

  void _flip(bool value) {
    FeedbackScope.of(context).play(value ? FeedbackToken.toggleOn : FeedbackToken.toggleOff);
    widget.onChanged?.call(value);
  }

  void _settle({double velocity = 0}) {
    final target = widget.value ? 1.0 : 0.0;
    final policy = MotionPolicy.of(context);
    if (policy.isFull) {
      _slide.animateTo(
        target,
        spring: AppSprings.release,
        velocity: velocity == 0 ? null : velocity,
      );
    } else {
      _slide.animateTo(target, spring: AppSprings.effects, policy: policy);
    }
  }

  void _setGripped(bool gripped) => _grip.animateTo(
    gripped ? 1 : 0,
    spring: gripped ? AppSprings.press : AppSprings.release,
    policy: MotionPolicy.of(context),
  );

  void _dragUpdate(DragUpdateDetails details) {
    _slide.jumpTo((_slide.value + details.delta.dx / _travel).clamp(0.0, 1.0));
  }

  void _dragEnd(double pixelsPerSecond) {
    _dragging = false;
    _setGripped(false);
    final velocity = pixelsPerSecond / _travel;
    final value = _slide.value + velocity * 0.1 >= 0.5;
    if (value != widget.value) _flip(value);
    // The parent may refuse the change; either way the thumb goes home.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_dragging) _settle(velocity: velocity.clamp(-12.0, 12.0));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didUpdateWidget(AppToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_dragging) _settle();
  }

  @override
  void dispose() {
    _slide.dispose();
    _grip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    return MergeSemantics(
      child: Semantics(
        toggled: widget.value,
        child: GestureDetector(
          excludeFromSemantics: true,
          onHorizontalDragStart: enabled
              ? (_) {
                  _dragging = true;
                  _setGripped(true);
                }
              : null,
          onHorizontalDragUpdate: enabled ? _dragUpdate : null,
          onHorizontalDragEnd: enabled ? (d) => _dragEnd(d.velocity.pixelsPerSecond.dx) : null,
          onHorizontalDragCancel: enabled ? () => _dragEnd(0) : null,
          child: Pressable(
            onPressed: enabled ? () => _flip(!widget.value) : null,
            feedback: null,
            pressedScale: 1,
            semanticLabel: widget.semanticLabel,
            borderRadius: AppRadii.pillBorder,
            onPressedChanged: (down) {
              if (!_dragging) _setGripped(down);
            },
            child: SizedBox(
              width: AppToggle.trackSize.width,
              height: AppSizes.minTouch,
              child: GeometryLtr(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _TogglePainter(
                      slide: _slide,
                      grip: _grip,
                      color: widget.color,
                      enabled: enabled,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TogglePainter extends CustomPainter {
  _TogglePainter({
    required this.slide,
    required this.grip,
    required this.color,
    required this.enabled,
  }) : super(repaint: Listenable.merge(<Listenable>[slide, grip]));

  final ValueListenable<double> slide;
  final ValueListenable<double> grip;
  final Color color;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: AppToggle.trackSize.width,
      height: AppToggle.trackSize.height,
    );
    final radius = track.height / 2;
    final t = slide.value.clamp(0.0, 1.0);
    final dim = enabled ? 1.0 : 0.4;

    drawWell(canvas, track, radius);
    if (t < 1) {
      // On pure black a well has only its lower lip; an outline keeps the
      // whole shape of an empty track readable.
      drawSoftRect(
        canvas,
        track.deflate(0.5),
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AppColors.ink.withValues(alpha: 0.16 * (1 - t) * dim),
      );
    }
    if (t > 0) drawLitColor(canvas, track, radius, color.withValues(alpha: t * dim));

    // The thumb lengthens under the finger, away from the side it rests on.
    const pad = 3.0;
    final side = track.height - pad * 2;
    final stretch = 4 * grip.value.clamp(0.0, 1.0);
    final left =
        track.left +
        pad +
        (track.width - pad * 2 - side - stretch) * slide.value.clamp(-0.05, 1.05);
    final thumb = Rect.fromLTWH(left, track.top + pad, side + stretch, side);
    const off = RaisedStyle(face: <Color>[AppColors.soft, AppColors.muted], rim: AppColors.ink);
    const on = RaisedStyle(face: AppColors.thumb, rim: AppColors.thumbRim);
    drawRaised(canvas, thumb, side / 2, RaisedStyle.lerp(off, on, t));
  }

  @override
  bool shouldRepaint(_TogglePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.enabled != enabled || oldDelegate.slide != slide;
}
