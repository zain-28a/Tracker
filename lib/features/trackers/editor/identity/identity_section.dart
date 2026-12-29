import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../ui/controls/controls.dart';
import '../../tracker_badge.dart';
import '../editor_controller.dart';
import '../widgets/editor_section.dart';
import 'color_grid.dart';
import 'color_sheet.dart';
import 'icon_picker/icon_sheet.dart';
import 'icon_picker/icon_suggestions.dart';

/// Who the tracker is: its icon, its name and its colour.
class IdentitySection extends StatelessWidget {
  /// Creates the section. [name] holds the text of the name field.
  const IdentitySection({
    super.key,
    required this.controller,
    required this.name,
    required this.nameFocus,
  });

  /// The editor's state.
  final EditorController controller;

  /// The text of the name field.
  final TextEditingController name;

  /// The focus of the name field.
  final FocusNode nameFocus;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tracker = controller.tracker;
    final color = Color(tracker.color);
    return EditorSection(
      hero: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.tilePadding,
          AppSpacing.tilePadding,
          AppSpacing.tilePadding,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Pressable(
                  onPressed: () => showIconSheet(context, controller),
                  semanticLabel: l10n.editorIconChange,
                  excludeSemantics: true,
                  pressedScale: 0.93,
                  borderRadius: AppRadii.pillBorder,
                  child: TrackerBadge(iconKey: tracker.icon, color: color, size: 52),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFieldWell(
                    semanticLabel: l10n.editorNameLabel,
                    hint: l10n.editorNameLabel,
                    controller: name,
                    focusNode: nameFocus,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onChanged: (text) => controller.edit((t) => t.copyWith(name: text)),
                  ),
                ),
              ],
            ),
            ErrorLine(
              (controller.shownIssues?.nameMissing ?? false) ? l10n.editorNameMissing : null,
              inset: 0,
            ),
            IconSuggestions(
              name: tracker.name,
              iconKey: tracker.icon,
              color: color,
              onChosen: (key) => controller.edit((t) => t.copyWith(icon: key)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: l10n.editorColorLabel,
              child: ColorGrid(
                color: color,
                onChanged: (c) => controller.edit((t) => t.copyWith(color: c.toARGB32())),
                onCustom: () => showColorSheet(context, controller),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
