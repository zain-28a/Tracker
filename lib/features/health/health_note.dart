import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';

/// A quiet sentence about the state of the health data, with what can be done
/// about it.
class HealthNote extends StatelessWidget {
  /// Shows [text], and a button when there is an [action].
  const HealthNote(this.text, {super.key, this.action, this.onAction, this.detail});

  /// The sentence.
  final String text;

  /// What the button says.
  final String? action;

  /// The technical side of a failure, for the user to pass on.
  final String? detail;

  /// What it does.
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(text, style: AppText.meta),
      if (detail != null) ...<Widget>[
        const SizedBox(height: AppSpacing.xs),
        Text(AppFormat.ltr(detail!), style: AppText.meta.copyWith(color: AppColors.faint)),
      ],
      if (action != null) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        AppChip(label: action!, onPressed: () => unawaited(onAction?.call())),
      ],
    ],
  );
}
