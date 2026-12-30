import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';

/// A quiet sentence about the state of the health data, with what can be done
/// about it.
class HealthNote extends StatelessWidget {
  /// Shows [text], and a button when there is an [action].
  const HealthNote(this.text, {super.key, this.action, this.onAction});

  /// The sentence.
  final String text;

  /// What the button says.
  final String? action;

  /// What it does.
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(text, style: AppText.meta),
      if (action != null) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        AppChip(label: action!, onPressed: () => unawaited(onAction?.call())),
      ],
    ],
  );
}
