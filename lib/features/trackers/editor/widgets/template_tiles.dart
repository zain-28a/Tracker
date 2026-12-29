import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../ui/controls/controls.dart';
import '../../tracker_badge.dart';
import '../editor_templates.dart';

/// The examples of the editor as tiles, for a screen without trackers.
/// Choosing one opens the form filled in;
/// nothing is created until the user saves it.
class TemplateTiles extends StatelessWidget {
  /// Creates the tiles.
  const TemplateTiles({super.key, required this.onChosen});

  /// Opens the form with an example.
  final ValueChanged<EditorTemplate> onChosen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Text(l10n.editorExamples, style: AppText.caption),
        ),
        BentoGrid(
          children: <Widget>[
            for (final template in EditorTemplate.values)
              BentoItem.half(
                child: DepthTile(
                  onPressed: () => onChosen(template),
                  child: Row(
                    children: <Widget>[
                      TrackerBadge(iconKey: template.icon, color: Color(template.color), size: 38),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              template.name(l10n),
                              style: AppText.tileTitle.copyWith(color: AppColors.ink),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              template.goalText(l10n),
                              style: AppText.meta,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
