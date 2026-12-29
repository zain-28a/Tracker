import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/direction.dart';
import '../../../../core/feedback/feedback_service.dart';
import '../../../../core/motion/app_springs.dart';
import '../../../../core/motion/motion_policy.dart';
import '../../../../core/motion/spring_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../ui/depth/surface_painting.dart';

/// A slider over a run of colours, left to right in both languages. The thumb
/// shows the colour under it and swells while it is held.
class GradientSlider extends StatefulWidget {
  /// Creates a slider for a [value] from 0 to 1.
  const GradientSlider({
    super.key,
    required this.label,
    required this.value,
    required this.colors,
    required this.thumbColor,
    required this.onChanged,
  });

  /// What it changes.
  final String label;

  /// The position, 0 to 1.
  final double value;

  /// The colours along the track, evenly spaced.
  final List<Color> colors;

  /// The colour at [value].
  final Color thumbColor;

  /// Called while it moves.
  final ValueChanged<double> onChanged;

  @override
  State<GradientSlider> createState() => _GradientSliderState();
}

class _GradientSliderState extends State<GradientSlider> with SingleTickerProviderStateMixin {
  late final SpringController _hold = SpringController(vsync: this);
  bool _focused = false;

  static const double _step = 0.05;
  static const double _inset = 16;

  void _moveTo(double dx, double width) => _set((dx - _inset) / (width - _inset * 2));

  void _set(double value) {
    final next = value.clamp(0.0, 1.0);
    if (next == widget.value) return;
    if ((next / _step).floor() != (widget.value / _step).floor()) {
      FeedbackScope.of(context).play(FeedbackToken.scrubTick);
    }
    widget.onChanged(next);
  }

  void _grip(bool held) => _hold.animateTo(
    held && MotionPolicy.of(context).allowsSpatial ? 1 : 0,
    spring: held ? AppSprings.press : AppSprings.release,
    policy: MotionPolicy.of(context),
  );

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowDown => -_step,
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowUp => _step,
      _ => 0.0,
    };
    if (step == 0) return KeyEventResult.ignored;
    _set(widget.value + step);
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String percent(double v) => '${AppFormat.percent(v.clamp(0.0, 1.0))}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(child: Text(widget.label, style: AppText.caption)),
        Semantics(
          slider: true,
          label: widget.label,
          value: percent(widget.value),
          increasedValue: percent(widget.value + _step),
          decreasedValue: percent(widget.value - _step),
          onIncrease: () => _set(widget.value + _step),
          onDecrease: () => _set(widget.value - _step),
          child: Focus(
            onKeyEvent: _handleKey,
            onFocusChange: (focused) => setState(
              () => _focused =
                  focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional,
            ),
            child: GeometryLtr(
              child: LayoutBuilder(
                builder: (context, constraints) => GestureDetector(
                  excludeFromSemantics: true,
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragDown: (_) => _grip(true),
                  onHorizontalDragStart: (d) => _moveTo(d.localPosition.dx, constraints.maxWidth),
                  onHorizontalDragUpdate: (d) => _moveTo(d.localPosition.dx, constraints.maxWidth),
                  onHorizontalDragEnd: (_) => _grip(false),
                  onHorizontalDragCancel: () => _grip(false),
                  onTapUp: (d) => _moveTo(d.localPosition.dx, constraints.maxWidth),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, AppSizes.minTouch),
                      painter: _SliderPainter(
                        value: widget.value,
                        colors: widget.colors,
                        thumb: widget.thumbColor,
                        hold: _hold,
                        focused: _focused,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SliderPainter extends CustomPainter {
  _SliderPainter({
    required this.value,
    required this.colors,
    required this.thumb,
    required this.hold,
    required this.focused,
  }) : super(repaint: hold);

  final double value;
  final List<Color> colors;
  final Color thumb;
  final SpringController hold;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final track = Rect.fromLTRB(0, cy - 9, size.width, cy + 9);
    drawWell(canvas, track, AppRadii.pill);
    drawSoftRect(
      canvas,
      track.deflate(2),
      AppRadii.pill,
      Paint()..shader = LinearGradient(colors: colors).createShader(track.deflate(16)),
    );
    drawWellShade(canvas, track.deflate(2), AppRadii.pill, depth: 5);

    const inset = _GradientSliderState._inset;
    final centre = Offset(inset + (size.width - inset * 2) * value, cy);
    final r = 14 + 3 * hold.value;
    canvas.drawCircle(
      centre.translate(0, 2),
      r,
      Paint()
        ..color = AppColors.black.withValues(alpha: 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(centre, r, Paint()..color = AppColors.ink);
    canvas.drawCircle(centre, r - 3.5, Paint()..color = thumb);
    if (focused) {
      canvas.drawCircle(
        centre,
        r + 3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.focusRing,
      );
    }
  }

  @override
  bool shouldRepaint(_SliderPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.thumb != thumb ||
      oldDelegate.focused != focused ||
      oldDelegate.colors.first != colors.first ||
      oldDelegate.colors.last != colors.last;
}
