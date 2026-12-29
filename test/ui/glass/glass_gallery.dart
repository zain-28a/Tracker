import 'package:flutter/widgets.dart';

import 'package:disciline/core/direction.dart';
import 'package:disciline/core/motion/app_springs.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/motion/pressable.dart';
import 'package:disciline/core/motion/spring_controller.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/core/theme/app_metrics.dart';
import 'package:disciline/core/theme/app_typography.dart';
import 'package:disciline/ui/glass/glass.dart';

/// Every glass surface over busy content, for checking by eye.
///
/// A developer tool, which is why it lives with the tests. The tabs switch the tier, the round button raises and lowers the sheet
/// and the toast. To run it, pass it as `home` to `DiscilineApp`.
class GlassGallery extends StatefulWidget {
  /// Creates the gallery, showing [initialQuality] first.
  const GlassGallery({
    super.key,
    this.initialQuality = GlassQuality.refractive,
    this.sheetOpen = false,
    this.contentUnderneath = true,
  });

  /// The tier shown first.
  final GlassQuality initialQuality;

  /// Whether the sheet starts raised.
  final bool sheetOpen;

  /// Passed to every surface.
  final bool contentUnderneath;

  @override
  State<GlassGallery> createState() => _GlassGalleryState();
}

class _GlassGalleryState extends State<GlassGallery> with SingleTickerProviderStateMixin {
  late final ValueNotifier<GlassQuality> _quality = ValueNotifier<GlassQuality>(
    widget.initialQuality,
  );
  late final SpringController _sheet = SpringController(
    vsync: this,
    value: widget.sheetOpen ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    // Without the shader the refractive tier draws as frosted.
    GlassShader.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _quality.dispose();
    _sheet.dispose();
    super.dispose();
  }

  void _toggleSheet() => _sheet.animateTo(
    _sheet.target == 0 ? 1 : 0,
    spring: AppSprings.gesture,
    policy: MotionPolicy.of(context),
  );

  @override
  Widget build(BuildContext context) {
    return GlassQualityScope(
      quality: _quality,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: _BusyContent()),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: GlassTopBar(
              contentUnderneath: widget.contentUnderneath,
              leading: ValueListenableBuilder<GlassQuality>(
                valueListenable: _quality,
                builder: (context, quality, _) => Text(quality.name, style: AppText.wordmark),
              ),
            ),
          ),
          Positioned(
            left: AppSizes.bottomBarInset,
            right: AppSizes.bottomBarInset,
            bottom: AppSizes.bottomBarFloat,
            child: GlassBottomBar(
              contentUnderneath: widget.contentUnderneath,
              button: Pressable(
                onPressed: _toggleSheet,
                borderRadius: AppRadii.pillBorder,
                child: const DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.ink),
                ),
              ),
              child: Row(
                children: <Widget>[
                  _tierTab(GlassQuality.refractive),
                  const SizedBox(width: GlassBottomBarShape.centerGap),
                  _tierTab(GlassQuality.frosted),
                  _tierTab(GlassQuality.solid),
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _sheet,
            builder: (context, child) => Positioned(
              left: 0,
              right: 0,
              bottom: -300 * (1 - _sheet.value),
              height: 280,
              child: child!,
            ),
            child: GlassSheetSurface(
              contentUnderneath: widget.contentUnderneath,
              child: const Align(alignment: Alignment(0, -0.6), child: _Lines()),
            ),
          ),
          AnimatedBuilder(
            animation: _sheet,
            builder: (context, child) => Positioned(
              left: 0,
              right: 0,
              bottom: 310 * _sheet.value - 80,
              child: Center(child: child),
            ),
            child: const GlassToastSurface(child: _Lines()),
          ),
        ],
      ),
    );
  }

  Widget _tierTab(GlassQuality quality) => Expanded(
    child: Pressable(
      onPressed: () => _quality.value = quality,
      child: Center(
        child: Text(quality.name, style: AppText.tab.copyWith(shadows: glassTextShadows)),
      ),
    ),
  );
}

/// Stripes, blocks and figures in the tracker colours: the kind of detail
/// that shows bending, colour fringes and blur.
class _BusyContent extends StatelessWidget {
  const _BusyContent();

  @override
  Widget build(BuildContext context) {
    const palette = AppColors.trackerPalette;
    return ListView.builder(
      itemCount: 60,
      itemExtent: 44,
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: Row(
          children: <Widget>[
            for (var j = 0; j < 6; j++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (i + j).isEven ? palette[(i * 3 + j) % palette.length] : null,
                    border: Border.all(color: AppColors.ink),
                  ),
                  child: Text(AppFormat.number(i * 6 + j), style: AppText.figureRow),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A few plain bars standing in for text on a surface.
class _Lines extends StatelessWidget {
  const _Lines();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      for (final width in const <double>[180, 140])
        Container(
          width: width,
          height: 6,
          margin: const EdgeInsets.symmetric(vertical: 5),
          decoration: const BoxDecoration(color: AppColors.ink, borderRadius: AppRadii.pillBorder),
        ),
    ],
  );
}
