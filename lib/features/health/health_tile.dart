import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import 'health_controller.dart';
import 'health_note.dart';
import 'health_screen.dart';
import 'health_text.dart';

/// The tile under Analytics: the latest sleep and the latest day's heart rate.
/// A tap opens the week.
class HealthTile extends StatefulWidget {
  /// Creates the tile. Only while the switch in Settings is on.
  const HealthTile({super.key});

  @override
  State<HealthTile> createState() => _HealthTileState();
}

class _HealthTileState extends State<HealthTile> {
  late final HealthController _health = HealthController(AppScope.of(context));

  @override
  void dispose() {
    _health.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _health,
    builder: (context, _) {
      final text = HealthText(context);
      final ready = _health.status == HealthStatus.ready;
      final problem = text.problem(_health.status);
      return DepthTile(
        onPressed: ready
            ? () => unawaited(pushPage<void>(Navigator.of(context), (_) => const HealthScreen()))
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(header: true, child: Text(text.l10n.healthTitle, style: AppText.caption)),
            const SizedBox(height: AppSpacing.sm),
            if (problem != null)
              HealthNote(problem, action: text.action(_health.status), onAction: _health.connect),
            if (ready) ...<Widget>[
              _sleep(text),
              const SizedBox(height: AppSpacing.md),
              _heart(text),
            ],
          ],
        ),
      );
    },
  );

  Widget _sleep(HealthText text) {
    final l10n = text.l10n;
    final day = _health.lastSleep;
    return _Figure(
      label: day == null ? l10n.healthSleep : l10n.healthSleepOn(text.day(day)),
      figure: day == null ? null : text.duration(day.asleep),
      detail: day == null
          ? (_health.grant.sleep ? l10n.healthNoSleep : l10n.healthSleepDenied)
          : text.times(day),
    );
  }

  Widget _heart(HealthText text) {
    final l10n = text.l10n;
    final day = _health.lastHeart;
    final heart = day?.heart;
    return _Figure(
      label: day == null ? l10n.healthHeart : l10n.healthHeartOn(text.day(day)),
      figure: heart == null ? null : text.bpm(heart.average),
      detail: heart == null
          ? (_health.grant.heart ? l10n.healthNoHeart : l10n.healthHeartDenied)
          : text.extremes(heart),
      trailing: heart == null
          ? null
          : Sparkline(
              values: <double?>[for (final d in _health.days) d.heart?.average.toDouble()],
              semanticLabel: l10n.healthHeartChart,
              size: const Size(72, 28),
            ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.detail, this.figure, this.trailing});

  final String label;
  final String detail;
  final String? figure;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label, style: AppText.meta),
            if (figure != null) Text(figure!, style: AppText.heading),
            Text(detail, style: AppText.meta),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}
