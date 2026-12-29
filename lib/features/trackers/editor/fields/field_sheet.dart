import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../../../../ui/sheets/app_sheet.dart';
import '../editor_controller.dart';
import '../editor_issues.dart';
import '../widgets/editor_section.dart';
import 'field_type_grid.dart';
import 'options_editor.dart';

/// Opens the settings of the field [id]. Edits apply as they are made, so
/// closing the sheet any way keeps them. [onRemove] is called after the sheet
/// has closed when the user removes the field.
Future<void> showFieldSheet(
  BuildContext context,
  EditorController controller,
  String id, {
  required ValueChanged<String> onRemove,
}) async {
  final outcome = await showAppSheet<_Outcome>(
    context,
    title: context.l10n.editorFieldTitle,
    barrierLabel: context.l10n.actionClose,
    builder: (context) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final field = controller.tracker.field(id);
        return field == null
            ? const SizedBox.shrink()
            : _FieldForm(controller: controller, field: field);
      },
    ),
    footer: (context) => PrimaryButton(
      label: context.l10n.actionDone,
      onPressed: () => AppSheetController.of(context).close(),
    ),
  );
  if (!context.mounted) return;
  switch (outcome) {
    case _Outcome.remove:
      onRemove(id);
    case _Outcome.changeType:
      final type = await showFieldTypeSheet(context);
      if (!context.mounted) return;
      final field = controller.tracker.field(id);
      if (type != null && field != null) {
        final l10n = context.l10n;
        controller.changeFieldType(
          id,
          type,
          oldName: l10n.editorFieldType(field.type.name),
          newName: l10n.editorFieldType(type.name),
        );
      }
      await showFieldSheet(context, controller, id, onRemove: onRemove);
    case null:
      break;
  }
}

enum _Outcome { remove, changeType }

class _FieldForm extends StatefulWidget {
  const _FieldForm({required this.controller, required this.field});

  final EditorController controller;
  final FieldDefinition field;

  @override
  State<_FieldForm> createState() => _FieldFormState();
}

class _FieldFormState extends State<_FieldForm> {
  late final TextEditingController _name = TextEditingController(text: widget.field.name);
  late final TextEditingController _unit = TextEditingController(text: widget.field.unit);

  String get _id => widget.field.id;

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final field = widget.field;
    final controller = widget.controller;
    final issue = controller.issues.fields[_id];
    // A mistake in a name shows at once; choices still being filled in do
    // not, until the user has tried to save.
    final nameIssue = issue == FieldIssue.nameMissing || issue == FieldIssue.nameTaken
        ? issue
        : null;
    final optionIssue = nameIssue == null ? controller.shownIssues?.fields[_id] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _TypeRow(
          type: field.type,
          onChange: controller.fixedFieldIds.contains(_id)
              ? null
              : () => AppSheetController.of(context).close(_Outcome.changeType),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFieldWell(
          semanticLabel: l10n.editorFieldName,
          hint: l10n.editorFieldName,
          controller: _name,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onChanged: (text) => controller.editField(_id, (f) => f.copyWith(name: text)),
        ),
        ErrorLine(nameIssue?.text(l10n), inset: 0),
        ..._settings(context),
        ErrorLine(optionIssue?.text(l10n), inset: 0),
        const SizedBox(height: AppSpacing.md),
        GhostButton(
          label: l10n.editorFieldRemove,
          onPressed: () => AppSheetController.of(context).close(_Outcome.remove),
        ),
      ],
    );
  }

  List<Widget> _settings(BuildContext context) {
    final l10n = context.l10n;
    final field = widget.field;
    final controller = widget.controller;
    const gap = SizedBox(height: AppSpacing.lg);
    Widget caption(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: AppText.caption),
    );
    switch (field.type) {
      case FieldType.number:
        return <Widget>[
          gap,
          caption(l10n.editorUnitLabel),
          TextFieldWell(
            semanticLabel: l10n.editorUnitLabel,
            hint: l10n.editorUnitHint,
            controller: _unit,
            maxLength: 20,
            textInputAction: TextInputAction.done,
            onChanged: (text) => controller.editField(_id, (f) => f.copyWith(unit: text)),
          ),
        ];
      case FieldType.rating:
        return <Widget>[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(child: Text(l10n.editorRatingMax, style: AppText.rowTitle)),
              ValueStepper(
                value: field.ratingMax,
                min: FieldDefinition.minRatingMax,
                max: FieldDefinition.maxRatingMax,
                semanticLabel: l10n.editorRatingMax,
                decreaseLabel: l10n.editorDecrease,
                increaseLabel: l10n.editorIncrease,
                valueWidth: 40,
                onChanged: (v) =>
                    controller.editField(_id, (f) => f.copyWith(ratingMax: v.toInt())),
              ),
            ],
          ),
        ];
      case FieldType.singleSelect || FieldType.multiSelect:
        return <Widget>[
          gap,
          caption(l10n.editorOptionsLabel),
          OptionsEditor(
            options: field.options,
            ids: controller.ids,
            onChanged: (options) => controller.editField(_id, (f) => f.copyWith(options: options)),
          ),
        ];
      case FieldType.timeRange ||
          FieldType.timeOfDay ||
          FieldType.duration ||
          FieldType.yesNo ||
          FieldType.text:
        return const <Widget>[];
    }
  }
}

/// What kind of field this is, and the way to change it while that is still
/// possible.
class _TypeRow extends StatelessWidget {
  const _TypeRow({required this.type, required this.onChange});

  final FieldType type;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: <Widget>[
        Icon(fieldTypeIcon(type), size: 24, color: AppColors.ink),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(l10n.editorFieldType(type.name), style: AppText.rowTitle),
              Text(
                onChange == null ? l10n.editorFieldTypeFixed : l10n.editorFieldTypeHint(type.name),
                style: AppText.meta,
              ),
            ],
          ),
        ),
        if (onChange != null) ...<Widget>[
          const SizedBox(width: AppSpacing.sm),
          GhostButton(compact: true, label: l10n.editorFieldChangeType, onPressed: onChange),
        ],
      ],
    );
  }
}
