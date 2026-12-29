import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/press_reaction.dart';
import '../depth/surface_painting.dart';
import 'raised_surface.dart';

/// The white button: the one main action of a sheet or screen.
///
/// Its face sinks onto its lower edge while pressed. Set [inScroller] when it
/// lies in scrolling content, so that a scroll starting on it stays silent.
class PrimaryButton extends StatelessWidget {
  /// A full-width button, 52 high.
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.inScroller = false,
  }) : compact = false;

  /// A small capsule that hugs its label, for list rows and toasts.
  const PrimaryButton.compact({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.inScroller = true,
  }) : compact = true;

  /// The action, a short verb.
  final String label;

  /// Called on activation; `null` disables the button.
  final VoidCallback? onPressed;

  /// A glyph before the label, in [AppColors.onWhite].
  final Widget? icon;

  /// Plays the press haptic on activation rather than at pointer down.
  final bool inScroller;

  /// Whether this is the small capsule.
  final bool compact;

  static const double _height = 52;
  static const double _compactHeight = 32;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final style = compact ? AppText.buttonSmall : AppText.button;
    return PressReaction(
      builder: (context, press, onPressedChanged) {
        final surface = RaisedSurface(
          style: enabled ? RaisedStyle.white : RaisedStyle.dark,
          radius: AppRadii.pill,
          press: press,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact ? _compactHeight : _height,
              minWidth: compact ? 0 : double.infinity,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 15 : 20, vertical: 4),
              child: _ButtonContent(
                label: label,
                icon: icon,
                style: enabled ? style : style.copyWith(color: AppColors.muted),
              ),
            ),
          ),
        );
        return Pressable(
          onPressed: onPressed,
          feedback: inScroller ? FeedbackToken.press : null,
          downFeedback: inScroller ? null : FeedbackToken.press,
          pressedScale: compact ? 0.96 : 0.985,
          borderRadius: AppRadii.pillBorder,
          onPressedChanged: onPressedChanged,
          semanticLabel: label,
          excludeSemantics: true,
          child: compact
              ? ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.minTouch,
                    minWidth: AppSizes.minTouch,
                  ),
                  child: Center(widthFactor: 1, heightFactor: 1, child: surface),
                )
              : surface,
        );
      },
    );
  }
}

/// A quiet button: a hairline capsule on whatever lies behind, for the action
/// beside or below the primary one.
class GhostButton extends StatelessWidget {
  /// Creates a ghost button that fills the width it is given, or hugs its
  /// label with [compact].
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    this.feedback = FeedbackToken.selection,
  });

  /// The action, a short verb.
  final String label;

  /// Called on activation; `null` disables the button.
  final VoidCallback? onPressed;

  /// A glyph before the label.
  final Widget? icon;

  /// Hugs the label.
  final bool compact;

  /// Played on activation.
  final FeedbackToken? feedback;

  @override
  Widget build(BuildContext context) {
    final color = onPressed == null ? AppColors.faint : AppColors.ink;
    final style = (compact ? AppText.buttonSmall : AppText.button).copyWith(color: color);
    return PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: onPressed,
        feedback: feedback,
        pressedScale: compact ? 0.96 : 0.985,
        borderRadius: AppRadii.pillBorder,
        onPressedChanged: onPressedChanged,
        semanticLabel: label,
        excludeSemantics: true,
        child: CustomPaint(
          painter: _GhostPainter(press: press, enabled: onPressed != null),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact ? AppSizes.minTouch : 52,
              minWidth: compact ? AppSizes.minTouch : double.infinity,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 20, vertical: 4),
              child: _ButtonContent(
                label: label,
                icon: icon,
                style: AppText.weighted(style, FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GhostPainter extends CustomPainter {
  const _GhostPainter({required this.press, required this.enabled}) : super(repaint: press);

  final ValueListenable<double> press;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final p = press.value.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    if (p > 0) {
      drawSoftRect(
        canvas,
        rect,
        AppRadii.pill,
        Paint()..color = AppColors.ink.withValues(alpha: 0.09 * p),
      );
    }
    drawSoftRect(
      canvas,
      rect.deflate(0.5),
      AppRadii.pill,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.ink.withValues(alpha: (enabled ? 0.18 : 0.08) + 0.14 * p),
    );
  }

  @override
  bool shouldRepaint(_GhostPainter oldDelegate) =>
      oldDelegate.press != press || oldDelegate.enabled != enabled;
}

/// The look of an [IconCircleButton].
enum CircleTone {
  /// White, for the main action of a tile, such as pausing a timer.
  white,

  /// Dark and raised, for steps and secondary actions.
  dark,

  /// No surface until pressed.
  plain,
}

/// A round button holding one glyph. The disc may be small; the touch target
/// never is.
class IconCircleButton extends StatelessWidget {
  /// Creates a round button.
  const IconCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.tone = CircleTone.dark,
    this.diameter = AppSizes.roundButton,
    this.feedback = FeedbackToken.selection,
  });

  /// The glyph, already in the right colour: [AppColors.onWhite] on
  /// [CircleTone.white], [AppColors.ink] otherwise.
  final Widget icon;

  /// What the button does, for assistive technology.
  final String semanticLabel;

  /// Called on activation; `null` disables the button.
  final VoidCallback? onPressed;

  /// The look.
  final CircleTone tone;

  /// Diameter of the visible disc.
  final double diameter;

  /// Played on activation.
  final FeedbackToken? feedback;

  @override
  Widget build(BuildContext context) => PressReaction(
    builder: (context, press, onPressedChanged) => Pressable(
      onPressed: onPressed,
      feedback: feedback,
      pressedScale: 0.93,
      semanticLabel: semanticLabel,
      excludeSemantics: true,
      borderRadius: AppRadii.pillBorder,
      onPressedChanged: onPressedChanged,
      child: CircleFace(
        icon: icon,
        tone: tone,
        diameter: diameter,
        press: press,
        enabled: onPressed != null,
      ),
    ),
  );
}

/// The disc of an [IconCircleButton] inside its touch target, for controls
/// that handle the press themselves.
class CircleFace extends StatelessWidget {
  /// Creates the disc.
  const CircleFace({
    super.key,
    required this.icon,
    required this.press,
    this.tone = CircleTone.dark,
    this.diameter = AppSizes.roundButton,
    this.enabled = true,
  });

  /// The glyph.
  final Widget icon;

  /// 0 at rest, 1 pressed.
  final ValueListenable<double> press;

  /// The look.
  final CircleTone tone;

  /// Diameter of the disc.
  final double diameter;

  /// Dims the glyph when false.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final target = diameter < AppSizes.minTouch ? AppSizes.minTouch : diameter;
    final glyph = Center(child: enabled ? icon : Opacity(opacity: 0.35, child: icon));
    return SizedBox.square(
      dimension: target,
      child: Center(
        child: SizedBox.square(
          dimension: diameter,
          child: tone == CircleTone.plain
              ? CustomPaint(painter: _PlainDiscPainter(press), child: glyph)
              : RaisedSurface(
                  style: tone == CircleTone.white && enabled ? RaisedStyle.white : RaisedStyle.dark,
                  radius: AppRadii.pill,
                  press: press,
                  child: glyph,
                ),
        ),
      ),
    );
  }
}

class _PlainDiscPainter extends CustomPainter {
  const _PlainDiscPainter(this.press) : super(repaint: press);

  final ValueListenable<double> press;

  @override
  void paint(Canvas canvas, Size size) {
    final p = press.value.clamp(0.0, 1.0);
    if (p == 0) return;
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2,
      Paint()..color = AppColors.ink.withValues(alpha: 0.1 * p),
    );
  }

  @override
  bool shouldRepaint(_PlainDiscPainter oldDelegate) => oldDelegate.press != press;
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({required this.label, required this.style, this.icon});

  final String label;
  final TextStyle style;
  final Widget? icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: <Widget>[
      if (icon != null) ...<Widget>[icon!, const SizedBox(width: AppSpacing.sm)],
      Flexible(
        // Large text on a narrow phone: a smaller word beats a cut one.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: style, maxLines: 1, textAlign: TextAlign.center),
        ),
      ),
    ],
  );
}
