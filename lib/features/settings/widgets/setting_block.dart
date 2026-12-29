import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import 'fading_text.dart';

/// A row of a [GroupedList] for a choice that needs the full width: its name,
/// the control under it, and a line that explains the present state.
class SettingBlock extends StatelessWidget {
  /// Creates a block named [title] around [control].
  const SettingBlock({
    super.key,
    required this.title,
    required this.control,
    this.notes = const <String>[],
  });

  /// The name of the setting.
  final String title;

  /// The control, usually a segmented control.
  final Widget control;

  /// Quiet sentences under the control. They cross-fade when they change.
  final List<String> notes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: GroupPosition.isFirstOf(context)
            ? null
            : const Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: title,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(child: Text(title, style: AppText.rowTitle)),
              const SizedBox(height: AppSpacing.xs),
              control,
              if (notes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: FadingText(notes.join('\n'), style: AppText.meta),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
