import 'package:flutter/widgets.dart';

import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../health/health_note.dart';
import 'screen_time_controller.dart';
import 'screen_time_text.dart';

/// What stands in the way, what to do about it, and for a refused permission
/// the hint about Android's restricted settings.
class ScreenTimeProblem extends StatelessWidget {
  /// Shows the problem of [controller]; only while there is one.
  const ScreenTimeProblem(this.controller, {super.key});

  /// The reader.
  final ScreenTimeController controller;

  @override
  Widget build(BuildContext context) {
    final text = ScreenTimeText(context);
    final l10n = text.l10n;
    final denied = controller.status == ScreenTimeStatus.needsPermission;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        HealthNote(
          text.problem(controller.status)!,
          detail: controller.errorDetails,
          action: denied ? l10n.screenTimeAllow : l10n.screenTimeRetry,
          onAction: denied ? controller.openAccessSettings : controller.refresh,
        ),
        if (denied) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Text(l10n.screenTimeRestricted, style: AppText.meta),
          const SizedBox(height: AppSpacing.sm),
          AppChip(label: l10n.screenTimeAppInfo, onPressed: controller.openAppInfo),
        ],
      ],
    );
  }
}
