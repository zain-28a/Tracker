import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/controls/controls.dart';
import '../entry_form.dart';

/// A number typed on the sheet's pad, with a minus and a plus at its sides
/// for small corrections. Tapping the figure brings the pad to it.
class NumberField extends StatelessWidget {
  /// Edits [field] of [form].
  const NumberField({super.key, required this.form, required this.field, required this.large});

  /// The sheet's state.
  final EntryForm form;

  /// A number field.
  final FieldDefinition field;

  /// Whether this is the primary field.
  final bool large;

  void _step(BuildContext context, NumberPadController pad, int direction) {
    FeedbackScope.of(context).play(FeedbackToken.tick);
    final next = (pad.number ?? 0) + direction;
    pad.number = next < 0 ? 0 : double.parse(next.toStringAsFixed(2));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pad = form.inputs.padOf(field);
    final number = pad.number ?? 0;
    final active = form.padField?.id == field.id;
    return GeometryLtr(
      child: Row(
        children: <Widget>[
          _HoldStep(
            glyph: Glyph.minus,
            large: large,
            label: l10n.entryDecrease(field.name),
            onTrigger: number > 0 ? () => _step(context, pad, -1) : null,
          ),
          Expanded(
            child: Pressable(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                form.inputs.focusPad(field);
              },
              feedback: active ? null : FeedbackToken.selection,
              semanticLabel: l10n.entryTypeNumber(field.name),
              borderRadius: AppRadii.fieldBorder,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                child: ReadingDirection(
                  child: Center(
                    child: NumberReadout(
                      controller: pad,
                      unit: field.unit,
                      style: large ? AppText.figureHero : AppText.figureMedium,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _HoldStep(
            glyph: Glyph.plus,
            large: large,
            label: l10n.entryIncrease(field.name),
            onTrigger: number < 999999 ? () => _step(context, pad, 1) : null,
          ),
        ],
      ),
    );
  }
}

/// A round minus or plus that repeats, faster and faster, while held.
class _HoldStep extends StatelessWidget {
  const _HoldStep({
    required this.glyph,
    required this.large,
    required this.label,
    required this.onTrigger,
  });

  final Glyph glyph;
  final bool large;
  final String label;
  final VoidCallback? onTrigger;

  @override
  Widget build(BuildContext context) => PressReaction(
    builder: (context, press, onPressedChanged) => HoldPressable(
      onTrigger: onTrigger,
      repeats: true,
      semanticLabel: label,
      pressedScale: 0.93,
      borderRadius: AppRadii.pillBorder,
      onPressedChanged: onPressedChanged,
      child: CircleFace(
        diameter: large ? 44 : AppSizes.roundButton,
        icon: GlyphIcon(glyph, size: large ? 16 : 13, stroke: 2.2, color: AppColors.ink),
        press: press,
        enabled: onTrigger != null,
      ),
    ),
  );
}
