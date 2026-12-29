import 'package:flutter/services.dart' show TextCapitalization;
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/controls/controls.dart';
import '../entry_form.dart';
import 'choice_fields.dart';
import 'number_field.dart';
import 'time_fields.dart';

/// One field of the form: its name and the input that fits its type.
///
/// The primary field is always open. The wheels of the other fields would
/// make the sheet very tall, so they wait behind "Add" until they are wanted
/// and can be cleared again.
class FieldSection extends StatelessWidget {
  /// Edits [field] of [form].
  const FieldSection({super.key, required this.form, required this.field});

  /// The sheet's state.
  final EntryForm form;

  /// The field.
  final FieldDefinition field;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primary = field.id == form.tracker.primaryFieldId;
    final hasValue = form.inputs.valueOf(field) != null;
    final folds =
        !primary &&
        switch (field.type) {
          FieldType.timeRange || FieldType.timeOfDay || FieldType.duration => true,
          _ => false,
        };
    final showsName = !primary || form.tracker.fields.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (showsName)
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: folds ? AppSizes.minTouch : 28),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    field.name,
                    style: AppText.tileTitle.copyWith(color: AppColors.soft),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (folds)
                  hasValue
                      ? IconCircleButton(
                          tone: CircleTone.plain,
                          semanticLabel: l10n.entryClearValue(field.name),
                          onPressed: () => form.inputs.clearValue(field),
                          icon: const GlyphIcon(Glyph.close, size: 13, color: AppColors.muted),
                        )
                      : AppChip(
                          label: l10n.entryAddValue,
                          semanticLabel: '${l10n.entryAddValue}: ${field.name}',
                          onPressed: () => form.inputs.addValue(field),
                        ),
              ],
            ),
          ),
        if (!folds || hasValue) _input(l10n, primary: primary),
      ],
    );
  }

  Widget _input(AppLocalizations l10n, {required bool primary}) => switch (field.type) {
    FieldType.timeRange => TimeRangeField(form: form, field: field),
    FieldType.timeOfDay => TimeOfDayField(form: form, field: field),
    FieldType.duration => DurationField(form: form, field: field),
    FieldType.number => NumberField(form: form, field: field, large: primary),
    FieldType.yesNo => YesNoField(form: form, field: field, large: primary),
    FieldType.rating => RatingField(form: form, field: field, large: primary),
    FieldType.singleSelect || FieldType.multiSelect => SelectField(form: form, field: field),
    FieldType.text => Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: form.inputs.setTextFocused,
      child: TextFieldWell(
        controller: form.inputs.textOf(field),
        semanticLabel: field.name,
        hint: l10n.entryTextHint,
        minLines: primary ? 3 : 1,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        keyboardType: TextInputType.multiline,
      ),
    ),
  };
}
