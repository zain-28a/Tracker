import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import 'press_reaction.dart';
import 'surface_painting.dart';

/// A bento tile: a slab lit from above on the pure black screen.
///
/// The face, rim light, side rims, bottom shade and optional glow are drawn
/// by one painter in its own repaint boundary, without offscreen layers, so a
/// changing figure on the tile never redraws the slab.
///
/// With [onPressed] or [onLongPress] the tile is a button: it sinks and its
/// rim light drops to 60% while pressed.
class DepthTile extends StatelessWidget {
  /// Creates a tile around [child].
  const DepthTile({
    super.key,
    required this.child,
    this.hero = false,
    this.glow,
    this.padding = const EdgeInsets.all(AppSpacing.tilePadding),
    this.radius = AppRadii.tile,
    this.clipContent = false,
    this.onPressed,
    this.onLongPress,
    this.feedback = FeedbackToken.selection,
    this.semanticLabel,
  });

  /// What sits on the tile.
  final Widget child;

  /// The one brighter tile of a screen.
  final bool hero;

  /// A data colour that shines faintly from under the tile. For a few live
  /// tiles only, such as a running timer.
  final Color? glow;

  /// The space between the edge and [child].
  final EdgeInsetsGeometry padding;

  /// The corner radius.
  final double radius;

  /// Clips [child] to the tile's shape, for rows that slide sideways.
  final bool clipContent;

  /// Makes the tile a button.
  final VoidCallback? onPressed;

  /// Opens a menu or lifts the tile.
  final VoidCallback? onLongPress;

  /// Played when [onPressed] fires.
  final FeedbackToken? feedback;

  /// What assistive technology reads for a pressable tile. When `null` the
  /// tile's own content names it.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (onPressed == null && onLongPress == null) return _slab(null);
    return PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: onPressed,
        onLongPress: onLongPress,
        feedback: feedback,
        semanticLabel: semanticLabel,
        borderRadius: BorderRadius.circular(radius),
        onPressedChanged: onPressedChanged,
        child: _slab(press),
      ),
    );
  }

  Widget _slab(ValueListenable<double>? press) {
    Widget content = Padding(padding: padding, child: child);
    if (clipContent) {
      content = ClipRSuperellipse(borderRadius: BorderRadius.circular(radius), child: content);
    }
    return Stack(
      // The slab takes the size its content gets, tight or loose.
      fit: StackFit.passthrough,
      children: <Widget>[
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: DepthTilePainter(hero: hero, glow: glow, radius: radius, press: press),
            ),
          ),
        ),
        content,
      ],
    );
  }
}

/// Paints the slab of a [DepthTile].
class DepthTilePainter extends CustomPainter {
  /// Creates the painter; [press] repaints it without a rebuild.
  const DepthTilePainter({required this.hero, required this.radius, this.glow, this.press})
    : super(repaint: press);

  /// Whether to paint the brighter variant.
  final bool hero;

  /// The colour under the tile, if any.
  final Color? glow;

  /// The corner radius.
  final double radius;

  /// 0 at rest, 1 pressed.
  final ValueListenable<double>? press;

  /// How much of the rim light is left at full press.
  static const double pressedRim = 0.6;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;
    final p = (press?.value ?? 0).clamp(0.0, 1.0);

    // Light under the tile. Ordinary tiles have none: a halo round every tile
    // lifts the black of an OLED screen and reads as fog.
    final under = glow?.withValues(alpha: 0.16) ?? (hero ? const Color(0x1AFFFFFF) : null);
    if (under != null) {
      final spread = glow != null ? 14.0 : 24.0;
      final pool = Rect.fromLTRB(
        rect.left + spread,
        rect.top + rect.height * 0.5,
        rect.right - spread,
        rect.bottom + 8 * (1 - p),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pool, Radius.circular(radius)),
        Paint()
          ..color = under
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    // The lip of light just below the slab, then the face over it.
    drawSoftRect(
      canvas,
      rect.shift(const Offset(0, 1)),
      radius,
      Paint()..color = AppColors.tileLip,
    );
    drawSoftRect(
      canvas,
      rect,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: hero ? AppColors.heroFace : AppColors.tileFace,
          stops: hero ? AppColors.heroFaceStops : AppColors.tileFaceStops,
        ).createShader(rect),
    );

    // The bottom falls into shade.
    final shadeStart = (1 - (hero ? 18 : 16) / size.height).clamp(0.0, 1.0);
    drawSoftRect(
      canvas,
      rect,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const <Color>[Color(0x00000000), Color(0xCC000000)],
          stops: <double>[shadeStart, 1],
        ).createShader(rect),
    );

    final light = 1 - (1 - pressedRim) * p;
    final top = hero ? AppColors.heroRimTop : AppColors.tileRimTop;
    final side = hero ? AppColors.heroRimSide : AppColors.tileRimSide;
    drawRim(
      canvas,
      rect,
      radius,
      top: top.withValues(alpha: top.a * light),
      side: side.withValues(alpha: side.a * light),
    );
  }

  @override
  bool shouldRepaint(DepthTilePainter oldDelegate) =>
      oldDelegate.hero != hero ||
      oldDelegate.glow != glow ||
      oldDelegate.radius != radius ||
      oldDelegate.press != press;
}
