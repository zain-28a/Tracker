import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../ui/controls/controls.dart';
import '../../../../ui/sheets/app_sheet.dart';
import '../../tracker_badge.dart';
import '../editor_controller.dart';
import 'gradient_slider.dart';
import 'readable_color.dart';

/// Opens the colour mixer. The tracker takes the colour as it is mixed.
Future<void> showColorSheet(BuildContext context, EditorController controller) =>
    showAppSheet<void>(
      context,
      title: context.l10n.editorColorCustom,
      barrierLabel: context.l10n.actionClose,
      builder: (context) => _ColorMixer(controller: controller),
      footer: (context) => PrimaryButton(
        label: context.l10n.actionDone,
        onPressed: () => AppSheetController.of(context).close(),
      ),
    );

class _ColorMixer extends StatefulWidget {
  const _ColorMixer({required this.controller});

  final EditorController controller;

  @override
  State<_ColorMixer> createState() => _ColorMixerState();
}

class _ColorMixerState extends State<_ColorMixer> {
  // The handles are kept, not read back from the colour: at the grey end the
  // hue would be lost.
  late ReadableColor _mix = ReadableColor.of(Color(widget.controller.tracker.color));

  void _set(ReadableColor mix) {
    setState(() => _mix = mix);
    widget.controller.edit((t) => t.copyWith(color: mix.color.toARGB32()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = _mix.color;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.lg),
            child: TrackerBadge(iconKey: widget.controller.tracker.icon, color: color, size: 72),
          ),
        ),
        GradientSlider(
          label: l10n.editorColorHue,
          value: _mix.hue,
          thumbColor: color,
          colors: <Color>[for (var i = 0; i <= 12; i++) _mix.copyWith(hue: i / 12).color],
          onChanged: (v) => _set(_mix.copyWith(hue: v)),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientSlider(
          label: l10n.editorColorStrength,
          value: _mix.strength,
          thumbColor: color,
          colors: <Color>[for (var i = 0; i <= 4; i++) _mix.copyWith(strength: i / 4).color],
          onChanged: (v) => _set(_mix.copyWith(strength: v)),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientSlider(
          label: l10n.editorColorBrightness,
          value: _mix.brightness,
          thumbColor: color,
          colors: <Color>[for (var i = 0; i <= 4; i++) _mix.copyWith(brightness: i / 4).color],
          onChanged: (v) => _set(_mix.copyWith(brightness: v)),
        ),
      ],
    );
  }
}
