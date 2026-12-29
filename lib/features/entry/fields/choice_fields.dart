import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/controls/controls.dart';
import '../entry_form.dart';
import 'choice_target.dart';

/// Yes or no, as two targets. Tapping the chosen answer of an optional field
/// takes it back.
class YesNoField extends StatelessWidget {
  /// Edits [field] of [form].
  const YesNoField({super.key, required this.form, required this.field, required this.large});

  /// The sheet's state.
  final EntryForm form;

  /// A yes/no field.
  final FieldDefinition field;

  /// Whether this is the primary field.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final value = form.inputs.valueOf(field);
    final chosen = value is YesNoValue ? value.value : null;
    Widget target(bool answer, Glyph glyph, String label) => Expanded(
      child: ChoiceTarget(
        lit: chosen == answer,
        selected: chosen == answer,
        color: answer ? Color(form.tracker.color) : AppColors.soft,
        height: large ? 92 : 48,
        semanticLabel: '${field.name}: $label',
        feedback: answer ? FeedbackToken.toggleOn : FeedbackToken.toggleOff,
        onPressed: () =>
            form.inputs.setValue(field, chosen == answer && !large ? null : YesNoValue(answer)),
        child: (color) => Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            GlyphIcon(glyph, size: large ? 18 : 14, stroke: large ? 2.6 : 2.2, color: color),
            const SizedBox(width: AppSpacing.sm),
            Text(
              label,
              style: (large ? AppText.heading : AppText.tileTitle).copyWith(color: color),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: <Widget>[
        target(true, Glyph.check, l10n.entryYes),
        const SizedBox(width: AppSpacing.tileGap),
        target(false, Glyph.close, l10n.entryNo),
      ],
    );
  }
}

/// A rating as one target per point, lit up to the chosen one. Low is at the
/// left in both languages. More than six points take two rows, so that every
/// target stays wide enough for a finger.
class RatingField extends StatelessWidget {
  /// Edits [field] of [form].
  const RatingField({super.key, required this.form, required this.field, required this.large});

  /// The sheet's state.
  final EntryForm form;

  /// A rating field.
  final FieldDefinition field;

  /// Whether this is the primary field.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final value = form.inputs.valueOf(field);
    final chosen = value is RatingValue ? value.value : 0;
    final max = field.ratingMax;
    final perRow = max > 6 ? (max / 2).ceil() : max;
    Widget target(int n) => ChoiceTarget(
      lit: n <= chosen,
      selected: n == chosen,
      color: Color(form.tracker.color),
      height: large ? 56 : 46,
      semanticLabel: '${field.name}: ${context.l10n.entryRatingOf(n, max)}',
      onPressed: () => form.inputs.setValue(field, n == chosen && !large ? null : RatingValue(n)),
      child: (color) => Text(
        '$n',
        style: (large ? AppText.figureHeroUnit : AppText.figureRow).copyWith(color: color),
      ),
    );
    return GeometryLtr(
      child: Column(
        children: <Widget>[
          for (var first = 1; first <= max; first += perRow) ...<Widget>[
            if (first > 1) const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                for (var n = first; n < first + perRow; n++) ...<Widget>[
                  if (n > first) const SizedBox(width: AppSpacing.sm),
                  Expanded(child: n > max ? const SizedBox.shrink() : target(n)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The user's options as chips: one or several can be on. Tapping the chosen
/// one takes it back.
class SelectField extends StatelessWidget {
  /// Edits [field] of [form].
  const SelectField({super.key, required this.form, required this.field});

  /// The sheet's state.
  final EntryForm form;

  /// A single or multi select field.
  final FieldDefinition field;

  @override
  Widget build(BuildContext context) {
    final value = form.inputs.valueOf(field);
    final chosen = switch (value) {
      SingleSelectValue(:final optionId) => <String>{optionId},
      MultiSelectValue(:final optionIds) => optionIds,
      _ => const <String>{},
    };
    void toggle(String id) {
      if (field.type == FieldType.singleSelect) {
        form.inputs.setValue(field, chosen.contains(id) ? null : SingleSelectValue(id));
        return;
      }
      final next = <String>{...chosen};
      if (!next.remove(id)) next.add(id);
      form.inputs.setValue(field, next.isEmpty ? null : MultiSelectValue(next));
    }

    return Wrap(
      spacing: AppSpacing.sm,
      children: <Widget>[
        for (final option in field.options)
          AppChip(
            label: option.label,
            selected: chosen.contains(option.id),
            onPressed: () => toggle(option.id),
          ),
      ],
    );
  }
}
