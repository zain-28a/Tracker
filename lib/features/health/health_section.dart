import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/controls.dart';
import 'health_controller.dart';
import 'health_note.dart';
import 'health_text.dart';

/// The group on the Settings screen: the switch, what it reads and why, and
/// where the connection stands. Off until the user turns it on.
class HealthSection extends StatefulWidget {
  /// Creates the section. Only for platforms whose source is supported.
  const HealthSection({super.key});

  @override
  State<HealthSection> createState() => _HealthSectionState();
}

class _HealthSectionState extends State<HealthSection> {
  late final HealthController _health = HealthController(AppScope.of(context));

  @override
  void dispose() {
    _health.dispose();
    super.dispose();
  }

  Future<void> _turn(bool on) async {
    await AppScope.of(context).settings.update((s) => s.copyWith(healthEnabled: on));
    if (!on || !mounted) return;
    await _health.refresh();
    // Turning it on asks at once; the text under the group says why.
    if (mounted && _health.status == HealthStatus.needsPermission) await _health.connect();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final on = AppScope.settingsOf(context).healthEnabled;
    return ListenableBuilder(
      listenable: _health,
      builder: (context, _) {
        final text = HealthText(context);
        final status = on ? _health.status : HealthStatus.off;
        final grant = _health.grant;
        final partial = status == HealthStatus.ready && !(grant.sleep && grant.heart);
        final state =
            (on ? text.problem(_health) : null) ??
            switch (status) {
              HealthStatus.ready when !grant.sleep => l10n.healthSleepDenied,
              HealthStatus.ready when !grant.heart => l10n.healthHeartDenied,
              HealthStatus.ready when _health.errorDetails != null => l10n.healthFailed,
              HealthStatus.ready => l10n.healthConnected,
              _ => null,
            };
        return GroupedList(
          header: l10n.healthTitle,
          footer: l10n.healthExplanation,
          children: <Widget>[
            GroupedRow(
              title: l10n.healthSwitch,
              subtitle: l10n.healthSwitchHint,
              trailing: AppToggle(
                value: on,
                semanticLabel: l10n.healthSwitch,
                onChanged: (next) => unawaited(_turn(next)),
              ),
            ),
            if (state != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.tilePadding),
                child: HealthNote(
                  state,
                  detail: _health.errorDetails,
                  action: text.action(_health) ?? (partial ? text.allow(_health) : null),
                  onAction: _health.connect,
                ),
              ),
          ],
        );
      },
    );
  }
}
