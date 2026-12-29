import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../trackers/editor/widgets/select_mark.dart';

/// How well a finished task went, 1 to 5, left to right in both languages.
/// Tapping the chosen figure clears it.
class QualityPicker extends StatelessWidget {
  /// Creates the picker.
  const QualityPicker({super.key, required this.value, required this.onChanged});

  /// The rating, or `null`.
  final int? value;

  /// Called with the new rating, or `null` when it was cleared.
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => GeometryLtr(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        for (var i = TaskCompletion.minQuality; i <= TaskCompletion.maxQuality; i++)
          Pressable(
            onPressed: () => onChanged(i == value ? null : i),
            selected: i == value,
            pressedScale: 0.9,
            semanticLabel: context.l10n.entryRatingOf(i, TaskCompletion.maxQuality),
            excludeSemantics: true,
            borderRadius: AppRadii.pillBorder,
            child: SizedBox.square(
              dimension: 50,
              child: SelectMark(
                selected: i <= (value ?? 0),
                builder: (context, t) => RaisedSurface(
                  style: RaisedStyle.lerp(RaisedStyle.dark, _lit, t),
                  radius: AppRadii.pill,
                  child: Center(
                    child: Text(
                      '$i',
                      style: AppText.figureRow.copyWith(
                        height: 1,
                        color: Color.lerp(AppColors.soft, AppColors.onWhite, t),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  static const RaisedStyle _lit = RaisedStyle(
    face: AppColors.whiteButton,
    rim: AppColors.ink,
    shadowOffset: 2,
    shadowSigma: 1.5,
  );
}
