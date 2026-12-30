import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../../ui/glass/glass.dart';
import '../analytics/widgets/analytics_layout.dart';
import '../analytics/widgets/period_bar.dart' show Flip;
import '../shell/shell_metrics.dart';
import 'screen_time_controller.dart';
import 'screen_time_problem.dart';
import 'screen_time_text.dart';

/// Today's apps and the last seven days of screen time.
class ScreenTimeScreen extends StatefulWidget {
  /// Creates the screen.
  const ScreenTimeScreen({super.key});

  @override
  State<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends State<ScreenTimeScreen> {
  late final ScreenTimeController _screen = AppScope.of(context).screenTime;
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _underBar = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _underBar.value = _scroll.offset > 0.5);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_screen.start());
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _underBar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Stack(
      children: <Widget>[
        Positioned.fill(
          child: ListenableBuilder(listenable: _screen, builder: (context, _) => _content(context)),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: ShellMetrics.contentMaxWidth),
              child: ValueListenableBuilder<bool>(
                valueListenable: _underBar,
                builder: (context, underneath, _) => _bar(context, underneath),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _bar(BuildContext context, bool underneath) => GlassTopBar(
    contentUnderneath: underneath,
    leading: Row(
      children: <Widget>[
        IconCircleButton(
          // The bar runs left to right in both languages: back points left.
          icon: const Flip(child: GlyphIcon(Glyph.chevron, size: 16)),
          semanticLabel: context.l10n.actionBack,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ReadingDirection(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  context.l10n.screenTimeTitle,
                  style: AppText.heading.copyWith(shadows: glassTextShadows),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _content(BuildContext context) {
    final text = ScreenTimeText(context);
    final ready = _screen.status == ScreenTimeStatus.ready;
    final problem = text.problem(_screen.status);
    return AnalyticsLayout(
      controller: _scroll,
      inShell: false,
      top: problem == null ? const SizedBox.shrink() : DepthTile(child: ScreenTimeProblem(_screen)),
      main: <Widget>[if (ready) _week(text)],
      side: <Widget>[if (ready) _apps(text)],
      foot: ready
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
              child: Text(text.l10n.screenTimeDayNote, style: AppText.meta),
            )
          : null,
    );
  }

  Widget _week(ScreenTimeText text) {
    final l10n = text.l10n;
    final byDay = <Object, Duration>{for (final day in _screen.recent) day.day: day.total};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DepthTile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(header: true, child: Text(l10n.screenTimeWeek, style: AppText.caption)),
              const SizedBox(height: AppSpacing.md),
              BarChart(
                points: <ChartPoint>[
                  for (final date in _screen.dates)
                    ChartPoint(
                      value: byDay[date] == null ? null : byDay[date]!.inMinutes / 60,
                      label: text.day(date),
                      valueLabel: byDay[date] == null
                          ? l10n.screenTimeNoData
                          : text.duration(byDay[date]!),
                      axisLabel: text.weekday(date),
                    ),
                ],
                semanticLabel: l10n.screenTimeChart,
                height: 150,
                minTickStep: 1,
              ),
            ],
          ),
        ),
        if (_screen.recent.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.tileGap),
          GroupedList(
            children: <Widget>[
              for (final day in _screen.recent.reversed)
                GroupedRow(
                  title: text.day(day.day),
                  subtitle: text.limit(day),
                  value: text.duration(day.total),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _apps(ScreenTimeText text) => _screen.apps.isEmpty
      ? DepthTile(child: Text(text.l10n.screenTimeNoApps, style: AppText.meta))
      : GroupedList(
          header: text.l10n.screenTimeMostUsed,
          children: <Widget>[
            for (final usage in _screen.apps.take(10))
              GroupedRow(title: text.app(usage), value: text.duration(usage.time)),
          ],
        );
}
