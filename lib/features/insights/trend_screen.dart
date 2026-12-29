import 'package:flutter/widgets.dart';

import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../domain/insights/insights.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../analytics/tracker_detail_screen.dart';
import '../analytics/widgets/chart_pick.dart';
import 'logic/insight_text.dart';
import 'logic/insights_controller.dart';
import 'records_behind_screen.dart';
import 'widgets/insight_page.dart';

/// Where the last weeks are heading, the runs that are still going, and how
/// soon the user returns after a miss.
class TrendScreen extends StatelessWidget {
  /// Creates the page.
  const TrendScreen({super.key, required this.controller});

  /// The insights, owned by the screen below.
  final InsightsController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final data = controller.data;
      if (data == null) return InsightPage(title: l10n.insightsTrend, main: const <Widget>[]);
      final running = <(TrackerHistory, Run)>[
        for (final MapEntry(key: history, value: runs) in data.runs.entries)
          if (runs.current case final run? when !history.tracker.isArchived) (history, run),
      ]..sort((a, b) => b.$2.length.compareTo(a.$2.length));
      final returns = <(TrackerHistory, RunHistory, Recovery)>[
        for (final MapEntry(key: history, value: runs) in data.runs.entries)
          if (runs.recovery case final recovery?) (history, runs, recovery),
      ]..sort((a, b) => b.$3.share.compareTo(a.$3.share));
      return InsightPage(
        title: l10n.insightsTrend,
        main: <Widget>[_weeks(context, data)],
        side: <Widget>[
          if (running.isNotEmpty)
            GroupedList(
              header: l10n.insightsRunning,
              children: <Widget>[
                for (final (history, run) in running)
                  GroupedRow(
                    leading: ColorDot(color: Color(history.tracker.color)),
                    title: history.tracker.name,
                    subtitle: l10n.insightsSince(
                      InsightText.of(context).dates.day(run.span.first, today: data.today),
                    ),
                    value: l10n.insightsTimesInARow(run.length),
                    showChevron: true,
                    onPressed: () => pushPage<void>(
                      Navigator.of(context),
                      (_) => TrackerDetailScreen(trackerId: history.id),
                    ),
                  ),
              ],
            ),
          if (returns.isNotEmpty)
            GroupedList(
              header: l10n.insightsReturning,
              footer: l10n.insightsReturningNote,
              children: <Widget>[
                for (final (history, runs, recovery) in returns)
                  GroupedRow(
                    leading: ColorDot(color: Color(history.tracker.color)),
                    title: history.tracker.name,
                    subtitle: l10n.insightsReturned(recovery.atNextChance, recovery.misses),
                    value: InsightText.of(context).percent(recovery.share),
                    progress: RowProgress(
                      value: recovery.share,
                      color: Color(history.tracker.color),
                    ),
                    showChevron: true,
                    onPressed: () => openRecordsBehind(
                      context,
                      title: history.tracker.name,
                      note: l10n.insightsReturnDays,
                      trackerIds: <String>[history.id],
                      days: runs.misses.map((miss) => miss.returnedOn).nonNulls,
                    ),
                  ),
              ],
            ),
        ],
      );
    },
  );

  Widget _weeks(BuildContext context, InsightsData data) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    final trend = data.trend;
    final points = ((trend.change ?? 0).abs() * 100).round();
    return InsightTile(
      hero: true,
      title: l10n.insightsWeekByWeek,
      caption: l10n.insightsLastWeeks(trend.weeks.length),
      child: trend.known < 2
          ? InsightNote(l10n.insightsTrendLater(Trend.minWeeks))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ChartPick<int>(
                  onPick: (index) {
                    if (index == null) return;
                    final week = trend.weeks[index].week;
                    openRecordsBehind(context, title: text.span(week, data.today), days: week.days);
                  },
                  builder: (context, onSelected) => AreaLineChart(
                    points: <ChartPoint>[
                      for (final point in trend.weeks)
                        ChartPoint(
                          value: point.value == null ? null : point.value! * 100,
                          label: text.span(point.week, data.today),
                          valueLabel: point.value == null ? '' : text.percent(point.value!),
                          axisLabel: '${point.week.first.day}/${point.week.first.month}',
                        ),
                    ],
                    maxY: 100,
                    bridgeGaps: true,
                    semanticLabel: text.direction(trend.direction),
                    onSelected: onSelected,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                InsightNote(switch (trend.direction) {
                  TrendDirection.up => l10n.insightsTrendUp(points),
                  TrendDirection.down => l10n.insightsTrendDown(points),
                  TrendDirection.steady => l10n.insightsTrendSteady,
                  null => l10n.insightsTrendLater(Trend.minWeeks),
                }),
              ],
            ),
    );
  }
}
