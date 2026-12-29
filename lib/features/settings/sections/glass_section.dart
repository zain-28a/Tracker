import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/glass/glass_quality.dart';
import '../widgets/fading_text.dart';
import '../widgets/glass_swatch.dart';

/// What marks the open tab on the bottom bar: the bubble or the pill, side by
/// side for as long as the owner compares them.
class BarIndicatorSection extends StatelessWidget {
  /// Creates the section.
  const BarIndicatorSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = AppScope.of(context).settings;
    final chosen = AppScope.settingsOf(context).barIndicator;
    final hidden =
        chosen == BarIndicator.bubble &&
        (GlassQualityScope.of(context) == GlassQuality.solid ||
            !MotionPolicy.of(context).allowsSpatial);
    return GroupedList(
      header: l10n.settingsBarIndicator,
      footer: hidden ? l10n.settingsBarIndicatorUnavailable : null,
      children: <Widget>[
        for (final indicator in BarIndicator.values)
          _ChoiceRow(
            title: switch (indicator) {
              BarIndicator.bubble => l10n.settingsBarIndicatorBubble,
              BarIndicator.pill => l10n.settingsBarIndicatorPill,
            },
            hint: switch (indicator) {
              BarIndicator.bubble => l10n.settingsBarIndicatorBubbleHint,
              BarIndicator.pill => l10n.settingsBarIndicatorPillHint,
            },
            selected: indicator == chosen,
            onPressed: () => settings.update((s) => s.copyWith(barIndicator: indicator)),
          ),
      ],
    );
  }
}

/// How the glass is drawn: first what is on the screen right now, and why if
/// that is not what was chosen, then the choices.
///
/// The top row follows the glass itself and changes the moment it does.
class GlassSection extends StatelessWidget {
  /// Creates the section.
  const GlassSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = AppScope.of(context).settings;
    final chosen = AppScope.settingsOf(context).glassChoice;
    return GroupedList(
      header: l10n.settingsGlass,
      children: <Widget>[
        const _Showing(),
        for (final choice in GlassChoice.values)
          _Choice(
            choice: choice,
            selected: choice == chosen,
            onPressed: () => settings.update((s) => s.copyWith(glassChoice: choice)),
          ),
      ],
    );
  }
}

String _name(AppLocalizations l10n, GlassQuality quality) => switch (quality) {
  GlassQuality.refractive => l10n.settingsGlassRefractive,
  GlassQuality.frosted => l10n.settingsGlassFrosted,
  GlassQuality.solid => l10n.settingsGlassSolid,
};

class _Showing extends StatelessWidget {
  const _Showing();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final app = AppScope.of(context);
    // Rebuilds this row whenever another tier is drawn.
    final drawn = GlassQualityScope.of(context);
    final limit = switch (app.glassQuality) {
      final GlassQualityController controller => controller.limit,
      _ => null,
    };
    final reason = switch (limit) {
      null => null,
      GlassLimit.slow => l10n.settingsGlassSlow,
      GlassLimit.unsupported => l10n.settingsGlassUnsupported,
      GlassLimit.highContrast => l10n.settingsGlassContrast,
    };
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.tilePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            container: true,
            liveRegion: true,
            child: MergeSemantics(
              child: Row(
                children: <Widget>[
                  GlassSwatch(quality: drawn, size: const Size(58, 38)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(l10n.settingsGlassNow, style: AppText.caption),
                        FadingText(_name(l10n, drawn), style: AppText.heading),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (reason != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(reason, style: AppText.body),
          ],
          if (limit == GlassLimit.slow) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: GhostButton(
                compact: true,
                label: l10n.settingsGlassReturn,
                onPressed: () =>
                    app.settings.update((s) => s.copyWith(glassChoice: GlassChoice.refractive)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.choice, required this.selected, required this.onPressed});

  final GlassChoice choice;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, hint) = switch (choice) {
      GlassChoice.automatic => (l10n.settingsGlassAutomatic, l10n.settingsGlassAutomaticHint),
      GlassChoice.refractive => (l10n.settingsGlassRefractive, l10n.settingsGlassRefractiveHint),
      GlassChoice.frosted => (l10n.settingsGlassFrosted, l10n.settingsGlassFrostedHint),
      GlassChoice.solid => (l10n.settingsGlassSolid, l10n.settingsGlassSolidHint),
    };
    return _ChoiceRow(title: title, hint: hint, selected: selected, onPressed: onPressed);
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.hint,
    required this.selected,
    required this.onPressed,
  });

  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GroupedRow(
      title: title,
      subtitle: hint,
      selected: selected,
      trailing: AnimatedOpacity(
        opacity: selected ? 1 : 0,
        duration: MotionPolicy.of(context).duration(AppDurations.fast),
        child: const SizedBox(
          height: AppSizes.minTouch,
          child: GlyphIcon(Glyph.check, size: 18, stroke: 2.4, color: AppColors.ink),
        ),
      ),
      onPressed: onPressed,
    );
  }
}
