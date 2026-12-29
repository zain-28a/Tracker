import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../editor_controller.dart';
import '../editor_text.dart';
import '../widgets/editor_section.dart';
import '../widgets/reorder_rows.dart';
import 'field_sheet.dart';
import 'field_type_grid.dart';

/// What the tracker records: the list of its fields. While it is empty the
/// nine types are offered in place.
class FieldsSection extends StatelessWidget {
  /// Creates the section.
  const FieldsSection({super.key, required this.controller, required this.onUndoable});

  /// The editor's state.
  final EditorController controller;

  /// Tells the user what happened, with a way to undo it.
  final void Function(String message, VoidCallback undo) onUndoable;

  void _add(BuildContext context, FieldType type) {
    final field = controller.addField(type, context.l10n.editorFieldType(type.name));
    _open(context, field.id);
  }

  void _open(BuildContext context, String id) =>
      showFieldSheet(context, controller, id, onRemove: (id) => _remove(context, id));

  void _remove(BuildContext context, String id) {
    final name = controller.tracker.field(id)?.name.trim() ?? '';
    final undo = controller.removeField(id);
    onUndoable(context.l10n.editorFieldRemoved(name), undo);
  }

  Future<void> _pickType(BuildContext context) async {
    final type = await showFieldTypeSheet(context);
    if (type != null && context.mounted) _add(context, type);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final issues = controller.shownIssues;
    final fields = controller.tracker.fields;
    return EditorSection(
      title: l10n.editorFieldsTitle,
      error: (issues?.fieldsMissing ?? false) ? l10n.editorFieldsMissing : null,
      child: fields.isEmpty ? _empty(context) : _list(context),
    );
  }

  Widget _empty(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.tilePadding),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(context.l10n.editorFieldsEmpty, style: AppText.body),
        const SizedBox(height: AppSpacing.md),
        FieldTypeGrid(onPicked: (type) => _add(context, type)),
      ],
    ),
  );

  Widget _list(BuildContext context) {
    final l10n = context.l10n;
    final text = EditorText.of(context);
    final fields = controller.tracker.fields;
    final issues = controller.shownIssues?.fields;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ReorderRows(
          itemCount: fields.length,
          itemKey: (i) => ValueKey<String>(fields[i].id),
          onReorder: controller.moveField,
          itemBuilder: (context, i, handle) {
            final field = fields[i];
            final issue = issues?[field.id];
            final isMain = fields.length > 1 && field.id == controller.tracker.primaryFieldId;
            return GroupPosition(
              isFirst: i == 0,
              child: SwipeActionRow(
                mergeSemantics: false,
                endAction: SwipeAction(
                  icon: (color) => GlyphIcon(Glyph.close, color: color),
                  label: l10n.editorFieldRemove,
                  removesRow: true,
                  onTriggered: () => _remove(context, field.id),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Stack(
                      children: <Widget>[
                        GroupedRow(
                          leading: Icon(
                            fieldTypeIcon(field.type),
                            size: 20,
                            color: AppColors.muted,
                          ),
                          title: field.name.trim().isEmpty
                              ? l10n.editorFieldName
                              : field.name.trim(),
                          subtitle: text.fieldSummary(field),
                          onPressed: () => _open(context, field.id),
                          showChevron: fields.length == 1,
                          trailing: fields.length == 1
                              ? null
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    if (isMain) AppChip(label: l10n.editorFieldMain),
                                    const SizedBox.square(dimension: AppSizes.minTouch),
                                  ],
                                ),
                        ),
                        // Over the row, not in it: a drag must not press the row.
                        if (fields.length > 1)
                          PositionedDirectional(
                            top: 0,
                            bottom: 0,
                            end: AppSpacing.sm,
                            child: Center(child: handle),
                          ),
                      ],
                    ),
                    ErrorLine(issue?.text(l10n)),
                    if (issue != null) const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            );
          },
        ),
        GroupPosition(
          isFirst: false,
          child: GroupedRow(
            leading: const SizedBox.square(
              dimension: 20,
              child: Center(child: GlyphIcon(Glyph.plus, size: 14, stroke: 2)),
            ),
            title: l10n.editorFieldAdd,
            onPressed: () => _pickType(context),
          ),
        ),
      ],
    );
  }
}
