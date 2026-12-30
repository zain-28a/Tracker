import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import 'screen_time_controller.dart';
import 'screen_time_problem.dart';
import 'screen_time_screen.dart';
import 'screen_time_text.dart';

/// Today's screen time. A tap opens the week.
///
/// Under Analytics it also names the most used apps and draws the week; the
/// [compact] one, on Today, is a single line and shows only when there is a
/// figure.
class ScreenTimeTile extends StatefulWidget {
  /// Creates the tile. Only while the switch in Settings is on.
  const ScreenTimeTile({super.key, this.compact = false});

  /// Whether this is the line on the Today screen.
  final bool compact;

  @override
  State<ScreenTimeTile> createState() => _ScreenTimeTileState();
}

class _ScreenTimeTileState extends State<ScreenTimeTile> {
  late final ScreenTimeController _screen = AppScope.of(context).screenTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_screen.start());
    });
  }

  void _openWeek() =>
      unawaited(pushPage<void>(Navigator.of(context), (_) => const ScreenTimeScreen()));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _screen,
    builder: (context, _) {
      final text = ScreenTimeText(context);
      final ready = _screen.status == ScreenTimeStatus.ready;
      final today = ready ? _screen.today : null;
      final limit = today == null ? null : text.limit(today);
      if (widget.compact) {
        if (today == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.tileGap),
          child: DepthTile(
            onPressed: _openWeek,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(text.l10n.screenTimeTitle, style: AppText.caption),
                      if (limit != null) Text(limit, style: AppText.meta),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(text.duration(today.total), style: AppText.heading),
              ],
            ),
          ),
        );
      }
      return DepthTile(
        onPressed: ready ? _openWeek : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(header: true, child: Text(text.l10n.screenTimeTitle, style: AppText.caption)),
            const SizedBox(height: AppSpacing.sm),
            if (text.problem(_screen.status) != null) ScreenTimeProblem(_screen),
            if (ready) ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(text.l10n.screenTimeToday, style: AppText.meta),
                        Text(
                          today == null ? text.l10n.screenTimeNoData : text.duration(today.total),
                          style: AppText.heading,
                        ),
                        if (limit != null) Text(limit, style: AppText.meta),
                      ],
                    ),
                  ),
                  Sparkline(
                    values: <double?>[
                      for (final date in _screen.dates)
                        _screen.recent
                            .where((day) => day.day == date)
                            .firstOrNull
                            ?.total
                            .inMinutes
                            .toDouble(),
                    ],
                    semanticLabel: text.l10n.screenTimeChart,
                    size: const Size(72, 28),
                  ),
                ],
              ),
              for (final usage in _screen.apps.take(3)) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        text.app(usage),
                        style: AppText.meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(text.duration(usage.time), style: AppText.meta),
                  ],
                ),
              ],
            ],
          ],
        ),
      );
    },
  );
}
