import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import 'buttons.dart';

/// What a screen shows before it has anything: one short line and one action.
class EmptyState extends StatelessWidget {
  /// Creates an empty state.
  const EmptyState({super.key, required this.message, this.actionLabel, this.onAction})
    : assert((actionLabel == null) == (onAction == null), 'An action needs a label and a callback');

  /// One short sentence.
  final String message;

  /// The one thing to do next.
  final String? actionLabel;

  /// Does it.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              message,
              style: AppText.rowTitle.copyWith(color: AppColors.soft),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              PrimaryButton.compact(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    ),
  );
}
