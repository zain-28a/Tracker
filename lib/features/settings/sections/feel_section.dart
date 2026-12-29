import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/feedback/haptic_capability.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/settings/app_settings.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/glass/glass_quality.dart';
import '../widgets/setting_block.dart';

/// Vibration, glass and motion.
///
/// Sounds are not here: this stage ships no sounds, and a switch that changes
/// nothing would be a dead control.
class FeelSection extends StatelessWidget {
  /// Creates the section.
  const FeelSection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<HapticCapability>(
    valueListenable: AppScope.of(context).feedback.hapticCapability,
    builder: (context, capability, _) {
      final settings = AppScope.settingsOf(context);
      return GroupedList(
        header: context.l10n.settingsSectionFeel,
        children: <Widget>[
          if (capability.isSupported)
            _haptics(context, settings, capability)
          else
            GroupedRow(
              title: context.l10n.settingsHaptics,
              subtitle: context.l10n.settingsHapticsNone,
            ),
          _glass(context, settings),
          _motion(context, settings),
        ],
      );
    },
  );

  Widget _haptics(BuildContext context, AppSettings settings, HapticCapability capability) {
    final l10n = context.l10n;
    final app = AppScope.of(context);
    final device = switch (capability.tier) {
      HapticTier.rich => l10n.settingsHapticsRich,
      HapticTier.clear => l10n.settingsHapticsClear,
      HapticTier.reduced => l10n.settingsHapticsReduced,
      HapticTier.system => l10n.settingsHapticsSystem,
      HapticTier.none || HapticTier.unknown => null,
    };
    return SettingBlock(
      title: l10n.settingsHaptics,
      control: SegmentedControl<HapticsLevel>(
        segments: <Segment<HapticsLevel>>[
          Segment<HapticsLevel>(value: HapticsLevel.off, label: l10n.settingsHapticsOff),
          Segment<HapticsLevel>(value: HapticsLevel.light, label: l10n.settingsHapticsLight),
          Segment<HapticsLevel>(value: HapticsLevel.full, label: l10n.settingsHapticsFull),
        ],
        selected: settings.haptics,
        onChanged: (level) {
          app.settings.update((s) => s.copyWith(haptics: level));
          // A sample at the new level, which applies already.
          app.feedback.play(FeedbackToken.success);
        },
      ),
      notes: <String>[
        if (!capability.systemEnabled)
          l10n.settingsHapticsBlocked
        else ...<String>[
          ?device,
          if (settings.haptics == HapticsLevel.light) l10n.settingsHapticsLightHint,
        ],
      ],
    );
  }

  Widget _glass(BuildContext context, AppSettings settings) {
    final l10n = context.l10n;
    final app = AppScope.of(context);
    final drawn = GlassQualityScope.of(context);
    String name(GlassQuality quality) => switch (quality) {
      GlassQuality.refractive => l10n.settingsGlassRefractive,
      GlassQuality.frosted => l10n.settingsGlassFrosted,
      GlassQuality.solid => l10n.settingsGlassSolid,
    };
    return SettingBlock(
      title: l10n.settingsGlass,
      control: SegmentedControl<GlassQuality>(
        segments: <Segment<GlassQuality>>[
          for (final quality in GlassQuality.values)
            Segment<GlassQuality>(value: quality, label: name(quality)),
        ],
        selected: settings.glassQuality,
        onChanged: (quality) => app.settings.update((s) => s.copyWith(glassQuality: quality)),
      ),
      notes: <String>[
        l10n.settingsGlassHint,
        if (drawn != settings.glassQuality) l10n.settingsGlassShowing(name(drawn)),
      ],
    );
  }

  Widget _motion(BuildContext context, AppSettings settings) {
    final l10n = context.l10n;
    final app = AppScope.of(context);
    final reduced = settings.motion == MotionPreference.reduced;
    return SettingBlock(
      title: l10n.settingsMotion,
      control: SegmentedControl<MotionPreference>(
        segments: <Segment<MotionPreference>>[
          Segment<MotionPreference>(
            value: MotionPreference.system,
            label: l10n.settingsFollowDevice,
          ),
          Segment<MotionPreference>(
            value: MotionPreference.reduced,
            label: l10n.settingsMotionReduced,
          ),
        ],
        selected: settings.motion,
        onChanged: (motion) => app.settings.update((s) => s.copyWith(motion: motion)),
      ),
      notes: <String>[
        if (reduced)
          l10n.settingsMotionReducedHint
        else if (MotionPolicy.of(context).isFull)
          l10n.settingsMotionSystemHint
        else
          l10n.settingsMotionSystemReducedHint,
      ],
    );
  }
}
