import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';

/// The first thing a new user sees on Today: the line of the logo, what the
/// app is for and the way to the first tracker.
class WelcomeTile extends StatelessWidget {
  /// Creates the tile.
  const WelcomeTile({super.key, required this.onCreate});

  /// Opens an empty tracker form.
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DepthTile(
      hero: true,
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xl),
      child: Column(
        children: <Widget>[
          const GlowLine(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.todayWelcomeTitle,
                      style: AppText.title,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(l10n.todayEmptyMessage, style: AppText.body, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(label: l10n.todayCreateFirst, onPressed: onCreate),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
